import { readCatalog, sendJson } from '../lib/catalog.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') return sendJson(res, 405, { error: 'Method not allowed' });
  try {
    const catalog = await readCatalog();
    const mangas = catalog.mangas.map(({ id, title, englishTitle, genre, status, description, cover, coverPath, imagePath, artworkImages }) => ({ id, title, englishTitle, genre, status, description, imagePath: imagePath || '', artworkImages: Array.isArray(artworkImages) ? artworkImages.slice(0, 7).filter(Boolean).map(path => '/api/media?pathname=' + encodeURIComponent(path)) : (imagePath ? ['/api/media?pathname=' + encodeURIComponent(imagePath)] : []), cover: coverPath ? '/api/media?pathname=' + encodeURIComponent(coverPath) : (cover || '') }));
    const chapters = catalog.chapters.map(({ id, mangaId, title, number, pages }) => ({ id, mangaId, title, number, pages: Array.isArray(pages) ? pages.map(({ pathname }) => ({ pathname })) : [] }));
    return sendJson(res, 200, { ok: true, catalog: { mangas, chapters, characters: catalog.characters.map(({ id, name, role, description, mangaId, image, imagePath }) => ({ id, name, role, description, mangaId, image: imagePath ? '/api/media?pathname=' + encodeURIComponent(imagePath) : (image || '') })), videos: catalog.videos, announcements: catalog.announcements } });
  } catch (error) {
    console.error('Public catalog error:', error);
    return sendJson(res, 500, { error: 'Unable to load content' });
  }
}
