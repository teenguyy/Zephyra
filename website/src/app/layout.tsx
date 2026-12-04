import type { Metadata, Viewport } from "next";
import "./globals.css";
import { site } from "@/config/site";
import { MotionProvider } from "@/components/ui/MotionProvider";

export const metadata: Metadata = {
  metadataBase: new URL(site.url),
  title: {
    default: `${site.name} — ${site.tagline}`,
    template: `%s · ${site.name}`,
  },
  description:
    "ZEPHYRA is a smart wearable personal air purifier with wireless air-quality monitoring. Learn how it works, explore the companion app and download the Android APK.",
  keywords: [
    "ZEPHYRA",
    "wearable air purifier",
    "personal air purifier",
    "air quality monitor",
    "dust sensor",
    "Android app",
  ],
  openGraph: {
    type: "website",
    title: `${site.name} — ${site.tagline}`,
    description: site.description,
    siteName: site.name,
  },
  twitter: {
    card: "summary_large_image",
    title: `${site.name} — ${site.tagline}`,
    description: site.description,
  },
  robots: { index: true, follow: true },
};

export const viewport: Viewport = {
  themeColor: "#080909",
  colorScheme: "dark",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className="antialiased">
      <body className="grain min-h-dvh">
        <MotionProvider>{children}</MotionProvider>
      </body>
    </html>
  );
}
