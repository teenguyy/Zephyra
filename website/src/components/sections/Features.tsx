"use client";

import { Activity, Bluetooth, Droplet, Fan, Gauge, RefreshCw, SlidersHorizontal, Thermometer, FlaskConical } from "lucide-react";
import type { LucideIcon } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { verified } from "@/config/site";

type Feature = { I: LucideIcon; t: string; b: string; tone: "amber" | "teal"; source: string; wide?: boolean };

/** Every feature here is visible in the app's Air screen or the project brief (`source`). */
const FEATURES: Feature[] = [
  { I: Gauge, t: "Dust index", tone: "amber", wide: true, source: "Air screen",
    b: `A single, easy-to-read number on a live gauge, with a plain-language level such as "Moderate". Shown alongside the ${verified.dustSensor} optical dust sensor's raw reading.` },
  { I: Fan, t: "Personal air purification", tone: "teal", source: "Project brief",
    b: "A wearable purifier that works on the air close to you, wherever you go." },
  { I: Thermometer, t: "Temperature & feels-like", tone: "amber", source: "Air screen",
    b: `Ambient temperature from the ${verified.envSensor} sensor, plus a feels-like value.` },
  { I: Droplet, t: "Humidity & dew point", tone: "teal", source: "Air screen",
    b: "Relative humidity and dew point, to show how damp or dry the air is." },
  { I: RefreshCw, t: "Automatic & on-demand reads", tone: "amber", source: "Air screen",
    b: `The ${verified.deviceName} reads every ${verified.readIntervalSeconds} s. Tap Read now for a fresh reading, and see how long ago the last one arrived.` },
  { I: Activity, t: "History", tone: "teal", source: "History tab",
    b: "A dedicated History tab to look back at previous readings." },
  { I: Bluetooth, t: "Wireless device pairing", tone: "amber", source: "Devices tab",
    b: `Connect and manage your ${verified.deviceName} from the Devices tab, with no cables.` },
  { I: SlidersHorizontal, t: "Settings", tone: "teal", source: "Settings tab",
    b: "Settings in one place, in a tab of their own." },
  { I: FlaskConical, t: "Demo mode", tone: "amber", source: "Air screen",
    b: "Explore the app with clearly labelled demo data before your device is connected." },
];

export function Features() {
  return (
    <section id="features" aria-labelledby="features-title" className="section">
      <div aria-hidden className="pointer-events-none absolute inset-x-0 top-1/3 -z-10 mx-auto h-[40rem] max-w-4xl rounded-full bg-[radial-gradient(circle,rgba(38,184,169,.08),transparent_65%)]" />
      <div className="container-z">
        <SectionHeading
          id="features-title"
          index="03"
          eyebrow="Features"
          title={<>Everything you need <span className="text-gradient">to see the air.</span></>}
          intro="Every feature below is either visible in the ZEPHYRA app today or part of the project brief. Each card says which."
        />

        <ul className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {FEATURES.map((f, i) => (
            <Reveal as="li" key={f.t} delay={(i % 3) * 0.08} className={f.wide ? "sm:col-span-2 lg:col-span-1 lg:row-span-2" : ""}>
              <FeatureCard f={f} />
            </Reveal>
          ))}
        </ul>
      </div>
    </section>
  );
}

function FeatureCard({ f }: { f: Feature }) {
  const rgb = f.tone === "amber" ? "233,175,69" : "38,184,169";
  return (
    <article
      onPointerMove={(e) => {
        const r = e.currentTarget.getBoundingClientRect();
        e.currentTarget.style.setProperty("--mx", `${e.clientX - r.left}px`);
        e.currentTarget.style.setProperty("--my", `${e.clientY - r.top}px`);
      }}
      className="glass group relative flex h-full flex-col overflow-hidden rounded-[var(--radius-card)] p-7 transition-[transform,border-color] duration-500 ease-[var(--ease-out-expo)] hover:-translate-y-1.5 hover:border-white/15"
    >
      {/* cursor spotlight */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 opacity-0 transition-opacity duration-500 group-hover:opacity-100"
        style={{ background: `radial-gradient(380px circle at var(--mx,50%) var(--my,50%), rgba(${rgb},.13), transparent 60%)` }}
      />
      <div className="relative flex items-start justify-between">
        <span
          className="grid size-12 place-items-center rounded-2xl border transition-[box-shadow,transform] duration-500 group-hover:scale-110"
          style={{ borderColor: `rgba(${rgb},.3)`, background: `rgba(${rgb},.1)`, color: `rgb(${rgb})`, boxShadow: `0 0 0 0 rgba(${rgb},0)` }}
        >
          <f.I className="size-5" aria-hidden />
        </span>
        <span className="rounded-full border border-line px-2.5 py-1 text-[0.65rem] text-mute">{f.source}</span>
      </div>

      {f.wide && (
        <div aria-hidden className="relative mt-10 mb-2 hidden lg:block">
          <MiniGauge />
        </div>
      )}

      <h3 className="relative mt-auto pt-8 text-xl font-semibold">{f.t}</h3>
      <p className="relative mt-2 leading-relaxed text-mute">{f.b}</p>
    </article>
  );
}

function MiniGauge() {
  return (
    <svg viewBox="0 0 200 120" className="mx-auto w-4/5 overflow-visible">
      <path d="M 20 110 A 80 80 0 0 1 180 110" fill="none" stroke="#24282b" strokeWidth="10" strokeLinecap="round" />
      <path
        d="M 20 110 A 80 80 0 0 1 180 110" fill="none" stroke="url(#mg)" strokeWidth="10" strokeLinecap="round"
        pathLength={1} strokeDasharray="1" strokeDashoffset="0.67"
        className="transition-[stroke-dashoffset] duration-[1.4s] ease-[var(--ease-out-expo)] group-hover:[stroke-dashoffset:0.35]"
      />
      <defs>
        <linearGradient id="mg" x1="0" x2="1">
          <stop offset="0" stopColor="#26B8A9" />
          <stop offset="0.6" stopColor="#E9AF45" />
          <stop offset="1" stopColor="#E5675B" />
        </linearGradient>
      </defs>
      <text x="100" y="100" textAnchor="middle" className="fill-mute font-display text-[13px] tracking-[0.2em]">DUST INDEX</text>
    </svg>
  );
}
