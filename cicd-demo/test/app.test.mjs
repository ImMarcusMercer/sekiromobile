import assert from 'node:assert/strict';
import { once } from 'node:events';
import { test } from 'node:test';
import { add, createApp, escapeHtml } from '../src/app.mjs';
import { message } from '../src/content.mjs';

test('add sums positive, negative and decimal numbers', () => {
  assert.equal(add(2, 3), 5);
  assert.equal(add(-2, 1), -1);
  assert.equal(add(0.5, 0.25), 0.75);
});

test('presentation escapes untrusted text', () => {
  assert.equal(escapeHtml('<script>&"\''), '&lt;script&gt;&amp;&quot;&#39;');
});

test('HTTP service exposes the exact commit and message without caching', async (t) => {
  const version = 'a'.repeat(40);
  const server = createApp({ version });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;

  await t.test('homepage shows deployed commit and message', async () => {
    const response = await fetch(base);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get('cache-control'), 'no-store');
    const html = await response.text();
    assert.ok(html.includes(version));
    assert.ok(html.includes(escapeHtml(message)));
    assert.ok(html.includes('does not host game matches'));
  });
  await t.test('health identifies this service and exact version', async () => {
    const response = await fetch(`${base}/health`);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { status: 'ok', service: 'mortal-blade-local-demo', version, message });
  });
  await t.test('sample API returns real arithmetic', async () => {
    assert.deepEqual(await (await fetch(`${base}/api/add?a=2&b=3`)).json(), { result: 5 });
  });
  await t.test('invalid, missing and overflowing numbers are rejected', async () => {
    for (const query of ['a=x&b=1', 'a=1', 'a=&b=3', 'a=Infinity&b=3', 'a=1e308&b=1e308']) {
      assert.equal((await fetch(`${base}/api/add?${query}`)).status, 400);
    }
  });
  await t.test('HEAD, unknown routes and unsupported methods', async () => {
    const head = await fetch(`${base}/health`, { method: 'HEAD' });
    assert.equal(head.status, 200);
    assert.equal(await head.text(), '');
    assert.equal((await fetch(`${base}/missing`)).status, 404);
    assert.equal((await fetch(`${base}/health`, { method: 'POST' })).status, 405);
  });
});
