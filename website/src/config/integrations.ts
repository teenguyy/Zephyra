/**
 * ZEPHYRA — integration points for later.
 *
 * The website works fully without any of these. Fill them in once the app
 * team shares its API and data model; components already read from here.
 */

export const integrations = {
  supabase: {
    url: process.env.NEXT_PUBLIC_SUPABASE_URL?.trim() || null,
    /** Publishable / anon key only. NEVER the service_role key. */
    anonKey: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY?.trim() || null,
    feedbackTable: "feedback",
  },

  /**
   * Live monitoring preview. Keep `enabled: false` until a public, read-only
   * source of real readings exists (e.g. an RLS-protected view of aggregated,
   * non-personal data). The site never fakes live data: while disabled, all
   * dashboards show the app's own demo values with a "Demo data" badge.
   */
  liveData: {
    enabled: false,
    /** Supabase table or view name, once confirmed. */
    source: null as string | null,
  },

  /** Base URL of the app's own API, if the team exposes one. */
  appApiBaseUrl: process.env.NEXT_PUBLIC_APP_API_URL?.trim() || null,
} as const;

export const isSupabaseConfigured =
  integrations.supabase.url !== null && integrations.supabase.anonKey !== null;
