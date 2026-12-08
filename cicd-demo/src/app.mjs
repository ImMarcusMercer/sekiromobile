import { createServer } from 'node:http';
import { message as defaultMessage } from './content.mjs';

export function add(a, b) {
  return a + b;
}

export function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, (character) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[character]);
}

export function page(version, message) {
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mortal Blade | Local CI/CD</title><style>
:root{color-scheme:dark;font-family:system-ui,sans-serif;background:#0a1115;color:#eee7d7}*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;padding:24px}.card{max-width:980px;width:100%;padding:clamp(24px,5vw,64px);border:1px solid #48504b;border-radius:18px;background:linear-gradient(135deg,#1c292c,#10191c)}.eyebrow{letter-spacing:.24em;color:#cbb78a;font-size:13px}h1{font:clamp(30px,5vw,54px) Georgia,serif;line-height:1.15;color:#e1c999;margin:24px 0}p{color:#bac6c6;line-height:1.7}.badge{display:inline-block;background:#243b32;color:#a9dfbb;border-radius:99px;padding:7px 14px}.version{background:#0a1215;border-radius:8px;padding:18px;margin:24px 0}code{overflow-wrap:anywhere;color:#e4d8bc;font-size:15px}a{color:#e1c999}.flow{display:flex;flex-wrap:wrap;gap:10px;margin:24px 0}.flow span{padding:10px 14px;background:#243237;border-radius:6px}footer{font-size:13px;border-top:1px solid #414a44;padding-top:20px;margin-top:28px}
</style></head><body><main class="card"><div class="eyebrow">MORTAL BLADE / PROJECT PRESENTATION</div>
<h1>${escapeHtml(message)}</h1><div class="badge">Service running</div>
<div class="version"><p>Deployed version / commit</p><code id="version">${escapeHtml(version)}</code></div>
<div class="flow"><span>Code change</span><span>GitHub tests</span><span>Kali runner</span><span>Docker deployment</span></div>
<p>This independent service is designed to demonstrate automatic deployment and rollback. It does not host game matches or change the Android app.</p>
<p><a href="/health">Health and version JSON</a> &middot; <a href="/api/add?a=2&amp;b=3">Sample API: 2 + 3</a></p>
<footer>Local presentation service. Refresh after a successful deployment to see the accepted commit.</footer></main></body></html>`;
}

export function createApp({ version = 'development', message = defaultMessage } = {}) {
  return createServer((request, response) => {
    response.setHeader('Cache-Control', 'no-store');
    response.setHeader('X-Content-Type-Options', 'nosniff');
    response.setHeader('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'");
    const send = (status, type, body) => {
      response.writeHead(status, { 'Content-Type': type });
      response.end(request.method === 'HEAD' ? undefined : body);
    };
    const json = (status, body) => send(status, 'application/json; charset=utf-8', JSON.stringify(body));
    if (!['GET', 'HEAD'].includes(request.method)) {
      response.setHeader('Allow', 'GET, HEAD');
      json(405, { error: 'Method not allowed' });
      return;
    }
    const url = new URL(request.url, 'http://localhost');
    if (url.pathname === '/') {
      send(200, 'text/html; charset=utf-8', page(version, message));
    } else if (url.pathname === '/health') {
      json(200, { status: 'ok', service: 'mortal-blade-local-demo', version, message });
    } else if (url.pathname === '/api/add') {
      const a = url.searchParams.get('a');
      const b = url.searchParams.get('b');
      if (a === null || b === null || !a.trim() || !b.trim() || !Number.isFinite(Number(a)) || !Number.isFinite(Number(b))) {
        json(400, { error: 'Supply finite numbers a and b' });
        return;
      }
      const result = add(Number(a), Number(b));
      if (!Number.isFinite(result)) {
        json(400, { error: 'Result is outside the supported numeric range' });
        return;
      }
      json(200, { result });
    } else {
      json(404, { error: 'Not found' });
    }
  });
}
