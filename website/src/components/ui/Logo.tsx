import { site } from "@/config/site";

export function Logo() {
  return (
    <span className="flex items-center gap-2.5">
      <svg viewBox="0 0 32 32" className="size-7" aria-hidden>
        <defs>
          <linearGradient id="zl" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0" stopColor="#E9AF45" />
            <stop offset="1" stopColor="#26B8A9" />
          </linearGradient>
        </defs>
        <circle cx="16" cy="16" r="14" fill="none" stroke="url(#zl)" strokeWidth="2.4" strokeDasharray="66 22" strokeLinecap="round" transform="rotate(120 16 16)" />
        <path d="M10 11.5h12l-12 9h12" fill="none" stroke="#F5F5F2" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" />
      </svg>
      <span className="font-display text-[0.95rem] font-bold tracking-[0.3em]">{site.name}</span>
    </span>
  );
}
