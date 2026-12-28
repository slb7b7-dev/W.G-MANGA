import test from 'node:test';
import assert from 'node:assert/strict';
import { isAdmin } from '../lib/auth.js';
import { matchesImageSignature } from '../lib/image-validation.js';

const env = {
  SUPABASE_URL: 'https://example.supabase.co',
  SUPABASE_PUBLISHABLE_KEY: 'sb_publishable_test'
};

test('admin API rejects missing or malformed Supabase access tokens', async () => {
  const fetchImpl = async () => { throw new Error('fetch should not run'); };
  assert.equal(await isAdmin({ headers: {} }, { fetchImpl, env }), false);
  assert.equal(await isAdmin({ headers: { authorization: 'Basic token' } }, { fetchImpl, env }), false);
  assert.equal(await isAdmin({ headers: { authorization: 'Bearer not a token' } }, { fetchImpl, env }), false);
});

test('admin API accepts only sessions that pass the Supabase admin RPC', async () => {
  let seenUrl = '';
  let seenOptions = {};
  const fetchImpl = async (url, options) => {
    seenUrl = url;
    seenOptions = options;
    return { ok: true, json: async () => true };
  };
  const req = { headers: { authorization: 'Bearer eyJhbGciOi.test-token' } };
  assert.equal(await isAdmin(req, { fetchImpl, env }), true);
  assert.equal(seenUrl, 'https://example.supabase.co/rest/v1/rpc/is_admin');
  assert.equal(seenOptions.headers.apikey, 'sb_publishable_test');
  assert.equal(seenOptions.headers.Authorization, 'Bearer eyJhbGciOi.test-token');

  const nonAdminFetch = async () => ({ ok: true, json: async () => false });
  assert.equal(await isAdmin(req, { fetchImpl: nonAdminFetch, env }), false);
  const deniedFetch = async () => ({ ok: false, json: async () => ({}) });
  assert.equal(await isAdmin(req, { fetchImpl: deniedFetch, env }), false);
});

test('image signature validation accepts only matching image formats', () => {
  assert.equal(matchesImageSignature(Buffer.from([0xff, 0xd8, 0xff, 0x00]), 'image/jpeg'), true);
  assert.equal(matchesImageSignature(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), 'image/png'), true);
  assert.equal(matchesImageSignature(Buffer.from('GIF89a'), 'image/gif'), true);
  assert.equal(matchesImageSignature(Buffer.from('RIFF0000WEBP'), 'image/webp'), true);
  assert.equal(matchesImageSignature(Buffer.from('<script>'), 'image/png'), false);
  assert.equal(matchesImageSignature(Buffer.from('GIF89a'), 'image/jpeg'), false);
  assert.equal(matchesImageSignature(Buffer.from('plain text'), 'text/plain'), false);
});
