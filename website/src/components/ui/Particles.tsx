/**
 * Slow-rising airborne particles (pure CSS, no JS per frame).
 * Positions come from a seeded generator so server and client markup match.
 */
function seeded(seed: number) {
  let s = seed;
  return () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
}

export function Particles({ count = 28, seed = 7 }: { count?: number; seed?: number }) {
  const rand = seeded(seed);
  const dots = Array.from({ length: count }, (_, i) => {
    const size = 1.5 + rand() * 3.5;
    return {
      i,
      left: `${(rand() * 100).toFixed(2)}%`,
      top: `${(60 + rand() * 50).toFixed(2)}%`,
      size,
      dur: 16 + rand() * 22,
      delay: -rand() * 30,
      dx: `${((rand() - 0.5) * 120).toFixed(0)}px`,
      o: (0.25 + rand() * 0.5).toFixed(2),
      teal: rand() > 0.62,
    };
  });

  return (
    <div aria-hidden className="pointer-events-none absolute inset-0 overflow-hidden">
      {dots.map((d) => (
        <span
          key={d.i}
          className="absolute rounded-full"
          style={
            {
              left: d.left,
              top: d.top,
              width: d.size,
              height: d.size,
              background: d.teal ? "var(--color-teal)" : "var(--color-amber)",
              boxShadow: `0 0 ${d.size * 4}px ${d.teal ? "rgba(38,184,169,.6)" : "rgba(233,175,69,.6)"}`,
              animation: `rise ${d.dur}s linear ${d.delay}s infinite`,
              "--dx": d.dx,
              "--o": d.o,
            } as React.CSSProperties
          }
        />
      ))}
    </div>
  );
}
