import Link from "next/link";
import { Wordmark } from "@/components/wordmark";
import { getShared } from "@/lib/registry";

const YEAR = new Date().getFullYear();

// Chrome for inner pages: app pages, policies, admin.
export default function SiteLayout({ children }: LayoutProps<"/">) {
  const { developer } = getShared();
  return (
    <>
      <header className="border-b border-line">
        <nav className="mx-auto flex max-w-4xl items-center justify-between px-4 py-4">
          <Wordmark />
          <div className="flex gap-5 text-sm text-muted">
            <Link href="/#apps" className="hover:text-foreground">Apps</Link>
            <Link href="/privacy" className="hover:text-foreground">Privacy</Link>
            <a href={`mailto:${developer.supportEmail}`} className="hover:text-foreground">Contact</a>
          </div>
        </nav>
      </header>
      <main className="mx-auto w-full max-w-4xl flex-1 px-4 py-10">{children}</main>
      <footer className="border-t border-line">
        <div className="mx-auto flex max-w-4xl flex-wrap justify-between gap-2 px-4 py-6 text-sm text-muted">
          <span>© {YEAR} {developer.displayName}</span>
          <a href={`mailto:${developer.supportEmail}`} className="hover:text-foreground">{developer.supportEmail}</a>
        </div>
      </footer>
    </>
  );
}
