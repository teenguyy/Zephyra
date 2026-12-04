"use client";

import { useId, useState } from "react";
import { AnimatePresence, motion } from "motion/react";
import { Plus } from "lucide-react";
import { SectionHeading } from "@/components/ui/SectionHeading";
import { Reveal } from "@/components/ui/Reveal";
import { faq } from "@/config/faq";

export function Faq() {
  const [open, setOpen] = useState<number | null>(0);
  const base = useId();

  return (
    <section id="faq" aria-labelledby="faq-title" className="section">
      <div className="container-z grid gap-12 lg:grid-cols-[0.8fr_1.2fr]">
        <div className="lg:sticky lg:top-28 lg:h-fit">
          <SectionHeading id="faq-title" index="08" eyebrow="FAQ" title={<>Questions, <span className="text-gradient">answered.</span></>} />
          <Reveal>
            <p className="-mt-6 text-mute">
              Can&apos;t find what you need?{" "}
              <a href="#feedback" className="text-teal underline-offset-4 hover:underline">Ask us in the feedback form</a>.
            </p>
          </Reveal>
        </div>

        <ul className="divide-y divide-line border-y border-line">
          {faq.map((item, i) => {
            const isOpen = open === i;
            const bid = `${base}-b-${i}`;
            const pid = `${base}-p-${i}`;
            return (
              <Reveal as="li" key={item.q} delay={Math.min(i, 6) * 0.03} y={14}>
                <h3>
                  <button
                    id={bid}
                    type="button"
                    aria-expanded={isOpen}
                    aria-controls={pid}
                    onClick={() => setOpen(isOpen ? null : i)}
                    className="group flex w-full items-center justify-between gap-6 py-6 text-left"
                  >
                    <span className={`font-display text-lg transition-colors sm:text-xl ${isOpen ? "text-ink" : "text-ink/85 group-hover:text-ink"}`}>
                      {item.q}
                    </span>
                    <span
                      className={`grid size-9 shrink-0 place-items-center rounded-full border transition-all duration-500 ${
                        isOpen ? "rotate-45 border-amber/40 bg-amber/15 text-amber" : "border-line text-mute group-hover:border-line-strong group-hover:text-ink"
                      }`}
                      aria-hidden
                    >
                      <Plus className="size-4" />
                    </span>
                  </button>
                </h3>
                <AnimatePresence initial={false}>
                  {isOpen && (
                    <motion.div
                      id={pid}
                      role="region"
                      aria-labelledby={bid}
                      initial={{ height: 0, opacity: 0 }}
                      animate={{ height: "auto", opacity: 1 }}
                      exit={{ height: 0, opacity: 0 }}
                      transition={{ duration: 0.45, ease: [0.16, 1, 0.3, 1] }}
                      className="overflow-hidden"
                    >
                      <p className="max-w-2xl pr-12 pb-7 leading-relaxed text-mute">{item.a}</p>
                    </motion.div>
                  )}
                </AnimatePresence>
              </Reveal>
            );
          })}
        </ul>
      </div>
    </section>
  );
}
