import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL;
const key = import.meta.env.VITE_SUPABASE_ANON_KEY;

if (url && key) {
  const client = createClient(url, key, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true
    }
  });
  window.wgSupabaseReady = Promise.resolve(client);
  window.dispatchEvent(new Event('wg-supabase-ready'));
} else {
  window.wgSupabaseReady = Promise.reject(new Error('Missing Supabase public configuration'));
  window.wgSupabaseReady.catch(() => {});
  window.dispatchEvent(new Event('wg-supabase-ready'));
}
