"use client";

import { useRef } from "react";
import { motion, useScroll, useSpring } from "motion/react";
import { Bluetooth, Cloud, Cpu, LayoutDashboard, ScanLine, Smartphone, Timer, Wind } from "lucide-react";
import type { LucideIcon } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { dataFlow, verified } from "@/config/site";

type Step = { I: LucideIcon; t: string; b: string; chips: string[] };

const STEPS: Step[] = [
  { I: Wind, t: "The wearable", chips: [verified.deviceName, "Purifier"],
    b: `You wear the ${verified.deviceName}. It purifies the air close to you and carries the sensors.` },
  { I: ScanLine, t: "Environmental sensors", chips: [verified.dustSensor, verified.envSensor],
    b: `An optical dust sensor reports particle levels as a voltage (shown in millivolts in the app). A ${verified.envSensor} measures temperature and humidity.` },
  { I: Timer, t: "Data collection", chips: [`Every ${verified.readIntervalSeconds} s`, "Read now"],
    b: `The ${verified.deviceName} takes a reading every ${verified.readIntervalSeconds} seconds. You can also request one at any time from the app.` },
  { I: Bluetooth, t: "Wireless communication", chips: [verified.wirelessLink],
    b: `Readings travel wirelessly from the ${verified.deviceName} to your phone. Pairing is handled in the app's Devices tab.` },
  ...(dataFlow.cloudSyncConfirmed
    ? [{ I: Cloud, t: dataFlow.cloudSyncLabel, chips: ["Backend"], b: "Readings are synced to the cloud backend for storage and history." }]
    : []),
  { I: Smartphone, t: "Mobile app", chips: ["Android"],
    b: "The app turns each reading into a dust index with a clear level, plus temperature, humidity, feels-like and dew point." },
  { I: LayoutDashboard, t: "Your dashboard", chips: [...verified.appTabs.slice(0, 2)],
    b: "Everything lands on the Air dashboard, and past readings are available in History." },
];

export function HowItWorks() {
  const ref = useRef<HTMLOListElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start 0.7", "end 0.6"] });
  const fill = useSpring(scrollYProgress, { stiffness: 90, damping: 24 });

  return (
    <section id="how" aria-labelledby="how-title" className="section">
      <div className="container-z">
        <SectionHeading
          id="how-title"
          index="04"
          eyebrow="How it works"
          title={<>From the air <span className="text-gradient">to your screen.</span></>}
          intro="What happens between a breath of air and a number on your phone."
        />

        <Reveal className="mb-16">
          <FlowDiagram />
        </Reveal>

        <ol ref={ref} className="relative ml-1 space-y-6 sm:ml-4">
          {/* rail */}
          <div aria-hidden className="absolute top-2 bottom-2 left-[1.45rem] w-px bg-line-strong sm:left-[1.7rem]">
            <motion.div style={{ scaleY: fill }} className="h-full w-full origin-top bg-gradient-to-b from-amber via-amber to-teal shadow-[0_0_12px_rgba(233,175,69,.6)]" />
          </div>

          {STEPS.map((s, i) => (
            <Reveal as="li" key={s.t} delay={0.05} className="relative grid grid-cols-[3rem_1fr] gap-4 sm:grid-cols-[3.5rem_1fr] sm:gap-8">
              <span className="relative z-10 grid size-12 place-items-center rounded-2xl border border-line-strong bg-card text-amber shadow-[0_0_0_6px_var(--color-bg)] sm:size-14">
                <s.I className="size-5" aria-hidden />
              </span>
              <div className="glass rounded-[var(--radius-card)] p-6 sm:p-7">
                <div className="flex flex-wrap items-center gap-3">
                  <span className="font-mono text-xs text-amber">{String(i + 1).padStart(2, "0")}</span>
                  <h3 className="text-xl font-semibold sm:text-2xl">{s.t}</h3>
                </div>
                <p className="mt-2 max-w-2xl leading-relaxed text-mute">{s.b}</p>
                <div className="mt-4 flex flex-wrap gap-2">
                  {s.chips.map((c) => (
                    <span key={c} className="rounded-full border border-line bg-white/[0.03] px-3 py-1 font-mono text-[0.7rem] text-ink/80">{c}</span>
                  ))}
                </div>
              </div>
            </Reveal>
          ))}
        </ol>

        {!verified.wirelessLinkConfirmed && (
          <p className="mt-8 ml-1 max-w-2xl text-sm text-mute/80 sm:ml-4">
            Wireless link shown as {verified.wirelessLink}, based on the app&apos;s Devices tab. Protocol details to be confirmed.
          </p>
        )}
      </div>
    </section>
  );
}

/** Device → wireless → phone, with animated data packets. */
function FlowDiagram() {
  return (
    <div className="glass relative overflow-hidden rounded-[2rem] p-6 sm:p-10">
      <div aria-hidden className="absolute -top-20 left-1/4 size-64 rounded-full bg-amber/10 blur-3xl" />
      <div aria-hidden className="absolute -bottom-20 right-1/4 size-64 rounded-full bg-teal/10 blur-3xl" />
      <div className="relative grid grid-cols-[auto_1fr_auto] items-center gap-3 sm:gap-6">
        <Node I={Cpu} title={verified.deviceName} sub={`${verified.dustSensor} · ${verified.envSensor}`} tone="amber" />
        <div className="relative h-16">
          <svg viewBox="0 0 400 60" preserveAspectRatio="none" className="absolute inset-0 size-full" aria-hidden>
            <defs>
              <linearGradient id="fl" x1="0" x2="1">
                <stop offset="0" stopColor="#E9AF45" />
                <stop offset="1" stopColor="#26B8A9" />
              </linearGradient>
            </defs>
            <path d="M0 30 C 120 -5, 280 65, 400 30" fill="none" stroke="url(#fl)" strokeOpacity=".25" strokeWidth="2" />
            <path d="M0 30 C 120 -5, 280 65, 400 30" fill="none" stroke="url(#fl)" strokeWidth="2.5" strokeDasharray="4 16" strokeLinecap="round" className="animate-flow" />
          </svg>
          <span className="absolute top-1/2 left-1/2 flex -translate-x-1/2 -translate-y-1/2 items-center gap-1.5 rounded-full border border-line bg-bg/90 px-3 py-1.5 text-[0.7rem] whitespace-nowrap text-mute backdrop-blur">
            <Bluetooth className="size-3.5 text-teal" aria-hidden />
            <span className="hidden sm:inline">{verified.wirelessLink} · </span>every {verified.readIntervalSeconds} s
          </span>
        </div>
        <Node I={Smartphone} title="App" sub={verified.appTabs.join(" · ")} tone="teal" />
      </div>
    </div>
  );
}

function Node({ I, title, sub, tone }: { I: LucideIcon; title: string; sub: string; tone: "amber" | "teal" }) {
  const c = tone === "amber" ? "text-amber border-amber/30 bg-amber/10" : "text-teal border-teal/30 bg-teal/10";
  return (
    <div className="flex flex-col items-center text-center">
      <span className={`grid size-14 place-items-center rounded-2xl border sm:size-20 ${c}`}>
        <I className="size-6 sm:size-8" aria-hidden />
      </span>
      <p className="mt-3 font-display font-semibold">{title}</p>
      <p className="hidden max-w-[11rem] text-[0.7rem] text-mute sm:block">{sub}</p>
    </div>
  );
}
