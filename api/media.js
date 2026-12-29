import { get } from '@vercel/blob';
import { readCatalog } from '../lib/catalog.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') { res.statusCode = 405; return res.end('Method not allowed'); }
  const pathname = String(req.query?.pathname || '');
  const allowedPrefix = ['manga-pages/', 'manga-covers/', 'manga-artwork/', 'character-portraits/'].some(prefix => pathname.startsWith(prefix));
  if (!allowedPrefix || pathname.includes('..')) { res.statusCode = 400; return res.end('Invalid image'); }
  try {
    const catalog = await readCatalog();
    const published = catalog.mangas.some(item => item.coverPath === pathname || item.imagePath === pathname || (Array.isArray(item.artworkImages) && item.artworkImages.includes(pathname))) ||
      catalog.characters.some(item => item.imagePath === pathname) ||
      catalog.chapters.some(chapter => Array.isArray(chapter.pages) && chapter.pages.some(page => page.pathname === pathname));
    if (!published) { res.statusCode = 404; return res.end('Not found'); }
    const result = await get(pathname, { access: 'private' });
    if (!result || result.statusCode !== 200) { res.statusCode = 404; return res.end('Not found'); }
    res.statusCode = 200;
    res.setHeader('Content-Type', result.blob.contentType || 'application/octet-stream');
    res.setHeader('Cache-Control', 'public, max-age=300, stale-while-revalidate=3600');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    const bytes = await new Response(result.stream).arrayBuffer();
    res.setHeader('Content-Length', String(bytes.byteLength));
    res.end(Buffer.from(bytes));
  } catch (error) {
    console.error('Media delivery error:', error);
    res.statusCode = 500; res.end('Unable to load image');
  }
}
