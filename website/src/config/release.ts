/**
 * ZEPHYRA — Android release configuration.
 *
 * Update this file for every new APK. The website reads it everywhere:
 * download section, version section, nav button and FAQ.
 *
 * Nothing here is invented: unknown values stay `null`, and the UI shows a
 * clear "not published yet" state instead of a fake download.
 *
 * The APK URL can also come from the environment (NEXT_PUBLIC_APK_URL), so a
 * new build can be linked without a code change.
 */

export type ReleaseNotes = {
  newFeatures: string[];
  improvements: string[];
  bugFixes: string[];
};

export type Release = {
  /** e.g. "1.0.0". null until the app team confirms it. */
  version: string | null;
  /** Android versionCode, optional. */
  versionCode: number | null;
  /** ISO date, e.g. "2026-11-20". */
  releaseDate: string | null;
  /** Human-readable size, e.g. "24.6 MB". */
  fileSize: string | null;
  /** e.g. "Android 8.0 (API 26) or newer". */
  minAndroid: string | null;
  /** Optional SHA-256 of the APK so users can verify the download. */
  sha256: string | null;
  notes: ReleaseNotes;
};

/** Direct, publicly accessible APK URL (e.g. a Supabase Storage public URL). */
export const apkUrl: string | null =
  process.env.NEXT_PUBLIC_APK_URL?.trim() || "/downloads/ZEPHYRA-v0.5.1.apk";

/** Newest release first. Add older releases below to build the timeline. */
export const releases: Release[] = [
  {
    version: "0.5.1",
    versionCode: 8,
    releaseDate: "2026-11-17",
    fileSize: "52.7 MB",
    minAndroid: "Android 7.0 (API 24) or newer",
    sha256: "74b062cf12cba1e4a8e060f4f07e635ad3fa142041d7e04861f64a067379b39f",
    notes: {
      newFeatures: [
        "New ZEPHYRA logo and app icon, matching this website",
        "Animated logo on the welcome screen",
        "Settings → Pendant light: live pendant preview, single LED or RGB ring, colour, brightness and light patterns",
        "Devices → Hardware: battery level and estimated time left for the pod and the pendant",
        "Send feedback from inside the app",
        "Settings → Website opens this site",
      ],
      improvements: [
        "Dark theme matched to the website's colours and fonts",
        "Black splash screen with the logo when the app opens",
        "Sensor pod labels and firmware set for the DHT11 sensor",
      ],
      bugFixes: [],
    },
  },
];

export const latestRelease: Release = releases[0];

export const isDownloadAvailable = apkUrl !== null;
