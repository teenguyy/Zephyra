"use client";

import { useRef } from "react";
import { motion, useScroll, useTransform, type MotionValue } from "motion/react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { site, verified } from "@/config/site";

const STATEMENT =
  "City air-quality reports describe a whole region. The air you actually breathe changes from street to street and room to room. ZEPHYRA brings purification and measurement to the one place that matters most: right where you are.";

const PILLARS = [
  {
    k: "What it is",
    t: "A wearable that cleans and measures",
    b: `ZEPHYRA pairs a personal air-purifying wearable with on-board sensors. The ${verified.deviceName} measures dust and its surroundings, and the companion app turns those readings into something you can understand at a glance.`,
  },
  {
    k: "Why we built it",
    t: "Air quality is personal",
    b: "Most people never see what is in the air around them. We wanted a device that makes the invisible visible, so everyday decisions about where to go and how long to stay can be informed ones.",
  },
  {
    k: "Device + app",
    t: "Two halves of one system",
    b: `The wearable does the work: purifying and sensing. The app does the explaining: a dust index, temperature, humidity, history and device controls, connected wirelessly to the ${verified.deviceName}.`,
  },
];

export function About() {
  return (
    <section id="about" aria-labelledby="about-title" className="section">
      <div className="container-z">
        <SectionHeading id="about-title" index="01" eyebrow={`About ${site.name}`} title={<>The air around you <span className="text-gradient">matters.</span></>} />
        <ScrollStatement text={STATEMENT} />

        <div className="mt-20 grid gap-4 md:grid-cols-3">
          {PILLARS.map((p, i) => (
            <Reveal key={p.k} delay={i * 0.1} as="article" className="glass group relative overflow-hidden rounded-[var(--radius-card)] p-7 sm:p-8">
              <div aria-hidden className="absolute -top-24 -right-24 size-48 rounded-full bg-amber/0 blur-3xl transition-colors duration-700 group-hover:bg-amber/15" />
              <p className="font-mono text-xs text-amber">0{i + 1} — {p.k}</p>
              <h3 className="mt-8 text-2xl font-semibold">{p.t}</h3>
              <p className="mt-3 leading-relaxed text-mute">{p.b}</p>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  );
}

function ScrollStatement({ text }: { text: string }) {
  const ref = useRef<HTMLParagraphElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start 0.85", "end 0.45"] });
  const words = text.split(" ");
  return (
    <p ref={ref} className="max-w-5xl font-display text-[clamp(1.6rem,3.6vw,3rem)] leading-[1.15] font-medium tracking-tight">
      {words.map((w, i) => (
        <Word key={i} progress={scrollYProgress} range={[i / words.length, (i + 1) / words.length]}>
          {w}
        </Word>
      ))}
    </p>
  );
}

function Word({ children, progress, range }: { children: string; progress: MotionValue<number>; range: [number, number] }) {
  const opacity = useTransform(progress, range, [0.16, 1]);
  const highlight = children.startsWith("ZEPHYRA") || children.startsWith("you");
  return (
    <motion.span style={{ opacity }} className={`mr-[0.25em] inline-block ${highlight ? "text-amber" : ""}`}>
      {children}
    </motion.span>
  );
}
