import { readCatalog, writeCatalog, sendJson, isAdmin } from '../../lib/catalog.js';

function readBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => { body += chunk; if (body.length > 1_000_000) reject(new Error('Request too large')); });
    req.on('end', () => { try { resolve(JSON.parse(body || '{}')); } catch { reject(new Error('Invalid JSON')); } });
    req.on('error', reject);
  });
}

export default async function handler(req, res) {
  if (!(await isAdmin(req))) return sendJson(res, 401, { error: 'Unauthorized' });
  try {
    if (req.method === 'GET') return sendJson(res, 200, { ok: true, catalog: await readCatalog() });
    if (req.method !== 'PUT') return sendJson(res, 405, { error: 'Method not allowed' });
    const body = await readBody(req);
    const catalog = body.catalog;
    const keys = ['mangas', 'chapters', 'characters', 'videos', 'announcements'];
    if (!catalog || typeof catalog !== 'object' || keys.some(key => !Array.isArray(catalog[key]))) {
      return sendJson(res, 400, { error: 'Catalog must include mangas, chapters, characters, videos and announcements arrays.' });
    }
    if (keys.some(key => catalog[key].length > 5000)) return sendJson(res, 413, { error: 'Catalog item limit exceeded.' });
    await writeCatalog({ version: 1, ...Object.fromEntries(keys.map(key => [key, catalog[key]])) });
    return sendJson(res, 200, { ok: true, savedAt: new Date().toISOString() });
  } catch (error) {
    console.error('Admin content error:', error);
    return sendJson(res, error.message === 'Request too large' ? 413 : 400, { error: error.message || 'Unable to save catalog' });
  }
}
