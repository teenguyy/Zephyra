import { Bug, Clock3, Smartphone, Sparkles, Wrench } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { releases, type Release } from "@/config/release";
import { formatDate } from "@/lib/format";

export function Versions() {
  const published = releases.filter((r) => r.version);
  const latest = releases[0];

  return (
    <section id="versions" aria-labelledby="versions-title" className="section pt-0">
      <div className="container-z">
        <SectionHeading
          id="versions-title"
          index="07"
          eyebrow="Version information"
          title={<>Release <span className="text-mute">notes.</span></>}
        />

        <div className="grid gap-6 lg:grid-cols-[1fr_2fr]">
          <Reveal className="glass h-fit rounded-[var(--radius-card)] p-7 lg:sticky lg:top-28">
            <p className="eyebrow">Current version</p>
            <p className={`mt-4 font-display text-5xl font-bold ${latest.version ? "text-gradient" : "text-mute/60"}`}>
              {latest.version ? `v${latest.version}` : "—"}
            </p>
            <p className="mt-2 text-sm text-mute">
              {latest.releaseDate ? `Released ${formatDate(latest.releaseDate)}` : "No public release yet"}
            </p>
            <div className="hairline my-6" />
            <p className="flex items-center gap-2 text-sm font-semibold"><Smartphone className="size-4 text-teal" aria-hidden />Compatibility</p>
            <p className="mt-2 text-sm text-mute">{latest.minAndroid ?? "Android only. Minimum version to be confirmed."}</p>
          </Reveal>

          {published.length > 0 ? (
            <ol className="relative space-y-5 border-l border-line-strong pl-6 sm:pl-8">
              {published.map((r, i) => (
                <Reveal as="li" key={r.version} delay={i * 0.08} className="relative">
                  <span aria-hidden className={`absolute top-7 -left-[calc(1.5rem+5px)] size-2.5 rounded-full sm:-left-[calc(2rem+5px)] ${i === 0 ? "bg-amber shadow-[0_0_14px_#e9af45]" : "bg-mute"}`} />
                  <ReleaseCard r={r} latest={i === 0} />
                </Reveal>
              ))}
            </ol>
          ) : (
            <Reveal className="relative overflow-hidden rounded-[var(--radius-card)] border border-dashed border-line-strong p-8 sm:p-10">
              <Clock3 className="size-7 text-amber" aria-hidden />
              <h3 className="mt-5 text-2xl font-semibold">The first release is on its way</h3>
              <p className="mt-3 max-w-xl leading-relaxed text-mute">
                Release notes will appear here as a timeline once the first APK is published: new features, improvements and bug
                fixes for every version.
              </p>
              <ul className="mt-8 grid gap-3 sm:grid-cols-3" aria-label="What each release will list">
                {[
                  { I: Sparkles, t: "New features" },
                  { I: Wrench, t: "Improvements" },
                  { I: Bug, t: "Bug fixes" },
                ].map(({ I, t }) => (
                  <li key={t} className="flex items-center gap-3 rounded-2xl border border-line bg-white/[0.02] px-4 py-3 text-sm text-mute">
                    <I className="size-4 text-teal" aria-hidden />{t}
                  </li>
                ))}
              </ul>
            </Reveal>
          )}
        </div>
      </div>
    </section>
  );
}

function ReleaseCard({ r, latest }: { r: Release; latest: boolean }) {
  const groups = [
    { I: Sparkles, t: "New features", items: r.notes.newFeatures, c: "text-amber" },
    { I: Wrench, t: "Improvements", items: r.notes.improvements, c: "text-teal" },
    { I: Bug, t: "Bug fixes", items: r.notes.bugFixes, c: "text-[#e5675b]" },
  ].filter((g) => g.items.length);
  return (
    <article className="glass rounded-[var(--radius-card)] p-7">
      <div className="flex flex-wrap items-center gap-3">
        <h3 className="font-display text-2xl font-bold">v{r.version}</h3>
        {latest && <span className="rounded-full bg-amber/15 px-2.5 py-1 text-xs font-semibold text-amber">Latest</span>}
        {r.releaseDate && <span className="text-sm text-mute">{formatDate(r.releaseDate)}</span>}
      </div>
      {groups.length === 0 && <p className="mt-3 text-sm text-mute">No notes for this release.</p>}
      <div className="mt-5 grid gap-5 sm:grid-cols-2">
        {groups.map(({ I, t, items, c }) => (
          <div key={t}>
            <p className={`flex items-center gap-2 text-sm font-semibold ${c}`}><I className="size-4" aria-hidden />{t}</p>
            <ul className="mt-2 space-y-1.5 text-sm text-mute">
              {items.map((x) => <li key={x} className="flex gap-2"><span aria-hidden>·</span>{x}</li>)}
            </ul>
          </div>
        ))}
      </div>
    </article>
  );
}
