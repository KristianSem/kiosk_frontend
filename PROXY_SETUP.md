# Kiosk Proxy Setup Guide

## Problem
Many websites (like Grafana, Windy, etc.) block being displayed in iframes due to security headers:
- `X-Frame-Options: DENY` - Prevents the page from being displayed in any iframe
- `Content-Security-Policy: frame-ancestors` - Restricts which domains can embed the page

## Solution
We use two approaches to bypass these restrictions:

### 1. **Embedded-Friendly URLs**
For sites that offer embeddable versions (like Windy), use their embed URLs directly.

**Example: `/proxy_pages/windy.html`**
- Instead of `https://www.windy.com/` (blocks iframes)
- Use `https://embed.windy.com/embed2.html` (designed for embedding)

### 2. **Server-Side Proxy**
For sites without embed versions, use our `/api/proxy` endpoint which:
- Fetches the page server-side
- Removes X-Frame-Options and CSP headers
- Fixes relative URLs with a base tag
- Serves the modified content

**Example: `/proxy_pages/grafana.html`**
- Redirects to `/api/proxy?url=https://grafana.com/`
- The backend fetches and modifies the page
- Content loads without iframe restrictions

## How to Add New Sites

### Option A: Direct Embed (Preferred)
If the site has an embed version:

```html
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta http-equiv="refresh" content="0; url=EMBED_URL_HERE">
    <title>Site Name</title>
</head>
<body>
    <div>Loading...</div>
</body>
</html>
```

### Option B: Server Proxy
If no embed version exists:

```html
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta http-equiv="refresh" content="0; url=/api/proxy?url=SITE_URL_HERE">
    <title>Site Name</title>
</head>
<body>
    <div>Loading...</div>
</body>
</html>
```

## Configuration

Add your proxy pages to `config.json`:

```json
{
  "urls": [
    "/proxy_pages/windy.html",
    "/proxy_pages/grafana.html",
    "/proxy_pages/your_site.html"
  ],
  "media": [
    "/media/image.png"
  ],
  "rotationInterval": 10000,
  "port": 5000
}
```

## Technical Details

### Backend Proxy Endpoint
- **Route**: `/api/proxy?url=TARGET_URL`
- **Method**: GET
- **Function**: Fetches external content, removes blocking headers, fixes URLs
- **Library**: Uses `requests` for HTTP fetching

### Proxy Pages Directory
- **Location**: `/home/ci/kiosk_frontend/proxy_pages/`
- **Purpose**: Contains HTML files that redirect to embeddable or proxied versions
- **Served by**: Flask route `/proxy_pages/<filename>`

### Iframe Sandbox Attributes
- **Local content**: `allow-same-origin allow-scripts allow-forms allow-popups`
- **External content**: `allow-scripts allow-forms allow-popups` (no same-origin)
- **Additional**: `allow-presentation allow-popups-to-escape-sandbox fullscreen`

## Examples

### Windy Weather Map
```
/proxy_pages/windy.html → https://embed.windy.com/embed2.html?lat=63.430&lon=10.395...
```

### Grafana
```
/proxy_pages/grafana.html → /api/proxy?url=https://grafana.com/
```

### Custom Site
Create `/proxy_pages/mysite.html`:
```html
<!DOCTYPE html>
<html>
<head>
    <meta http-equiv="refresh" content="0; url=/api/proxy?url=https://mysite.com/">
    <title>My Site</title>
</head>
<body>Loading My Site...</body>
</html>
```

Then add to `config.json`:
```json
{
  "urls": [
    "/proxy_pages/mysite.html"
  ]
}
```

## Limitations

- Server-side proxy may not work for sites requiring:
  - JavaScript-heavy authentication
  - WebSockets
  - Complex AJAX calls to original domain
- Some sites may still detect proxying and block content
- Heavy pages may load slower through the proxy

## Best Practices

1. **Always try embedded versions first** - They're designed for iframes
2. **Test thoroughly** - Some sites may have issues with proxying
3. **Use specific URLs** - Point to exact pages/dashboards you want to display
4. **Monitor performance** - Server proxy adds latency
5. **Check licensing** - Ensure you have rights to display the content

## Troubleshooting

### Site still not loading?
1. Check browser console for errors
2. Verify the URL is correct
3. Try accessing `/api/proxy?url=YOUR_URL` directly
4. Check backend logs for errors

### Content looks broken?
- Some sites use absolute paths that don't work through proxy
- Try finding an official embed version instead
- Check if the site requires authentication

### Slow loading?
- Server proxy adds overhead
- Consider caching frequently accessed pages
- Use direct embed URLs when possible
