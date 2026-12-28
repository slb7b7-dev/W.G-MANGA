import { get, put } from '@vercel/blob';
import { isAdmin } from './auth.js';
export { isAdmin };

export const seedCatalog = {
  version: 1,
  mangas: [],
  chapters: [],
  characters: [],
  videos: [],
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

