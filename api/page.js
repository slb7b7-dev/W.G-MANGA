import { get } from '@vercel/blob';
import { readCatalog } from '../lib/catalog.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') { res.statusCode = 405; return res.end('Method not allowed'); }
  const pathname = String(req.query?.pathname || '');
  if (!pathname.startsWith('manga-pages/') || pathname.includes('..')) { res.statusCode = 400; return res.end('Invalid page'); }
  try {
    const catalog = await readCatalog();
    const published = catalog.chapters.some(chapter => Array.isArray(chapter.pages) && chapter.pages.some(page => page.pathname === pathname));
    if (!published) { res.statusCode = 404; return res.end('Not found'); }
    const result = await get(pathname, { access: 'private' });
    if (!result || result.statusCode !== 200) { res.statusCode = 404; return res.end('Not found'); }
    res.statusCode = 200;
    res.setHeader('Content-Type', result.blob.contentType || 'application/octet-stream');
    res.setHeader('Cache-Control', 'public, max-age=300, stale-while-revalidate=3600');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    result.stream.pipeTo(new WritableStream({
      write(chunk) { res.write(Buffer.from(chunk)); },
      close() { res.end(); },
      abort() { res.end(); }
    })).catch(() => { if (!res.writableEnded) res.end(); });
  } catch (error) {
    console.error('Page delivery error:', error);
    res.statusCode = 500; res.end('Unable to load page');
  }
}
