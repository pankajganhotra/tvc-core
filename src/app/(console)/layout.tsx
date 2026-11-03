import type { Metadata } from "next";
import Link from "next/link";
import { Wordmark } from "@/components/wordmark";
import { getShared } from "@/lib/registry";
import { column } from "./admin/ui";

export const metadata: Metadata = { robots: { index: false } };

/** The apps console shell: no sidebar, a 48px bar on the page ground over one centred column. */
export default function ConsoleLayout({ children }: LayoutProps<"/">) {
  const { developer } = getShared();
  return (
    <div className="flex flex-1 flex-col text-[15px] leading-[22px] [font-variant-numeric:tabular-nums]">
      <header className="sticky top-0 z-10 border-b border-surface-2 bg-bg">
        <div className={`${column} flex h-12 items-center justify-between gap-6`}>
          <div className="flex items-center gap-3">
            <Wordmark />
            <span className="text-muted">Apps console</span>
          </div>
          <nav aria-label="Console" className="flex items-center gap-6 font-semibold text-muted">
            <Link href="/admin" className="transition-colors hover:text-ink">
              Apps
            </Link>
            <Link href="/" className="transition-colors hover:text-ink">
              Site
            </Link>
            <span className="hidden font-normal text-faint md:inline">{developer.displayName}</span>
          </nav>
        </div>
      </header>
      <main className={`${column} flex-1 pt-8 pb-16`}>{children}</main>
    </div>
  );
}
