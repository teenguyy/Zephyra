import type { ReactNode } from "react";
import { Reveal } from "./Reveal";

type Props = {
  index: string;
  eyebrow: string;
  title: ReactNode;
  intro?: ReactNode;
  align?: "left" | "center";
  id?: string;
};

export function SectionHeading({ index, eyebrow, title, intro, align = "left", id }: Props) {
  const center = align === "center";
  return (
    <div className={`mb-12 sm:mb-16 ${center ? "mx-auto max-w-3xl text-center" : "max-w-3xl"}`}>
      <Reveal>
        <p className={`eyebrow flex items-center gap-3 ${center ? "justify-center" : ""}`}>
          <span className="font-mono text-amber">{index}</span>
          <span className="h-px w-8 bg-line-strong" aria-hidden />
          {eyebrow}
        </p>
      </Reveal>
      <Reveal delay={0.08}>
        <h2
          id={id}
          className="mt-5 text-[clamp(2.2rem,5.6vw,4.4rem)] leading-[0.98] font-semibold text-balance uppercase"
        >
          {title}
        </h2>
      </Reveal>
      {intro && (
        <Reveal delay={0.16}>
          <p className="mt-6 text-lg leading-relaxed text-pretty text-mute">{intro}</p>
        </Reveal>
      )}
    </div>
  );
}
