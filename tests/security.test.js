import test from 'node:test';
import assert from 'node:assert/strict';
import { isAdmin } from '../lib/auth.js';
import { matchesImageSignature } from '../lib/image-validation.js';

test('admin API key validation rejects missing and incorrect credentials', () => {
  const previous = process.env.WG_ADMIN_API_KEY;
  process.env.WG_ADMIN_API_KEY = 'test-only-admin-secret';
  try {
    assert.equal(isAdmin({ headers: {} }), false);
    assert.equal(isAdmin({ headers: { 'x-admin-key': ['test-only-admin-secret'] } }), false);
    assert.equal(isAdmin({ headers: { 'x-admin-key': 'wrong-secret' } }), false);
    assert.equal(isAdmin({ headers: { 'x-admin-key': 'test-only-admin-secret' } }), true);
  } finally {
    if (previous === undefined) delete process.env.WG_ADMIN_API_KEY;
    else process.env.WG_ADMIN_API_KEY = previous;
  }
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
