import type { ReactNode } from "react";

/** Minimal modern Android-style phone frame. */
export function PhoneFrame({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <div
      className={`relative aspect-[9/19] w-full rounded-[2.6rem] border border-white/10 bg-gradient-to-b from-[#26292c] to-[#121415] p-[9px] shadow-[0_50px_120px_-30px_rgba(0,0,0,.9),inset_0_1px_0_rgba(255,255,255,.12)] ${className}`}
    >
      {/* side buttons */}
      <span aria-hidden className="absolute top-28 -right-[3px] h-14 w-[3px] rounded-r bg-[#2b2f32]" />
      <span aria-hidden className="absolute top-48 -right-[3px] h-9 w-[3px] rounded-r bg-[#2b2f32]" />
      <div className="relative h-full overflow-hidden rounded-[2.1rem] bg-black">
        {/* punch-hole camera */}
        <span aria-hidden className="absolute top-2.5 left-1/2 z-10 size-2.5 -translate-x-1/2 rounded-full bg-[#050606] ring-1 ring-white/10" />
        {children}
      </div>
    </div>
  );
}
