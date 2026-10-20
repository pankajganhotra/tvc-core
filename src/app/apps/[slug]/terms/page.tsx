import type { Metadata } from "next";
import { appUrls, getApp, getShared, supportEmail } from "@/lib/registry";
import { appStaticParams, loadApp, PolicyShell } from "../shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]/terms">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: `${app?.name} Terms of Use` };
}

export default async function TermsPage({ params }: PageProps<"/apps/[slug]/terms">) {
  const app = await loadApp(params);
  const { developer } = getShared();
  const email = supportEmail();

  return (
    <PolicyShell app={app} title="Terms of Use">
      <p>
        These terms govern your use of <strong>{app.name}</strong> (the &ldquo;App&rdquo;) provided by{" "}
        {developer.displayName}. By downloading or using the App you agree to them.
      </p>

      <h2>Licence</h2>
      <p>We grant you a personal, non-exclusive, non-transferable licence to use the App on devices you own or control, in line with these terms and the Google Play Terms of Service.</p>

      <h2>Acceptable use</h2>
      <ul>
        <li>Do not copy, modify, reverse engineer or redistribute the App except as allowed by law.</li>
        <li>Do not use the App for anything unlawful, or to harm, harass or impersonate others.</li>
        <li>Do not interfere with the App&rsquo;s servers or security.</li>
      </ul>

      {app.privacy.accounts && (
        <>
          <h2>Accounts</h2>
          <p>You are responsible for keeping your sign-in details secure. We may suspend accounts that break these terms. You can delete your account at any time from the <a href={appUrls(app).deleteAccount}>account deletion page</a>.</p>
        </>
      )}

      {app.privacy.purchases && (
        <>
          <h2>Purchases and subscriptions</h2>
          <p>Purchases are handled by Google Play and subject to its refund policy. Subscriptions renew automatically until cancelled in Google Play → Payments &amp; subscriptions.</p>
        </>
      )}

      <h2>Privacy</h2>
      <p>Our <a href={appUrls(app).privacy}>Privacy Policy</a> explains how we handle your information.</p>

      <h2>Disclaimer</h2>
      <p>The App is provided &ldquo;as is&rdquo; without warranties of any kind. To the maximum extent permitted by law, {developer.displayName} is not liable for indirect or consequential losses arising from your use of the App.</p>

      <h2>Changes and termination</h2>
      <p>We may update the App or these terms at any time. Continued use after changes means you accept them. You may stop using the App at any time by uninstalling it.</p>

      {developer.governingLaw && (
        <>
          <h2>Governing law</h2>
          <p>These terms are governed by the laws of {developer.governingLaw}.</p>
        </>
      )}

      <h2>Contact</h2>
      <p><a href={`mailto:${email}`}>{email}</a></p>
    </PolicyShell>
  );
}
