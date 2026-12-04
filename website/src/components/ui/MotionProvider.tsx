"use client";

import { MotionConfig } from "motion/react";
import type { ReactNode } from "react";

/**
 * Respects the visitor's "reduce motion" setting site-wide: movement and
 * transforms are skipped, while content still fades in so nothing stays hidden.
 */
export function MotionProvider({ children }: { children: ReactNode }) {
  return <MotionConfig reducedMotion="user">{children}</MotionConfig>;
}
