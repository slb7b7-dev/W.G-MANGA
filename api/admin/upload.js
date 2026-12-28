import { put } from '@vercel/blob';
import { sendJson, isAdmin } from '../../lib/catalog.js';

function readBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => { body += chunk; if (body.length > 4_300_000) reject(new Error('حجم طلب الصورة كبير. اختر صورة لا تتجاوز 3 ميجابايت.')); });
    req.on('end', () => { try { resolve(JSON.parse(body || '{}')); } catch { reject(new Error('Invalid JSON')); } });
    req.on('error', reject);
  });
}

export default async function handler(req, res) {
  if (!isAdmin(req)) return sendJson(res, 401, { error: 'Unauthorized' });
  if (req.method !== 'POST') return sendJson(res, 405, { error: 'Method not allowed' });
  try {
    const { filename, contentType, base64, purpose = 'page' } = await readBody(req);
    const allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
    if (!allowed.includes(contentType) || typeof base64 !== 'string' || base64.length > 4_200_000) return sendJson(res, 400, { error: 'Only JPG, PNG, WEBP and GIF images up to 3 MB are allowed.' });
    if (!/^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/.test(base64)) return sendJson(res, 400, { error: 'Invalid image encoding.' });
    const safeName = String(filename || 'page').replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 80);
    const bytes = Buffer.from(base64, 'base64');
    if (!bytes.length || bytes.length > 3 * 1024 * 1024) return sendJson(res, 413, { error: 'Image must be 3 MB or smaller.' });
    const signatures = {
      'image/jpeg': bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff,
      'image/png': bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])),
      'image/webp': bytes.length >= 12 && bytes.toString('ascii', 0, 4) === 'RIFF' && bytes.toString('ascii', 8, 12) === 'WEBP',
      'image/gif': bytes.length >= 6 && ['GIF87a', 'GIF89a'].includes(bytes.toString('ascii', 0, 6))
    };
    if (!signatures[contentType]) return sendJson(res, 400, { error: 'Image content does not match its declared format.' });
    const folders = { page: 'manga-pages', cover: 'manga-covers', character: 'character-portraits' };
    if (!Object.prototype.hasOwnProperty.call(folders, purpose)) return sendJson(res, 400, { error: 'Invalid upload purpose.' });
    const pathname = folders[purpose] + '/' + Date.now() + '-' + safeName;
    const blob = await put(pathname, bytes, { access: 'private', addRandomSuffix: false, contentType });
    return sendJson(res, 201, { ok: true, pathname: blob.pathname, size: bytes.length, contentType });
  } catch (error) {
    console.error('Admin upload error:', error);
    return sendJson(res, 400, { error: error.message || 'Upload failed' });
  }
}
