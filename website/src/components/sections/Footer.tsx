import { ArrowUp, Download, Mail } from "lucide-react";
import { Logo } from "@/components/ui/Logo";
import { NAV_LINKS } from "@/config/nav";
import { site } from "@/config/site";
import { latestRelease } from "@/config/release";

export function Footer() {
  return (
    <footer className="relative overflow-hidden border-t border-line pt-20 pb-8">
      <div className="container-z">
        <div className="grid gap-12 md:grid-cols-[1.4fr_1fr_1fr]">
          <div>
            <Logo />
            <p className="mt-5 max-w-sm text-mute">{site.description}</p>
            <a href="#download" className="mt-7 inline-flex items-center gap-2 rounded-full bg-amber px-5 py-3 text-sm font-semibold text-[#1a1206]">
              <Download className="size-4" aria-hidden />Download APK
            </a>
          </div>
          <nav aria-label="Footer">
            <p className="eyebrow">Explore</p>
            <ul className="mt-5 grid gap-3 text-sm">
              {[...NAV_LINKS.slice(1), { href: "#download", label: "Download" }, { href: "#versions", label: "Versions" }].map((l) => (
                <li key={l.href}><a href={l.href} className="text-mute transition-colors hover:text-ink">{l.label}</a></li>
              ))}
            </ul>
          </nav>
          <div>
            <p className="eyebrow">Project</p>
            <ul className="mt-5 grid gap-3 text-sm text-mute">
              <li>Android app {latestRelease.version ? `v${latestRelease.version}` : "· release pending"}</li>
              {site.contactEmail && (
                <li><a href={`mailto:${site.contactEmail}`} className="inline-flex items-center gap-2 hover:text-ink"><Mail className="size-4" aria-hidden />{site.contactEmail}</a></li>
              )}
              {site.projectLink && <li><a href={site.projectLink} className="hover:text-ink" rel="noopener" target="_blank">Project page</a></li>}
              <li><a href="#feedback" className="hover:text-ink">Send feedback</a></li>
            </ul>
          </div>
        </div>

        <p aria-hidden className="pointer-events-none mt-20 text-center font-display text-[clamp(4rem,19vw,17rem)] leading-[0.8] font-bold tracking-[-0.06em] text-transparent select-none [-webkit-text-stroke:1px_rgba(255,255,255,.09)]">
          {site.name}
        </p>

        <div className="mt-8 flex flex-col items-start justify-between gap-4 border-t border-line pt-6 text-xs text-mute sm:flex-row sm:items-center">
          <p>© {site.copyrightYear} {site.name} · {site.tagline} Values marked &ldquo;Demo data&rdquo; are samples, not live readings.</p>
          <a href="#top" className="inline-flex items-center gap-2 rounded-full border border-line px-3 py-1.5 hover:text-ink">
            <ArrowUp className="size-3.5" aria-hidden />Back to top
          </a>
        </div>
      </div>
    </footer>
  );
}
