const upstreamOrigin = 'https://data.typeracer.com/api';

function jsonResponse(body, status = 200, headers = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      ...headers,
    },
  });
}

export function createWorldHandler({
  username = '',
  apiKey = '',
  fetchImpl = fetch,
  now = () => Date.now(),
  cacheTtlMs = 5 * 60 * 1000,
  requestLimit = 30,
  requestWindowMs = 15 * 60 * 1000,
} = {}) {
  const cache = new Map();
  const requests = [];

  return async function handle(request) {
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, OPTIONS',
        },
      });
    }
    if (request.method !== 'GET') return jsonResponse({ error: 'Method not allowed.' }, 405);

    const url = new URL(request.url);
    const competitions = url.pathname.endsWith('/api/competitions');
    const races = url.pathname.endsWith('/api/races');
    if (!competitions && !races) return jsonResponse({ error: 'Not found.' }, 404);
    if (!username || !apiKey) return jsonResponse({ error: 'API is not configured.' }, 503);

    let upstream;
    if (competitions) {
      upstream = '/v2/competitions?universe=play';
    } else {
      const name = url.searchParams.get('user') ?? '';
      if (!/^[A-Za-z0-9_]{1,24}$/.test(name)) {
        return jsonResponse({ error: 'Invalid TypeRacer username.' }, 400);
      }
      upstream = `/v1/racers/${encodeURIComponent(name)}/races?universe=play`;
    }

    const current = now();
    const cached = cache.get(upstream);
    if (cached && current - cached.at < cacheTtlMs) {
      return jsonResponse(cached.payload);
    }
    while (requests.length && current - requests[0] >= requestWindowMs) requests.shift();
    if (requests.length >= requestLimit) {
      const retryAfter = Math.max(1, Math.ceil((requests[0] + requestWindowMs - current) / 1000));
      return jsonResponse(
        { error: 'TypeRacer request budget exhausted.' },
        429,
        { 'Retry-After': String(retryAfter) },
      );
    }
    requests.push(current);

    const authorization = btoa(`${username}:${apiKey}`);
    try {
      const response = await fetchImpl(upstreamOrigin + upstream, {
        headers: {
          Authorization: `Basic ${authorization}`,
          Accept: 'application/json',
          'User-Agent': 'TypeFree-world-competitions/1.0',
        },
        signal: AbortSignal.timeout(12000),
      });
      if (!response.ok) {
        const status = [401, 403, 429].includes(response.status) ? response.status : 502;
        return jsonResponse({ error: 'TypeRacer is unavailable.' }, status);
      }
      const raw = await response.json();
      if (raw?.success !== true || !Array.isArray(raw.data)) {
        return jsonResponse({ error: 'TypeRacer returned an invalid response.' }, 502);
      }
      const data = competitions
        ? raw.data.filter((row) => row && typeof row === 'object').map((row) => ({
            uid: row.uid,
            name: row.name,
            starts_at: row.starts_at,
            ends_at: row.ends_at,
          }))
        : raw.data.slice(0, 20).filter((row) => row && typeof row === 'object').map((row) => ({
            wpm: row.wpm,
            acc: row.acc,
            t: row.t,
            univ: row.univ,
            nr: row.nr,
          }));
      const payload = {
        data,
        fetched_at: Math.floor(current / 1000),
        source: 'TypeRacer',
      };
      cache.set(upstream, { at: current, payload });
      return jsonResponse(payload);
    } catch (_) {
      return jsonResponse({ error: 'TypeRacer request failed.' }, 502);
    }
  };
}
