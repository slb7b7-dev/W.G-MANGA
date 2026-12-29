import test from 'node:test';
import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { isAdmin } from '../lib/auth.js';
import { matchesImageSignature } from '../lib/image-validation.js';

const secret = 'test-only-session-secret';

function signedCookie(exp = Date.now() + 60_000) {
  const payload = Buffer.from(JSON.stringify({ exp, nonce: 'test-nonce' })).toString('base64url');
  const signature = createHmac('sha256', secret).update(payload).digest('base64url');
  return 'wg_admin_session=' + payload + '.' + signature;
}

test('admin session rejects missing, malformed, tampered and expired cookies', async () => {
  const env = { WG_ADMIN_SESSION_SECRET: secret };
  assert.equal(await isAdmin({ headers: {} }, { env }), false);
  assert.equal(await isAdmin({ headers: { cookie: 'wg_admin_session=broken' } }, { env }), false);
  assert.equal(await isAdmin({ headers: { cookie: signedCookie(Date.now() - 1000) } }, { env }), false);
  const [cookieName, token] = signedCookie().split('=');
  const [payload, signature] = token.split('.');
  const tampered = cookieName + '=' + payload + '.' + (signature[0] === 'A' ? 'B' : 'A') + signature.slice(1);
  assert.equal(await isAdmin({ headers: { cookie: tampered } }, { env }), false);
});

test('admin session accepts only a valid signed, unexpired cookie', async () => {
  const env = { WG_ADMIN_SESSION_SECRET: secret };
  assert.equal(await isAdmin({ headers: { cookie: signedCookie() } }, { env }), true);
  assert.equal(await isAdmin({ headers: { cookie: signedCookie() } }, { env: {} }), false);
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
