import { timingSafeEqual } from 'node:crypto';

export function isAdmin(req) {
  const expected = process.env.WG_ADMIN_API_KEY;
  const provided = req?.headers?.['x-admin-key'];
  if (!expected || typeof provided !== 'string') return false;
  const expectedBytes = Buffer.from(expected, 'utf8');
  const providedBytes = Buffer.from(provided, 'utf8');
  return expectedBytes.length === providedBytes.length && timingSafeEqual(expectedBytes, providedBytes);
}
