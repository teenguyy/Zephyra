/**
 * ZEPHYRA — central site configuration.
 *
 * Everything the website states about the product lives here, so the
 * team can correct or extend it without touching components.
 *
 * Source of truth for "verified" facts: the ZEPHYRA app's Air screen
 * (public/app/air-screen.jpg). Anything not visible there is marked
 * `null` / `false` until the app team confirms it.
 */

export const site = {
  name: "ZEPHYRA",
  tagline: "Breathe Beyond Limits.",
  description:
    "A smart wearable personal air purifier with wireless air-quality monitoring.",
  /** Public URL of the deployed website, used for SEO metadata. */
  url: process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000",
  /** Optional contact address shown in the footer and FAQ. null = hidden. */
  contactEmail: null as string | null,
  /** Optional public repository / project page. null = hidden. */
  projectLink: null as string | null,
  copyrightYear: 2026,
} as const;

/** Hardware & app facts read directly from the app's Air screen. */
export const verified = {
  deviceName: "Pod",
  dustSensor: "GP2Y1014AU0F",
  envSensor: "DHT11",
  /** "Pod reads every 30 s" */
  readIntervalSeconds: 30,
  appTabs: ["Air", "History", "Devices", "Settings"] as const,
  /**
   * The app's Devices tab uses a Bluetooth icon. Treated as the wireless
   * link until the app team confirms the exact protocol.
   */
  wirelessLink: "Bluetooth",
  wirelessLinkConfirmed: false,
  envMetrics: ["Temperature", "Humidity", "Feels like", "Dew point"] as const,
} as const;

/**
 * Values copied from the reference screenshot, which the app itself labels
 * "Demo data". The website always shows them with a "Demo data" badge.
 */
export const demoReading = {
  dustIndex: 49,
  dustLabel: "Moderate",
  sensorMillivolts: 1143,
  updatedAt: "21:52",
  lastReadingSecondsAgo: 13,
  temperatureC: 26.0,
  humidityPct: 64,
  feelsLikeC: 26.4,
  dewPointC: 18.7,
  /**
   * Gauge scale for the visual only. Estimated from the screenshot (49 sits
   * about one third along the arc). Replace with the app's real scale.
   */
  gaugeMax: 150,
} as const;

/** Data flow shown in "How it works". */
export const dataFlow = {
  /**
   * Set true ONLY once the app team confirms readings are synced to a
   * cloud backend (e.g. Supabase). Until then the website does not claim it.
   */
  cloudSyncConfirmed: false,
  cloudSyncLabel: "Cloud sync",
} as const;
