import { Calendar, CheckCircle2, Download as DownloadIcon, FileDown, HardDrive, Info, PackageOpen, Rocket, ShieldAlert, ShieldCheck, Smartphone, Tag } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { MagneticButton } from "@/components/ui/MagneticButton";
import { Particles } from "@/components/ui/Particles";
import { apkUrl, isDownloadAvailable, latestRelease as r } from "@/config/release";
import { site } from "@/config/site";
import { formatDate } from "@/lib/format";

const INSTALL_STEPS = [
  { I: DownloadIcon, t: "Tap Download APK", b: "The file is saved to your phone's Downloads." },
  { I: FileDown, t: "Open the downloaded file", b: "Use your notification bar or the Files app." },
  { I: ShieldCheck, t: "Allow this source if asked", b: "Android may ask you to allow installs from your browser. Allow it for this install only." },
  { I: PackageOpen, t: "Install", b: "Tap Install and wait a few seconds." },
  { I: Rocket, t: `Open ${site.name}`, b: "Launch the app and pair your device." },
];

export function Download() {
  const meta = [
    { I: Tag, k: "Version", v: r.version },
    { I: HardDrive, k: "File size", v: r.fileSize },
    { I: Calendar, k: "Released", v: r.releaseDate ? formatDate(r.releaseDate) : null },
    { I: Smartphone, k: "Android", v: r.minAndroid },
  ];

  return (
    <section id="download" aria-labelledby="download-title" className="section">
      <div className="container-z">
        <SectionHeading
          id="download-title"
          index="06"
          eyebrow="Download"
          title={<>Get the <span className="text-gradient">app.</span></>}
          intro={`${site.name} for Android is distributed as an APK, straight from this website. It is not on Google Play, the App Store or the Microsoft Store.`}
        />

        <Reveal
          className="relative isolate overflow-hidden rounded-[2.2rem] border border-line-strong p-7 sm:p-12"
          style={{ background: "radial-gradient(120% 120% at 0% 0%, rgba(233,175,69,.18), transparent 50%), radial-gradient(100% 100% at 100% 100%, rgba(38,184,169,.15), transparent 55%), var(--color-card)" }}
        >
          <Particles count={16} seed={21} />
          <div className="relative grid gap-10 lg:grid-cols-[1.1fr_1fr] lg:items-end">
            <div>
              <span className="inline-flex items-center gap-2 rounded-full border border-line bg-white/[0.04] px-3 py-1.5 text-xs text-mute">
                <span className={`size-1.5 rounded-full ${isDownloadAvailable ? "animate-pulse-dot bg-teal" : "bg-mute"}`} aria-hidden />
                {isDownloadAvailable ? "Available now · Android" : "Release pending · Android"}
              </span>
              <h3 className="mt-6 font-display text-[clamp(2rem,4.6vw,3.6rem)] leading-[1] font-bold tracking-tight uppercase">
                Download<br />{site.name} APK
              </h3>

              <div className="mt-8 flex flex-wrap items-center gap-3">
                {isDownloadAvailable ? (
                  <MagneticButton
                    href={apkUrl!}
                    download
                    rel="noopener"
                    icon={<DownloadIcon className="size-5" aria-hidden />}
                    className="!min-h-14 !px-8 !text-base"
                  >
                    Download {site.name} APK
                  </MagneticButton>
                ) : (
                  <>
                    <MagneticButton disabled icon={<DownloadIcon className="size-5" aria-hidden />} className="!min-h-14 !px-8 !text-base">
                      APK not published yet
                    </MagneticButton>
                    <MagneticButton href="#feedback" variant="ghost">Tell us you&apos;re interested</MagneticButton>
                  </>
                )}
              </div>
              {!isDownloadAvailable && (
                <p className="mt-4 flex max-w-md items-start gap-2 text-sm text-mute">
                  <Info className="mt-0.5 size-4 shrink-0 text-amber" aria-hidden />
                  The first public APK hasn&apos;t been released yet. The download will appear right here as soon as it is.
                </p>
              )}
            </div>

            <dl className="grid grid-cols-2 gap-3">
              {meta.map(({ I, k, v }) => (
                <div key={k} className="rounded-2xl border border-line bg-black/25 p-4 backdrop-blur">
                  <dt className="flex items-center gap-2 text-xs text-mute"><I className="size-3.5" aria-hidden />{k}</dt>
                  <dd className={`mt-2 font-display text-lg font-semibold ${v ? "" : "text-mute/70"}`}>{v ?? "To be announced"}</dd>
                </div>
              ))}
            </dl>
          </div>

          {r.sha256 && (
            <p className="relative mt-8 text-xs break-all text-mute">
              SHA-256: <code className="font-mono text-ink/80">{r.sha256}</code>
            </p>
          )}
        </Reveal>

        <div className="mt-6 grid gap-6 lg:grid-cols-[1.5fr_1fr]">
          <Reveal className="glass rounded-[var(--radius-card)] p-7 sm:p-9">
            <h3 className="text-xl font-semibold">How to install</h3>
            <ol className="mt-6 space-y-5">
              {INSTALL_STEPS.map(({ I, t, b }, i) => (
                <li key={t} className="grid grid-cols-[2.5rem_1fr] gap-4">
                  <span className="relative grid size-10 place-items-center rounded-xl bg-white/[0.05] text-amber">
                    <I className="size-[18px]" aria-hidden />
                    <span className="absolute -top-1.5 -right-1.5 grid size-5 place-items-center rounded-full bg-amber font-mono text-[0.6rem] font-bold text-[#1a1206]">{i + 1}</span>
                  </span>
                  <div>
                    <p className="font-semibold">{t}</p>
                    <p className="text-sm text-mute">{b}</p>
                  </div>
                </li>
              ))}
            </ol>
          </Reveal>

          <div className="grid gap-6">
            <Reveal delay={0.1} className="rounded-[var(--radius-card)] border border-amber/25 bg-amber/[0.06] p-7">
              <ShieldAlert className="size-6 text-amber" aria-hidden />
              <h3 className="mt-4 font-semibold">Download only from here</h3>
              <p className="mt-2 text-sm leading-relaxed text-mute">
                Only install {site.name} from this official website. APKs from other sites can be modified or unsafe.
                {r.sha256 ? " Compare the SHA-256 above with your file if you want to be sure." : ""}
              </p>
            </Reveal>
            <Reveal delay={0.18} className="glass rounded-[var(--radius-card)] p-7">
              <CheckCircle2 className="size-6 text-teal" aria-hidden />
              <h3 className="mt-4 font-semibold">After installing</h3>
              <p className="mt-2 text-sm leading-relaxed text-mute">
                You can turn &quot;Install unknown apps&quot; back off for your browser in Android Settings. The app stays installed.
              </p>
            </Reveal>
          </div>
        </div>
      </div>
    </section>
  );
}
