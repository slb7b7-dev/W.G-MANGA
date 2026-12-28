# W.G MANGA — Cloudflare deployment

## Current state
The repository contains a Vite frontend starter. The sample manga titles are demonstration content, not an imported catalogue. Authentication, API routes, the chapter reader, admin workflows, moderation, chat, and payment processing still require implementation and testing.

## Deploy the frontend with Cloudflare Pages
1. Sign in to the Cloudflare dashboard.
2. Open **Workers & Pages** → **Create** → **Pages** → **Connect to Git**.
3. Authorize GitHub and select `slb7b7-dev/W.G-MANGA`.
4. Set production branch to `main`.
5. Framework preset: **Vite**; build command: `npm run build`; build output directory: `dist`.
6. Save and deploy. Future pushes to `main` trigger builds.

## Prepare D1
1. In Cloudflare, create a D1 database named `wg-manga-db`.
2. Copy its database ID into the `d1_databases` section of `wrangler.toml` and uncomment that section.
3. Apply the SQL migration using Wrangler: `npx wrangler d1 migrations apply wg-manga-db --remote`.
4. Do not store credentials or API tokens in Git. Use Cloudflare environment variables/secrets for runtime secrets.

## Prepare R2
1. Create an R2 bucket named `wg-manga-assets`.
2. Configure a private bucket binding for the future API. Do not expose private write credentials in browser code.
3. Store manga page images and cover images by object key; save only object keys in D1.

## Security and launch checklist
- Implement authentication in a server-side Worker; store salted password hashes using a reviewed password-hashing library. Never store plaintext passwords.
- Enforce authorization on every admin/editor endpoint; hiding admin buttons in the UI is not security.
- Validate uploads, image types, file sizes, and ownership. Rate-limit login, comments, and search endpoints.
- Add account verification, password reset, session rotation, CSRF protections where applicable, and audit logs.
- Add consent/privacy pages and moderation/reporting workflows before enabling public comments or chat.
- Configure a real domain and replace the placeholder sitemap URL in `public/robots.txt`.
- Add AdSense only after the site has substantial original content and the account/site are approved. Keep ad code and publisher settings out of secrets and do not promise approval.
- Test mobile layouts, accessibility, RTL/LTR, database migrations, backups, and production error handling.

## Local development
```sh
npm install
npm run dev
npm run build
```

The old SITE123 site is not modified by this repository or these deployment steps.
