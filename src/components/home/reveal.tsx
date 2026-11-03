"use client";

import { useEffect } from "react";

/**
 * Section entrances: every `.rise` element rises in once as it comes into view, staggered by its
 * `data-step` (0, 1, 2…) at 80ms.
 *
 * An element is only hidden just before it arrives (within about half a screen below the viewport),
 * and anything the reader has reached or passed is shown at once. So content is never hidden far
 * from where the reader is: without script, after a jump link, or for a tool reading the page.
 */
export function Reveal() {
  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const pending = new Set(document.querySelectorAll<HTMLElement>(".rise"));
    for (const el of pending) el.style.transitionDelay = `${Number(el.dataset.step ?? 0) * 80}ms`;

    const sweep = () => {
      const h = window.innerHeight;
      for (const el of pending) {
        const top = el.getBoundingClientRect().top;
        if (top < h * 0.9) {
          el.classList.add("is-in");
          pending.delete(el);
        } else if (top < h * 1.5) {
          el.classList.add("rise-armed");
        }
      }
    };

    // Whatever is on screen at load is shown without moving.
    const h = window.innerHeight;
    for (const el of pending) {
      if (el.getBoundingClientRect().top < h) {
        el.classList.add("is-in");
        pending.delete(el);
      }
    }
    sweep();

    let raf = 0;
    const onScroll = () => {
      if (raf) return;
      raf = requestAnimationFrame(() => {
        raf = 0;
        sweep();
      });
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
      cancelAnimationFrame(raf);
    };
  }, []);
  return null;
}
