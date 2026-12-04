"use client";

import Image from "next/image";
import { useRef } from "react";
import { motion, useReducedMotion, useScroll, useTransform } from "motion/react";
import { Gauge, LayoutGrid, RefreshCw, Thermometer } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { PhoneFrame } from "@/components/app/PhoneFrame";
import { AirScreen } from "@/components/app/AirScreen";
import { verified } from "@/config/site";

const LEFT = [
  { I: Gauge, t: "Dust-index gauge", b: "One number, one level, with the sensor voltage and update time underneath." },
  { I: RefreshCw, t: "Last reading & Read now", b: `See how fresh the data is, and pull a new reading from the ${verified.deviceName} on demand.` },
];
const RIGHT = [
  { I: Thermometer, t: `Environment · ${verified.envSensor}`, b: "Temperature, humidity, feels-like and dew point in four clear tiles." },
  { I: LayoutGrid, t: "Four simple tabs", b: `${verified.appTabs.join(", ")}. Everything is one tap away.` },
];

export function AppPreview() {
  const ref = useRef<HTMLElement>(null);
  const reduce = useReducedMotion();
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start end", "end start"] });
  const rotate = useTransform(scrollYProgress, [0, 0.45, 1], reduce ? [0, 0, 0] : [-8, 0, 4]);
  const y = useTransform(scrollYProgress, [0, 1], reduce ? [0, 0] : [80, -60]);
  const glow = useTransform(scrollYProgress, [0.2, 0.5, 0.8], [0.4, 1, 0.5]);

  return (
    <section id="preview" ref={ref} aria-labelledby="preview-title" className="section overflow-hidden">
      <div className="container-z">
        <SectionHeading
          id="preview-title"
          index="05"
          eyebrow="App preview"
          align="center"
          title={<>Meet the <span className="text-gradient">Air</span> screen.</>}
          intro="The ZEPHYRA app's home screen, rebuilt from the real app. Values are the app's own demo data."
        />

        <div className="grid items-center gap-10 lg:grid-cols-[1fr_auto_1fr] lg:gap-14">
          <Callouts items={LEFT} side="left" />

          <motion.div style={{ y }} className="relative mx-auto w-[min(78vw,20rem)]">
            <motion.div aria-hidden style={{ opacity: glow }} className="absolute inset-[-30%] -z-10">
              <div className="absolute top-[10%] left-[5%] size-[70%] rounded-full bg-amber/25 blur-[80px]" />
              <div className="absolute right-[0%] bottom-[5%] size-[60%] rounded-full bg-teal/20 blur-[80px]" />
            </motion.div>
            <motion.div style={{ rotate }} className="animate-float [animation-duration:8s]">
              <PhoneFrame>
                <AirScreen />
              </PhoneFrame>
            </motion.div>
          </motion.div>

          <Callouts items={RIGHT} side="right" />
        </div>

        <Reveal className="mx-auto mt-20 flex max-w-xl items-center gap-5 rounded-3xl border border-line bg-white/[0.02] p-4">
          <div className="relative h-28 w-14 shrink-0 overflow-hidden rounded-xl border border-line">
            <Image src="/app/air-screen.jpg" alt="Original screenshot of the ZEPHYRA app's Air screen" fill sizes="56px" className="object-cover object-top" />
          </div>
          <p className="text-sm text-mute">
            <span className="font-semibold text-ink">Reference screenshot.</span> The preview above is recreated in code from this
            real screenshot of the app, so it stays sharp on every screen.{" "}
            <a href="/app/air-screen.jpg" target="_blank" rel="noopener" className="text-teal underline-offset-4 hover:underline">
              View original
            </a>
          </p>
        </Reveal>
      </div>
    </section>
  );
}

function Callouts({ items, side }: { items: typeof LEFT; side: "left" | "right" }) {
  return (
    <ul className={`grid gap-4 sm:grid-cols-2 lg:grid-cols-1 lg:gap-10 ${side === "left" ? "lg:text-right" : ""}`}>
      {items.map(({ I, t, b }, i) => (
        <Reveal as="li" key={t} delay={i * 0.12} y={20} className="glass rounded-[var(--radius-card)] p-6 lg:border-0 lg:bg-none lg:p-0 lg:shadow-none lg:backdrop-blur-none lg:[background:none]">
          <span className={`inline-grid size-10 place-items-center rounded-xl border border-teal/30 bg-teal/10 text-teal ${side === "left" ? "lg:ml-auto lg:flex" : ""}`}>
            <I className="size-5" aria-hidden />
          </span>
          <h3 className="mt-4 text-lg font-semibold">{t}</h3>
          <p className="mt-1.5 text-sm leading-relaxed text-mute lg:text-base">{b}</p>
        </Reveal>
      ))}
    </ul>
  );
}
