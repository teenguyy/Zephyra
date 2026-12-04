import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { integrations, isSupabaseConfigured } from "@/config/integrations";

let client: SupabaseClient | null = null;

/**
 * Browser-safe Supabase client using the publishable (anon) key.
 * Returns null when env vars are missing, so the site still works as a
 * purely informational website.
 */
export function getSupabase(): SupabaseClient | null {
  if (!isSupabaseConfigured) return null;
  if (!client) {
    client = createClient(integrations.supabase.url!, integrations.supabase.anonKey!, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
  }
  return client;
}
