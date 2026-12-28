# W.G MANGA

Arabic/English manga reading platform rebuild.

## Current status
This repository contains the initial responsive frontend shell:
- Arabic RTL layout
- Responsive home page and manga discovery grid
- Category filters and title search
- Placeholder manga cards (sample content only)
- Placeholder login and reader actions

## Development
```bash
npm install
npm run dev
```

## Build
```bash
npm run build
```

## Planned architecture
- Cloudflare Pages: frontend hosting
- Cloudflare Workers: API
- Cloudflare D1: users, manga, chapters, comments, favorites, reading history
- Cloudflare R2: covers and page images

## Important
Authentication, chapter reader, admin dashboard, chat, moderation, uploads, and AdSense placement are not implemented yet. Do not treat this starter as a production-ready site until those modules, security rules, and tests are completed.
