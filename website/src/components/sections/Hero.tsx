"use client";

import { useRef } from "react";
import { motion, useMotionValue, useReducedMotion, useScroll, useSpring, useTransform } from "motion/react";
import { ArrowDown, Clock, Download, Droplet, Thermometer } from "lucide-react";
import { MagneticButton } from "@/components/ui/MagneticButton";
import { Particles } from "@/components/ui/Particles";
import { DemoBadge } from "@/components/ui/DemoBadge";
import { DustGauge } from "@/components/app/DustGauge";
import { demoReading as d, site, verified } from "@/config/site";

const EASE = [0.16, 1, 0.3, 1] as const;
const LINES = ["Breathe", "Beyond", "Limits."];

export function Hero() {
  const reduce = useReducedMotion();
  const ref = useRef<HTMLElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start start", "end start"] });
  const yText = useTransform(scrollYProgress, [0, 1], [0, reduce ? 0 : -80]);
  const yDash = useTransform(scrollYProgress, [0, 1], [0, reduce ? 0 : 60]);
  const fade = useTransform(scrollYProgress, [0, 0.8], [1, 0]);

  // Pointer tilt on the dashboard (desktop mouse only).
  const rx = useSpring(useMotionValue(0), { stiffness: 120, damping: 20 });
  const ry = useSpring(useMotionValue(0), { stiffness: 120, damping: 20 });

  return (
    <section
      id="top"
      ref={ref}
      aria-labelledby="hero-title"
      className="relative isolate flex min-h-[100svh] items-center overflow-hidden pt-28 pb-16 sm:pt-32"
      onPointerMove={(e) => {
        if (reduce || e.pointerType !== "mouse") return;
        const { innerWidth: w, innerHeight: h } = window;
        ry.set(((e.clientX / w) - 0.5) * 10);
        rx.set(-((e.clientY / h) - 0.5) * 8);
      }}
    >
      {/* ambient light */}
      <div aria-hidden className="absolute inset-0 -z-10">
        <div className="animate-drift absolute top-[-10%] right-[-10%] h-[60vmax] w-[60vmax] rounded-full bg-[radial-gradient(circle,rgba(233,175,69,.22),transparent_60%)]" />
        <div className="animate-drift absolute bottom-[-25%] left-[-15%] h-[55vmax] w-[55vmax] rounded-full bg-[radial-gradient(circle,rgba(38,184,169,.16),transparent_60%)] [animation-delay:-9s]" />
        <div className="absolute inset-0 bg-[linear-gradient(rgba(255,255,255,.025)_1px,transparent_1px),linear-gradient(90deg,rgba(255,255,255,.025)_1px,transparent_1px)] bg-[size:64px_64px] [mask-image:radial-gradient(ellipse_at_center,black_30%,transparent_75%)]" />
        <Particles count={34} />
      </div>

      <div className="container-z grid items-center gap-14 lg:grid-cols-[1.15fr_0.85fr] lg:gap-10">
        <motion.div style={{ y: yText, opacity: fade }}>
          <motion.p
            initial={{ opacity: 0, y: 12 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.8, delay: 0.3, ease: EASE }}
            className="eyebrow flex items-center gap-3"
          >
            <span className="animate-pulse-dot size-2 rounded-full bg-teal shadow-[0_0_12px_#26b8a9]" aria-hidden />
            Wearable air purifier · Wireless monitoring
          </motion.p>

          <h1 id="hero-title" className="mt-6 font-display text-[clamp(3.3rem,11vw,8.6rem)] leading-[0.86] font-bold tracking-[-0.045em] uppercase">
            {LINES.map((line, i) => (
              <span key={line} className="block overflow-hidden pb-[0.06em]">
                <motion.span
                  className={`block ${i === 2 ? "text-gradient" : ""}`}
                  initial={{ y: "110%", rotate: 4 }}
                  animate={{ y: "0%", rotate: 0 }}
                  transition={{ duration: 1.1, delay: 0.35 + i * 0.12, ease: EASE }}
                >
                  {line}
                </motion.span>
              </span>
            ))}
          </h1>

          <motion.p
            initial={{ opacity: 0, y: 16 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.9, delay: 0.85, ease: EASE }}
            className="mt-8 max-w-xl text-lg leading-relaxed text-pretty text-mute sm:text-xl"
          >
            Discover a smarter way to understand the air around you. Meet{" "}
            <span className="text-ink">{site.name}</span> — a wearable personal air purifier
            with wireless air-quality monitoring.
          </motion.p>

          <motion.div
            initial={{ opacity: 0, y: 16 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.9, delay: 1, ease: EASE }}
            className="mt-10 flex flex-wrap items-center gap-3"
          >
            <MagneticButton href="#download" icon={<Download className="size-[18px]" aria-hidden />}>
              Download APK
            </MagneticButton>
            <MagneticButton href="#features" variant="ghost" icon={<ArrowDown className="size-[18px]" aria-hidden />}>
              Explore Features
            </MagneticButton>
          </motion.div>
        </motion.div>

        {/* dashboard */}
        <motion.div style={{ y: yDash }} className="relative mx-auto w-full max-w-[26rem] [perspective:1200px]">
          <motion.div
            initial={{ opacity: 0, y: 40, scale: 0.96 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            transition={{ duration: 1.2, delay: 0.55, ease: EASE }}
            style={{ rotateX: rx, rotateY: ry }}
            className="relative"
          >
            <div aria-hidden className="absolute inset-[-12%] -z-10 rounded-full bg-[radial-gradient(circle,rgba(233,175,69,.28),transparent_65%)] blur-2xl" />
            <div className="glass relative overflow-hidden rounded-[2rem] p-6 sm:p-8">
              <div aria-hidden className="absolute inset-x-0 top-16 mx-auto size-72 rounded-full bg-amber/20 blur-[70px]" />
              <div className="relative flex items-center justify-between">
                <div>
                  <p className="text-xs text-mute">Air · {verified.deviceName}</p>
                  <p className="font-display text-lg font-bold tracking-[0.25em]">{site.name}</p>
                </div>
                <DemoBadge />
              </div>
              <div className="relative mx-auto mt-4 w-[86%]">
                <DustGauge value={d.dustIndex} max={d.gaugeMax} label={d.dustLabel} />
              </div>
              <p className="relative mt-2 text-center text-xs text-mute">
                {verified.dustSensor} · {d.sensorMillivolts} mV · updated {d.updatedAt}
              </p>
            </div>

            {/* floating indicators */}
            <FloatChip className="-left-1 top-[18%] sm:-left-14" delay={1.2} float="0s">
              <Thermometer className="size-4 text-amber" aria-hidden />
              <span><b className="font-display text-ink">{d.temperatureC.toFixed(1)}</b> °C</span>
            </FloatChip>
            <FloatChip className="-right-3 top-[44%] sm:-right-12" delay={1.35} float="-2s">
              <Droplet className="size-4 text-[#5b95ee]" aria-hidden />
              <span><b className="font-display text-ink">{d.humidityPct}</b> %</span>
            </FloatChip>
            <FloatChip className="-bottom-5 left-6 sm:-left-8" delay={1.5} float="-4s">
              <Clock className="size-4 text-teal" aria-hidden />
              <span>Reads every <b className="text-ink">{verified.readIntervalSeconds} s</b></span>
            </FloatChip>
          </motion.div>
        </motion.div>
      </div>

      <motion.a
        href="#about"
        aria-label="Scroll to About"
        style={{ opacity: fade }}
        className="absolute bottom-6 left-1/2 hidden -translate-x-1/2 flex-col items-center gap-2 text-[0.65rem] tracking-[0.3em] text-mute uppercase md:flex"
      >
        Scroll
        <span className="relative h-10 w-px overflow-hidden bg-line-strong">
          <motion.span
            className="absolute inset-x-0 top-0 h-1/2 bg-amber"
            animate={reduce ? undefined : { y: ["-100%", "200%"] }}
            transition={{ duration: 1.8, repeat: Infinity, ease: "easeInOut" }}
          />
        </span>
      </motion.a>
    </section>
  );
}

function FloatChip({ children, className, delay, float }: { children: React.ReactNode; className: string; delay: number; float: string }) {
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.8 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ duration: 0.7, delay, ease: EASE }}
      className={`absolute z-10 ${className}`}
    >
      <div
        className="glass animate-float flex items-center gap-2 rounded-2xl px-3.5 py-2.5 text-xs text-mute"
        style={{ animationDelay: float }}
      >
        {children}
      </div>
    </motion.div>
  );
}
