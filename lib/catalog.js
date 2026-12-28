import { get, put } from '@vercel/blob';
import { timingSafeEqual } from 'node:crypto';

export const seedCatalog = {
  version: 1,
  mangas: [{ id: 'empty-desert', title: 'الصحراى الخالية', englishTitle: 'Empty Desert', genre: 'حرب', status: 'مستمرة', description: 'عمل W.G MANGA — قصة حرب ومغامرة في عالم صحراوي.', cover: '', createdAt: '2026-12-28T00:00:00.000Z' }],
  chapters: [],
  characters: [],
  videos: [{ id: 'kingdom-episode-1', title: 'كيندوم', episode: 'الحلقة 1', date: '2026-12-28', videoUrl: '' }],
  announcements: []
};

export async function readCatalog() {
  try {
    const result = await get('database/catalog.json', { access: 'private' });
    if (!result || result.statusCode !== 200) return seedCatalog;
    const raw = await new Response(result.stream).text();
    const parsed = JSON.parse(raw);
    return {
      version: 1,
      mangas: Array.isArray(parsed.mangas) ? parsed.mangas : [],
      chapters: Array.isArray(parsed.chapters) ? parsed.chapters : [],
      characters: Array.isArray(parsed.characters) ? parsed.characters : [],
      videos: Array.isArray(parsed.videos) ? parsed.videos : [],
      announcements: Array.isArray(parsed.announcements) ? parsed.announcements : []
    };
  } catch (error) {
    if (error?.statusCode === 404 || error?.name === 'BlobNotFoundError') return seedCatalog;
    throw error;
  }
}

export async function writeCatalog(catalog) {
  await put('database/catalog.json', JSON.stringify(catalog), {
    access: 'private',
    addRandomSuffix: false,
    allowOverwrite: true,
    contentType: 'application/json'
  });
}

export function sendJson(res, status, data) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(data));
}

export function isAdmin(req) {
  const expected = process.env.WG_ADMIN_API_KEY;
  const provided = req.headers['x-admin-key'];
  if (!expected || typeof provided !== 'string') return false;
  const expectedBytes = Buffer.from(expected, 'utf8');
  const providedBytes = Buffer.from(provided, 'utf8');
  return expectedBytes.length === providedBytes.length && timingSafeEqual(expectedBytes, providedBytes);
}
