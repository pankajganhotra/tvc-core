"use client";

import { useEffect, useState } from "react";

/**
 * The studio's own app icons, set into the name as if they were a letter: a square frame one
 * x-height tall that stands in for the "o" in "Coder" and cycles through the apps we ship.
 * Sized in em so it scales with the headline; static under reduced motion.
 */
export function IconGlyph({ icons }: { icons: { slug: string; name: string }[] }) {
  const [i, setI] = useState(0);

  useEffect(() => {
    if (icons.length < 2 || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const t = window.setInterval(() => setI((n) => (n + 1) % icons.length), 1600);
    return () => window.clearInterval(t);
  }, [icons.length]);

  return (
    <span
      aria-hidden
      className="relative mx-[0.02em] inline-block size-[0.62em] translate-y-[0.02em] overflow-hidden rounded-[0.14em] bg-surface-2 align-baseline"
    >
      {icons.map((icon, n) => (
        // eslint-disable-next-line @next/next/no-img-element
        <img
          key={icon.slug}
          src={`/app-icons/${icon.slug}.png`}
          alt=""
          width={160}
          height={160}
          className={`absolute inset-0 size-full object-cover transition-[opacity,transform] duration-500 ease-out motion-reduce:transition-none ${
            n === i ? "scale-100 opacity-100" : "scale-110 opacity-0"
          }`}
        />
      ))}
    </span>
  );
}
