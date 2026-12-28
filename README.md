# W.G MANGA

منصة قراءة ونشر مانجا عربية وإنجليزية. القراءة مجانية بالكامل؛ لا توجد اشتراكات أو فصول مدفوعة.

## Current architecture

- **Frontend:** Vite + vanilla JavaScript, Arabic RTL interface and installable PWA.
- **Hosting / API:** Vercel. Serverless API routes handle the public catalog, private media delivery, admin content access and image uploads.
- **Content storage:** Private Vercel Blob store for the manga catalog JSON, covers, character portraits and chapter pages.
- **Accounts and community:** Supabase Auth + PostgreSQL with Row Level Security for profiles, synchronized favorites/history, reader comments, public chat, reports, notifications and admin audit records.
- **Admin:** `/admin.html` manages manga, covers, characters, chapters, videos and backups. `/admin-community.html` provides authenticated moderation and reader notifications.

## Local development

```bash
npm install
npm run dev
```

## Production build

```bash
npm test
npm run build
npm run preview
```

## Required Vercel environment variables

| Variable | Purpose |
|---|---|
| `BLOB_READ_WRITE_TOKEN` | Private content and image storage |
| `WG_ADMIN_API_KEY` | Secret key for content-management API |
| `VITE_SUPABASE_URL` | Public Supabase project URL |
| `VITE_SUPABASE_ANON_KEY` | Public Supabase publishable key; protected by RLS |

Never expose the Blob token in browser code or Git. The Supabase publishable key is public by design; RLS and the admin RPC authorize access.

## Supabase

The active project uses the core W.G MANGA schema plus the repeatable migration in `supabase/migrations/`. Configure Auth email confirmation and add the production and preview site URLs to Supabase Auth redirect settings. The first confirmed account can claim site ownership once; additional admin access must be granted from the secured Supabase project.

## Important

- Manga content and images are stored privately; public API routes expose only catalog-linked assets.
- Uploads are limited to 3 MB and checked against their actual image signatures.
- All community tables have Row Level Security enabled.
- Admin moderation requires a signed-in Supabase account with the admin record.
- The PWA can be installed on supported devices. Native APK, IPA and EXE packages are separate release targets.
