import type { Metadata } from "next";
import Link from "next/link";
import { Geist, Geist_Mono } from "next/font/google";
import { getShared } from "@/lib/registry";
import "./globals.css";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

const { developer } = getShared();
const YEAR = new Date().getFullYear();

export const metadata: Metadata = {
  metadataBase: new URL(developer.website),
  title: { default: developer.displayName, template: `%s · ${developer.shortName}` },
  description: `Apps by ${developer.displayName}.`,
  authors: [{ name: developer.displayName, url: developer.website }],
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable} h-full antialiased`}
    >
      <body className="flex min-h-full flex-col font-sans">
        <header className="border-b border-line">
          <nav className="mx-auto flex max-w-4xl items-center justify-between px-4 py-4">
            <Link href="/" className="flex items-center gap-2 font-semibold tracking-tight">
              <span className="rounded-md bg-accent px-1.5 py-0.5 font-mono text-xs text-background">
                {developer.shortName}
              </span>
              {developer.name}
            </Link>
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
            <span>{developer.domain}</span>
          </div>
        </footer>
      </body>
    </html>
  );
}
