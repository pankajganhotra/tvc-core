"use client";

import { useEffect, useState } from "react";

/** Side rail showing which slide of the deck is on screen. Desktop only. */
export function DeckRail({ slides }: { slides: { id: string; label: string }[] }) {
  const [active, setActive] = useState(slides[0]?.id);

  useEffect(() => {
    const observer = new IntersectionObserver(
      (entries) => {
        for (const e of entries) if (e.isIntersecting) setActive(e.target.id);
      },
      { rootMargin: "-45% 0px -45% 0px" },
    );
    for (const s of slides) {
      const el = document.getElementById(s.id);
      if (el) observer.observe(el);
    }
    return () => observer.disconnect();
  }, [slides]);

  return (
    <nav aria-label="Sections" className="fixed right-5 top-1/2 z-40 hidden -translate-y-1/2 xl:block">
      <ol className="flex flex-col items-end gap-3 rounded-2xl bg-card/80 px-3 py-4 shadow-sm ring-1 ring-line backdrop-blur">
        {slides.map((s) => {
          const on = s.id === active;
          return (
            <li key={s.id}>
              <a
                href={`#${s.id}`}
                aria-current={on ? "true" : undefined}
                className="group flex items-center gap-3 text-xs text-foreground"
              >
                <span className={on ? "inline" : "hidden group-hover:inline group-focus-visible:inline"}>
                  {s.label}
                </span>
                <span className={`h-0.5 rounded-full transition-all ${on ? "w-6 bg-accent" : "w-3 bg-muted/50"}`} />
              </a>
            </li>
          );
        })}
      </ol>
    </nav>
  );
}
