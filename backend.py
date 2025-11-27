#!/usr/bin/env python3
"""
Kiosk Frontend Backend Server
A Python Flask backend for managing and serving a Vue.js kiosk display system.
"""

from flask import Flask, jsonify, request, send_from_directory, Response
from flask_cors import CORS
import json
import os
from pathlib import Path
import requests
from urllib.parse import urljoin, urlparse

app = Flask(__name__, static_folder='dist', static_url_path='')
CORS(app)

# Configuration
CONFIG_FILE = Path(__file__).parent / 'config.json'
MEDIA_DIR = Path(__file__).parent / 'media'
PROXY_PAGES_DIR = Path(__file__).parent / 'proxy_pages'

def load_config():
    """Load configuration from config.json"""
    if CONFIG_FILE.exists():
        with open(CONFIG_FILE, 'r') as f:
            return json.load(f)
    return {
        'urls': [],
        'media': [],
        'rotationInterval': 10000,
        'port': 5000
    }

def save_config(config):
    """Save configuration to config.json"""
    with open(CONFIG_FILE, 'w') as f:
        json.dump(config, f, indent=2)

@app.route('/api/config', methods=['GET'])
def get_config():
    """Get current kiosk configuration"""
    config = load_config()
    return jsonify(config)

@app.route('/api/server-info', methods=['GET'])
def get_server_info():
    """Get server network information"""
    # import socket
    # import subprocess
    
    # Hardcoded URL for kiosk
    hardcoded_url = 'http://ci-test4.local/'
    
    return jsonify({
        'ip': 'ci-test4.local',
        'port': 80,
        'url': hardcoded_url
    })
    
    # --- Commented out for future use: Dynamic IP detection ---
    # try:
    #     # Try to get eno1 IP address
    #     result = subprocess.run(['ip', 'addr', 'show', 'eno1'], 
    #                           capture_output=True, text=True, check=False)
    #     
    #     ip_address = None
    #     if result.returncode == 0:
    #         # Parse the IP address from ip addr output
    #         for line in result.stdout.split('\n'):
    #             if 'inet ' in line and not 'inet6' in line:
    #                 ip_address = line.strip().split()[1].split('/')[0]
    #                 break
    #     
    #     # Fallback to hostname resolution if eno1 not found
    #     if not ip_address:
    #         hostname = socket.gethostname()
    #         ip_address = socket.gethostbyname(hostname)
    #     
    #     config = load_config()
    #     port = config.get('port', 5000)
    #     
    #     return jsonify({
    #         'ip': ip_address,
    #         'port': port,
    #         'url': f'http://{ip_address}:{port}'
    #     })
    # except Exception as e:
    #     return jsonify({'error': str(e)}), 500
    # --- End of commented code ---

@app.route('/api/config', methods=['POST'])
def update_config():
    """Update kiosk configuration"""
    try:
        new_config = request.json
        save_config(new_config)
        return jsonify({'success': True, 'config': new_config})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 400

@app.route('/api/urls', methods=['GET'])
def get_urls():
    """Get all URLs"""
    config = load_config()
    return jsonify({'urls': config.get('urls', [])})

@app.route('/api/urls', methods=['POST'])
def add_url():
    """Add a new URL"""
    try:
        config = load_config()
        url = request.json.get('url')
        if url and url not in config.get('urls', []):
            config.setdefault('urls', []).append(url)
            save_config(config)
            return jsonify({'success': True, 'urls': config['urls']})
        return jsonify({'success': False, 'error': 'Invalid or duplicate URL'}), 400
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 400

@app.route('/api/urls/<int:index>', methods=['DELETE'])
def delete_url(index):
    """Delete a URL by index"""
    try:
        config = load_config()
        urls = config.get('urls', [])
        if 0 <= index < len(urls):
            removed = urls.pop(index)
            save_config(config)
            return jsonify({'success': True, 'removed': removed, 'urls': urls})
        return jsonify({'success': False, 'error': 'Invalid index'}), 400
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 400

@app.route('/api/media', methods=['GET'])
def get_media():
    """Get all media files"""
    config = load_config()
    return jsonify({'media': config.get('media', [])})

@app.route('/api/media/list', methods=['GET'])
def list_media_files():
    """List all files in the media directory"""
    try:
        media_files = []
        if MEDIA_DIR.exists():
            for item in MEDIA_DIR.iterdir():
                if item.is_file():
                    # Get file info
                    stat = item.stat()
                    media_files.append({
                        'name': item.name,
                        'path': f'/media/{item.name}',
                        'size': stat.st_size,
                        'modified': stat.st_mtime
                    })
        # Sort by name
        media_files.sort(key=lambda x: x['name'])
        return jsonify({'files': media_files})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/interval', methods=['POST'])
def set_interval():
    """Set rotation interval"""
    try:
        config = load_config()
        interval = request.json.get('interval')
        if interval and interval > 0:
            config['rotationInterval'] = interval
            save_config(config)
            return jsonify({'success': True, 'interval': interval})
        return jsonify({'success': False, 'error': 'Invalid interval'}), 400
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 400

@app.route('/media/<path:filename>')
def serve_media(filename):
    """Serve media files"""
    return send_from_directory(MEDIA_DIR, filename)

@app.route('/proxy_pages/<path:filename>')
def serve_proxy_pages(filename):
    """Serve proxy pages"""
    return send_from_directory(PROXY_PAGES_DIR, filename)

@app.route('/api/proxy')
def proxy_page():
    """Proxy external websites to bypass X-Frame-Options and CSP restrictions"""
    target_url = request.args.get('url')
    if not target_url:
        return jsonify({'error': 'No URL provided'}), 400
    
    try:
        # Fetch the external page with proper headers
        response = requests.get(target_url, timeout=15, headers={
            'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
            'Accept-Language': 'en-US,en;q=0.5',
            'Accept-Encoding': 'gzip, deflate',
            'Connection': 'keep-alive',
            'Upgrade-Insecure-Requests': '1'
        }, allow_redirects=True)
        
        # Get the content
        content = response.content
        content_type = response.headers.get('Content-Type', 'text/html')
        
        # If it's HTML, we need to modify it to fix relative URLs
        if 'text/html' in content_type:
            try:
                html_content = content.decode('utf-8', errors='ignore')
                
                # Remove X-Frame-Options and CSP meta tags
                base_url = f"{urlparse(target_url).scheme}://{urlparse(target_url).netloc}"
                
                # Create enhanced base tag with target
                base_tag = f'<base href="{base_url}/" target="_self">'
                
                # Remove any existing CSP meta tags that might block
                import re
                html_content = re.sub(r'<meta[^>]*http-equiv=["\']Content-Security-Policy["\'][^>]*>', '', html_content, flags=re.IGNORECASE)
                html_content = re.sub(r'<meta[^>]*name=["\']referrer["\'][^>]*>', '', html_content, flags=re.IGNORECASE)
                
                # Remove Subresource Integrity (SRI) attributes that cause CORS issues
                # This allows scripts and stylesheets to load through the proxy
                html_content = re.sub(r'\sintegrity=["\'][^"\']*["\']', '', html_content, flags=re.IGNORECASE)
                html_content = re.sub(r'\scrossorigin=["\'][^"\']*["\']', '', html_content, flags=re.IGNORECASE)
                
                # Inject base tag after <head>
                if '<head>' in html_content:
                    html_content = html_content.replace('<head>', f'<head>{base_tag}', 1)
                elif '<HEAD>' in html_content:
                    html_content = html_content.replace('<HEAD>', f'<HEAD>{base_tag}', 1)
                else:
                    html_content = f'<!DOCTYPE html><html><head>{base_tag}</head><body>' + html_content + '</body></html>'
                
                content = html_content.encode('utf-8')
                
            except Exception as e:
                print(f"Error processing HTML: {e}")
        
        # Create response without X-Frame-Options or CSP headers
        proxy_response = Response(content, content_type=content_type)
        
        # Explicitly set headers to allow embedding
        proxy_response.headers['X-Frame-Options'] = 'ALLOWALL'
        proxy_response.headers['Content-Security-Policy'] = "frame-ancestors *"
        
        # Copy only safe headers
        safe_headers = ['Content-Type', 'Cache-Control']
        for header in safe_headers:
            if header in response.headers:
                proxy_response.headers[header] = response.headers[header]
        
        return proxy_response
        
    except requests.RequestException as e:
        print(f"Proxy error: {e}")
        return jsonify({'error': f'Failed to fetch URL: {str(e)}'}), 500

@app.route('/api/click-windy-play')
def click_windy_play():
    """Trigger a click on Windy play button using xdotool"""
    try:
        import subprocess
        
        # Get the active window
        result = subprocess.run(['xdotool', 'getactivewindow'], 
                              capture_output=True, text=True, check=False)
        window_id = result.stdout.strip()
        
        if window_id:
            # Search for elements with "play" in their class or aria-label within the browser
            # Try multiple approaches to find and click the play button
            
            # Method 1: Try to find element by searching the window
            subprocess.run(['xdotool', 'search', '--class', 'chromium', 'windowactivate'], check=False)
            
            # Method 2: Send keyboard shortcut (space bar often plays/pauses)
            subprocess.run(['xdotool', 'key', 'space'], check=False)
            
            return jsonify({'success': True, 'message': 'Sent play command (spacebar) to browser'})
        else:
            return jsonify({'success': False, 'error': 'No active window found'})
            
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)})

@app.route('/')
def serve_frontend():
    """Serve the Vue.js frontend"""
    return send_from_directory(app.static_folder, 'index.html')

@app.route('/<path:path>')
def serve_static(path):
    """Serve static files from dist folder"""
    if (Path(app.static_folder) / path).exists():
        return send_from_directory(app.static_folder, path)
    return send_from_directory(app.static_folder, 'index.html')

if __name__ == '__main__':
    # Ensure directories exist
    MEDIA_DIR.mkdir(exist_ok=True)
    PROXY_PAGES_DIR.mkdir(exist_ok=True)
    
    # Load port from config
    config = load_config()
    port = config.get('port', 5000)
    
    print(f"Starting Kiosk Frontend Server on port {port}...")
    print(f"Config file: {CONFIG_FILE}")
    print(f"Media directory: {MEDIA_DIR}")
    print(f"Proxy pages directory: {PROXY_PAGES_DIR}")
    
    app.run(host='0.0.0.0', port=port, debug=True)
