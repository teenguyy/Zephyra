"use client";

import { useRef, type ComponentProps, type ReactNode } from "react";
import { motion, useMotionValue, useReducedMotion, useSpring } from "motion/react";

type Variant = "primary" | "ghost" | "teal";

const styles: Record<Variant, string> = {
  primary:
    "bg-amber text-[#1a1206] shadow-[0_10px_40px_-10px_rgba(233,175,69,0.65)] hover:shadow-[0_14px_50px_-8px_rgba(233,175,69,0.85)]",
  teal:
    "bg-teal/15 text-teal border border-teal/30 hover:bg-teal/25",
  ghost:
    "border border-line-strong bg-white/[0.03] text-ink hover:bg-white/[0.07]",
};

type Props = {
  href?: string;
  variant?: Variant;
  icon?: ReactNode;
  children: ReactNode;
  className?: string;
  download?: boolean | string;
  disabled?: boolean;
} & Omit<ComponentProps<"a">, "ref">;

/** CTA that leans toward the cursor. Renders a link, or a disabled span. */
export function MagneticButton({
  href,
  variant = "primary",
  icon,
  children,
  className = "",
  disabled,
  ...rest
}: Props) {
  const ref = useRef<HTMLAnchorElement>(null);
  const reduce = useReducedMotion();
  const x = useSpring(useMotionValue(0), { stiffness: 220, damping: 16, mass: 0.4 });
  const y = useSpring(useMotionValue(0), { stiffness: 220, damping: 16, mass: 0.4 });

  const base =
    "group relative inline-flex min-h-12 items-center justify-center gap-2.5 rounded-full px-6 py-3 font-display text-[0.95rem] font-semibold tracking-tight transition-[background,box-shadow,color] duration-300 select-none";

  if (disabled) {
    return (
      <span
        aria-disabled="true"
        className={`${base} cursor-not-allowed border border-line bg-white/[0.03] text-mute ${className}`}
      >
        {icon}
        {children}
      </span>
    );
  }

  return (
    <motion.a
      ref={ref}
      href={href}
      style={reduce ? undefined : { x, y }}
      onPointerMove={(e) => {
        if (reduce || e.pointerType !== "mouse" || !ref.current) return;
        const r = ref.current.getBoundingClientRect();
        x.set((e.clientX - (r.left + r.width / 2)) * 0.25);
        y.set((e.clientY - (r.top + r.height / 2)) * 0.35);
      }}
      onPointerLeave={() => {
        x.set(0);
        y.set(0);
      }}
      whileTap={{ scale: 0.97 }}
      className={`${base} ${styles[variant]} ${className}`}
      {...(rest as object)}
    >
      {icon}
      <span>{children}</span>
    </motion.a>
  );
}
