import assert from 'node:assert/strict';
import test from 'node:test';

import { createWorldHandler } from './core.mjs';

const request = (path, method = 'GET') =>
  new Request(`https://example.supabase.co/functions/v1/typefree-world${path}`, { method });

const upstreamResponse = (body, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });

const credentials = { username: 'tester', apiKey: 'dummy-key' };

test('competitions are normalized, authenticated and cached', async () => {
  let calls = 0;
  const handler = createWorldHandler({
    ...credentials,
    fetchImpl: async (url, init) => {
      calls++;
      assert.equal(url, 'https://data.typeracer.com/api/v2/competitions?universe=play');
      assert.equal(init.headers.Authorization, `Basic ${btoa('tester:dummy-key')}`);
      return upstreamResponse({
        success: true,
        data: [{ uid: 'daily', name: 'Daily Competition', starts_at: 1, ends_at: 2, private: 'drop' }],
      });
    },
  });
  const first = await handler(request('/api/competitions'));
  const body = await first.json();
  assert.equal(first.status, 200);
  assert.deepEqual(body.data, [{ uid: 'daily', name: 'Daily Competition', starts_at: 1, ends_at: 2 }]);
  assert.equal(body.source, 'TypeRacer');
  await handler(request('/api/competitions'));
  assert.equal(calls, 1);
});

test('public history validates the username and limits the response', async () => {
  let calls = 0;
  const handler = createWorldHandler({
    ...credentials,
    fetchImpl: async (url) => {
      calls++;
      assert.equal(url, 'https://data.typeracer.com/api/v1/racers/odv999/races?universe=play');
      return upstreamResponse({
        success: true,
        data: Array.from({ length: 25 }, (_, i) => ({ wpm: 40 + i, acc: 98, t: 123, nr: i, extra: 'drop' })),
      });
    },
  });
  const invalid = await handler(request('/api/races?user=%D0%BD%D0%B5'));
  assert.equal(invalid.status, 400);
  assert.equal(calls, 0);
  const response = await handler(request('/api/races?user=odv999'));
  const body = await response.json();
  assert.equal(response.status, 200);
  assert.equal(body.data.length, 20);
  assert.deepEqual(body.data[0], { wpm: 40, acc: 98, t: 123, nr: 0 });
  assert.equal(calls, 1);
});

test('request budget returns 429 without another upstream call', async () => {
  let calls = 0;
  let current = 1000;
  const handler = createWorldHandler({
    ...credentials,
    now: () => current,
    cacheTtlMs: 0,
    requestLimit: 2,
    fetchImpl: async () => {
      calls++;
      return upstreamResponse({ success: true, data: [] });
    },
  });
  await handler(request('/api/competitions'));
  await handler(request('/api/competitions'));
  const limited = await handler(request('/api/competitions'));
  assert.equal(limited.status, 429);
  assert.equal(limited.headers.get('Retry-After'), '900');
  assert.equal(calls, 2);
  current += 900000;
  await handler(request('/api/competitions'));
  assert.equal(calls, 3);
});

test('upstream and configuration failures stay generic', async () => {
  for (const upstreamStatus of [401, 403, 429, 503]) {
    const handler = createWorldHandler({
      ...credentials,
      fetchImpl: async () => upstreamResponse({ private: 'do not forward' }, upstreamStatus),
    });
    const response = await handler(request('/api/competitions'));
    assert.equal(response.status, upstreamStatus === 503 ? 502 : upstreamStatus);
    assert.deepEqual(await response.json(), { error: 'TypeRacer is unavailable.' });
  }
  const unconfigured = createWorldHandler({ fetchImpl: () => assert.fail('no upstream expected') });
  const missing = await unconfigured(request('/api/competitions'));
  assert.equal(missing.status, 503);
  const invalid = createWorldHandler({
    ...credentials,
    fetchImpl: async () => upstreamResponse({ success: true, data: {} }),
  });
  const bad = await invalid(request('/api/competitions'));
  assert.equal(bad.status, 502);
});

test('OPTIONS, wrong method and unknown route do not call upstream', async () => {
  const handler = createWorldHandler({
    ...credentials,
    fetchImpl: () => assert.fail('no upstream expected'),
  });
  assert.equal((await handler(request('/api/competitions', 'OPTIONS'))).status, 204);
  assert.equal((await handler(request('/api/competitions', 'POST'))).status, 405);
  assert.equal((await handler(request('/other'))).status, 404);
});
