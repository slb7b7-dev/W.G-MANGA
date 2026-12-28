export async function isAdmin(req, options = {}) {
  const fetchImpl = options.fetchImpl || fetch;
  const env = options.env || process.env;
  const authorization = req?.headers?.authorization;
  const match = typeof authorization === 'string' ? authorization.match(/^Bearer\s+([A-Za-z0-9._~-]+)$/i) : null;
  if (!match) return false;

  const supabaseUrl = env.SUPABASE_URL || env.VITE_SUPABASE_URL;
  const publishableKey = env.SUPABASE_PUBLISHABLE_KEY || env.VITE_SUPABASE_ANON_KEY;
  if (!supabaseUrl || !publishableKey) return false;

  try {
    const response = await fetchImpl(`${supabaseUrl.replace(/\/$/, '')}/rest/v1/rpc/is_admin`, {
      method: 'POST',
      headers: {
        apikey: publishableKey,
        Authorization: `Bearer ${match[1]}`,
        'Content-Type': 'application/json'
      },
      body: '{}'
    });
    if (!response.ok) return false;
    return (await response.json()) === true;
  } catch {
    return false;
  }
}
