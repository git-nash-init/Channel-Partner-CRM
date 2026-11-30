import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const supabaseKey = (import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || import.meta.env.VITE_SUPABASE_ANON_KEY) as string | undefined;

/** False until .env holds this firm's own Supabase URL and publishable key. */
export const isSupabaseConfigured = !!supabaseUrl && !!supabaseKey && !/your[_-]/i.test(supabaseUrl + supabaseKey);

export const supabase = createClient(
  isSupabaseConfigured ? supabaseUrl! : 'https://not-configured.invalid',
  isSupabaseConfigured ? supabaseKey! : 'not-configured',
  { auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true } },
);
