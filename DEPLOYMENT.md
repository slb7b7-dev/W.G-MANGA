# W.G MANGA — deployment and operations

## Production stack

- Vercel project: `wg-manga`
- Framework: Vite
- Build command: `npm run build`
- Output directory: `dist`
- Content API: Vercel serverless functions under `api/`
- Private media/catalog: Vercel Blob
- Authentication and community database: Supabase

## Vercel environment

Set the following variables for Production, Preview and Development:

- `BLOB_READ_WRITE_TOKEN` — private Vercel Blob read/write token.
- `VITE_SUPABASE_URL` — Supabase project URL.
- `VITE_SUPABASE_ANON_KEY` — public Supabase publishable key. It is designed for browser use; access is controlled by Row Level Security.

Do not place Blob secrets in source files. The Supabase publishable key is public by design; never use a service-role key in the browser. After changing Vercel environment variables, create a new deployment so the Vite build receives the updated values.

## Supabase setup

1. Open the connected Supabase project and confirm the core W.G MANGA tables and functions exist.
2. Apply the SQL migration in `supabase/migrations/` after the core schema.
3. Enable email confirmation in Supabase Auth.
4. In Supabase **Authentication → URL Configuration**, set Site URL to `https://wg-manga.vercel.app` and add `https://wg-manga.vercel.app/**` to Redirect URLs. Add `https://*.vercel.app/**` only if preview deployments also need email callbacks.
5. Create the first owner account from the website, confirm its email, sign in, and use **تفعيل حساب مالك المنصة** on the account page. The owner-claim RPC succeeds only while no admin exists.
6. Do not expose service-role keys. The frontend uses only the publishable key and RLS.

## Content administration

- Open `/admin.html` and sign in with the Supabase owner account. The server verifies the access token through the protected `is_admin` RPC.
- Manage manga titles, covers, character portraits, chapter pages and videos.
- Export a JSON backup before bulk changes.
- Chapter pages and covers are stored in private Blob paths and delivered only when referenced by the catalog.
- Each upload is limited to 3 MB and checked for a matching JPEG, PNG, WEBP or GIF signature.
- Open `/admin-community.html` with the Supabase owner account to approve/reject comments, hide chat messages, review reports, process private contact messages, edit site announcements/support/payment URL/AdSense settings, list reader profiles, send notifications and inspect the audit log.

## User features

- Email/password registration, email confirmation, sign-in, sign-out and password reset.
- Cloud profile and cross-device favorites/reading-history synchronization.
- Public read-only chat with signed-in message posting.
- Comments are private to their author while pending and become public after moderation.
- Reports and notifications are scoped by user and admin RLS policies.

## Local validation

```bash
npm install
npm test
npm run build
npm run preview
```

Before promoting a deployment, verify:
- Homepage, search, manga cards and chapter reader.
- Registration, email confirmation, sign-in and password reset.
- Favorite/history sync after signing in on another device.
- Chat posting and comment moderation.
- Content admin login, cover upload, chapter upload and backup restore.
- Community admin permissions and report/notification actions.
- Mobile layout, RTL, PWA installation and private media delivery.

## Recovery

Keep a recent JSON content backup. Vercel deployments can be rolled back independently of the Blob store and Supabase database. Do not delete or reset the Supabase project when rolling back frontend code.
