import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = { title: "TVC web app", description: "Replace me" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
