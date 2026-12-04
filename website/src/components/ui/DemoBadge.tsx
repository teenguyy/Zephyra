export function DemoBadge({ className = "" }: { className?: string }) {
  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border border-amber/35 bg-amber/10 px-2.5 py-1 text-[0.68rem] font-semibold tracking-wide text-amber ${className}`}
      title="Sample values shown in the app's demo mode. Not a live reading."
    >
      <span className="size-1.5 rounded-full bg-amber" aria-hidden />
      Demo data
    </span>
  );
}
