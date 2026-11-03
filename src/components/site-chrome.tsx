import Link from "next/link";
import { Wordmark } from "@/components/wordmark";
import { getShared } from "@/lib/registry";

/** One frame for the whole site: equal outer margins, content up to 1440px. */
export const frame = "mx-auto w-full max-w-[1440px] px-[var(--margin)]";

/** The one button shape: square, flat, 48px tall. */
export const button =
  "inline-flex min-h-12 items-center justify-center px-6 text-body transition-[background-color,color,transform] duration-150 active:scale-[0.97]";

export const textLink =
  "text-accent-text underline decoration-1 underline-offset-[6px] transition-colors duration-150 hover:text-ink";

export function mailto(subject: string) {
  return `mailto:${getShared().developer.supportEmail}?subject=${encodeURIComponent(subject)}`;
}

/** Plain bar: wordmark, a few links, one action. */
export function SiteHeader({ links }: { links: { label: string; href: string; wide?: boolean }[] }) {
  return (
    <header className={`${frame} flex items-center justify-between py-6`}>
      <Wordmark />
      <nav aria-label="Main" className="flex items-center gap-6 text-small sm:gap-10">
        {links.map((l) => (
          <Link key={l.href} href={l.href} className={`${l.wide ? "hidden md:inline" : "hidden sm:inline"} transition-colors hover:text-accent-text`}>
            {l.label}
          </Link>
        ))}
        <a href={mailto("New project")} className={`${button} bg-ink px-5 text-small text-bg hover:bg-accent hover:text-accent-ink`}>
          Start a project
        </a>
      </nav>
    </header>
  );
}

/** Quiet close for inner pages: the studio, the address, the legal links. */
export function SiteFooter() {
  const { developer } = getShared();
  return (
    <footer className="mt-[var(--section-gap)] bg-surface">
      <div className={`${frame} grid gap-8 py-16 md:grid-cols-12`}>
        <div className="md:col-span-6">
          <Wordmark />
          <p className="mt-4 max-w-[40ch] text-muted">
            An independent studio in India. We build and ship web platforms, realtime systems and mobile apps.
          </p>
        </div>
        <ul className="flex flex-wrap gap-x-6 gap-y-3 md:col-span-4 md:col-start-9 md:flex-col">
          <li><Link href="/#apps" className={textLink}>Our apps</Link></li>
          <li><Link href="/privacy" className={textLink}>Privacy</Link></li>
          <li><a href={`mailto:${developer.supportEmail}`} className={textLink}>{developer.supportEmail}</a></li>
        </ul>
        <p className="text-small text-muted md:col-span-12">© {new Date().getFullYear()} {developer.displayName}</p>
      </div>
    </footer>
  );
}
