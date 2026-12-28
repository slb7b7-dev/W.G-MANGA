import { createHmac, timingSafeEqual } from 'node:crypto';

function safeEqual(a, b) {
  const left = Buffer.from(String(a || ''));
  const right = Buffer.from(String(b || ''));
  return left.length === right.length && timingSafeEqual(left, right);
}

export async function isAdmin(req, options = {}) {
  const env = options.env || process.env;
  const secret = env.WG_ADMIN_SESSION_SECRET;
  if (!secret) return false;
  const cookieHeader = req?.headers?.cookie || '';
  const raw = cookieHeader.split(';').map(x => x.trim()).find(x => x.startsWith('wg_admin_session='));
  if (!raw) return false;
  const token = decodeURIComponent(raw.slice('wg_admin_session='.length));
  const [payload, signature] = token.split('.');
  if (!payload || !signature) return false;
  const expected = createHmac('sha256', secret).update(payload).digest('base64url');
  if (!safeEqual(signature, expected)) return false;
  try {
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    return Number.isFinite(data.exp) && data.exp > Date.now();
  } catch {
    return false;
  }
}
