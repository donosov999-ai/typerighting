import { createWorldHandler } from './core.mjs';

Deno.serve(
  createWorldHandler({
    username: Deno.env.get('TR_API_USER') ?? '',
    apiKey: Deno.env.get('TR_API_KEY') ?? '',
  }),
);
