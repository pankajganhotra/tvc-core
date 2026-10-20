import type { Metadata } from "next";
import { appUrls, getApp, supportEmail } from "@/lib/registry";
import { appStaticParams, loadApp, PolicyShell } from "../shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]/support">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: `${app?.name} Support` };
}

export default async function SupportPage({ params }: PageProps<"/apps/[slug]/support">) {
  const app = await loadApp(params);
  const email = supportEmail();
  const urls = appUrls(app);

  return (
    <PolicyShell app={app} title="Support">
      <p>
        Need help with {app.name}, found a bug, or have an idea? Email{" "}
        <a href={`mailto:${email}?subject=${encodeURIComponent(`${app.name} support`)}`}>{email}</a>. Include your
        device model, Android version and the app version (Settings → About) so we can help faster.
      </p>
      <h2>Useful links</h2>
      <ul>
        <li><a href={urls.privacy}>Privacy policy</a></li>
        <li><a href={urls.terms}>Terms of use</a></li>
        <li><a href={urls.deleteAccount}>Delete your data</a></li>
      </ul>
    </PolicyShell>
  );
}
