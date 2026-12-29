import { put } from '@vercel/blob';
import { randomUUID } from 'node:crypto';
import { sendJson, isAdmin } from '../../lib/catalog.js';
import { matchesImageSignature } from '../../lib/image-validation.js';

function readBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    let tooLarge = false;
    req.on('data', chunk => { if (tooLarge) return; body += chunk; if (body.length > 4_300_000) { tooLarge = true; reject(new Error('حجم طلب الصورة كبير. اختر صورة لا تتجاوز 3 ميجابايت.')); } });
    req.on('end', () => { try { resolve(JSON.parse(body || '{}')); } catch { reject(new Error('Invalid JSON')); } });
    req.on('error', reject);
  });
}

export default async function handler(req, res) {
  if (!(await isAdmin(req))) return sendJson(res, 401, { error: 'Unauthorized' });
  if (req.method !== 'POST') return sendJson(res, 405, { error: 'Method not allowed' });
  try {
    const { filename, contentType, base64, purpose = 'page' } = await readBody(req);
    const allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
    if (!allowed.includes(contentType) || typeof base64 !== 'string' || base64.length > 4_200_000) return sendJson(res, 400, { error: 'Only JPG, PNG, WEBP and GIF images up to 3 MB are allowed.' });
    if (!/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(base64)) return sendJson(res, 400, { error: 'Invalid image encoding.' });
    const safeName = String(filename || 'page').replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 80);
    const bytes = Buffer.from(base64, 'base64');
    if (!bytes.length || bytes.length > 3 * 1024 * 1024) return sendJson(res, 413, { error: 'Image must be 3 MB or smaller.' });
    if (!matchesImageSignature(bytes, contentType)) return sendJson(res, 400, { error: 'Image content does not match its declared format.' });
    const folders = { page: 'manga-pages', cover: 'manga-covers', character: 'character-portraits', manga: 'manga-artwork' };
    if (!Object.prototype.hasOwnProperty.call(folders, purpose)) return sendJson(res, 400, { error: 'Invalid upload purpose.' });
    const pathname = folders[purpose] + '/' + randomUUID() + '-' + safeName;
    const blob = await put(pathname, bytes, { access: 'private', addRandomSuffix: false, contentType });
    return sendJson(res, 201, { ok: true, pathname: blob.pathname, size: bytes.length, contentType });
  } catch (error) {
    console.error('Admin upload error:', error);
    return sendJson(res, 400, { error: error.message || 'Upload failed' });
  }
}
