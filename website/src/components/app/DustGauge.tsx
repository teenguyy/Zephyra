"use client";

import { useEffect, useId, useRef, useState } from "react";
import { animate, motion, useInView, useReducedMotion } from "motion/react";

type Props = {
  value: number;
  max: number;
  label: string;
  caption?: string;
  size?: "sm" | "lg";
};

// 270° arc with the gap at the bottom, like the app.
const R = 80;
const C = 100;
const START = 135; // degrees, measured clockwise from 3 o'clock
const SWEEP = 270;

function polar(deg: number) {
  const rad = (deg * Math.PI) / 180;
  return { x: C + R * Math.cos(rad), y: C + R * Math.sin(rad) };
}
const a = polar(START);
const b = polar(START + SWEEP);
const ARC = `M ${a.x} ${a.y} A ${R} ${R} 0 1 1 ${b.x} ${b.y}`;

/** The app's dust-index gauge, animated on first view. */
export function DustGauge({ value, max, label, caption = "dust index", size = "lg" }: Props) {
  const id = useId().replace(/:/g, "");
  const ref = useRef<SVGSVGElement>(null);
  const inView = useInView(ref, { once: true, margin: "-10% 0px" });
  const reduce = useReducedMotion();
  const fraction = Math.min(Math.max(value / max, 0), 1);
  // Same markup on server and client (starts at 0); reduced motion just
  // jumps straight to the value instead of counting up.
  const [shown, setShown] = useState(0);
  const t = reduce
    ? { duration: 0, delay: 0 }
    : { duration: 1.8, delay: 0.25, ease: [0.16, 1, 0.3, 1] as const };

  useEffect(() => {
    if (!inView) return;
    const c = animate(0, value, {
      duration: reduce ? 0 : 1.8,
      delay: reduce ? 0 : 0.25,
      ease: [0.16, 1, 0.3, 1],
      onUpdate: (v) => setShown(Math.round(v)),
    });
    return () => c.stop();
  }, [inView, reduce, value]);

  const dot = polar(START + SWEEP * fraction);
  const big = size === "lg";

  return (
    <div className="relative mx-auto aspect-square w-full">
      <svg ref={ref} viewBox="0 0 200 200" className="size-full overflow-visible" role="img"
        aria-label={`Dust index ${value}, ${label}. Demo value.`}>
        <defs>
          <linearGradient id={`g-${id}`} x1="0" y1="1" x2="0.4" y2="0">
            <stop offset="0" stopColor="#8a5a14" />
            <stop offset="0.55" stopColor="#d79a35" />
            <stop offset="1" stopColor="#f3c46a" />
          </linearGradient>
          <filter id={`glow-${id}`} x="-50%" y="-50%" width="200%" height="200%">
            <feGaussianBlur stdDeviation="3" />
          </filter>
        </defs>

        {/* track */}
        <path d={ARC} fill="none" stroke="#24282b" strokeWidth="9" strokeLinecap="round" />
        {/* top marker (as in the app) */}
        <line x1={C} y1={C - R - 9} x2={C} y2={C - R + 7} stroke="#e5675b" strokeWidth="2.2" strokeLinecap="round" />

        {/* glow + progress */}
        <motion.path
          d={ARC} fill="none" stroke={`url(#g-${id})`} strokeWidth="9" strokeLinecap="round"
          filter={`url(#glow-${id})`} opacity={0.55}
          initial={{ pathLength: 0 }}
          animate={{ pathLength: inView ? fraction : 0 }}
          transition={t}
        />
        <motion.path
          d={ARC} fill="none" stroke={`url(#g-${id})`} strokeWidth="9" strokeLinecap="round"
          initial={{ pathLength: 0 }}
          animate={{ pathLength: inView ? fraction : 0 }}
          transition={t}
        />
        <motion.circle
          cx={dot.x} cy={dot.y} r="5.5" fill="#fff3d8"
          initial={{ opacity: 0, scale: 0.4 }}
          animate={{ opacity: inView ? 1 : 0, scale: inView ? 1 : 0.4 }}
          transition={reduce ? { duration: 0 } : { delay: 1.7, duration: 0.5 }}
          style={{ filter: "drop-shadow(0 0 6px rgba(243,196,106,.9))" }}
        />
      </svg>

      <div className="absolute inset-0 flex flex-col items-center justify-center">
        <span
          className={`font-display leading-none font-light tabular-nums text-ink ${big ? "text-[clamp(3.4rem,9vw,5.2rem)]" : "text-5xl"}`}
          aria-hidden
        >
          {shown}
        </span>
        <span className={`mt-1 text-mute ${big ? "text-sm" : "text-xs"}`}>{caption}</span>
        <span
          className={`mt-3 rounded-full bg-amber/15 font-semibold text-amber ${big ? "px-4 py-1.5 text-sm" : "px-3 py-1 text-xs"}`}
        >
          {label}
        </span>
      </div>
    </div>
  );
}
