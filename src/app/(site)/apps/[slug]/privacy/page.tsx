import type { Metadata } from "next";
import { appUrls, getApp, getShared, supportEmail, thirdPartiesFor } from "@/lib/registry";
import { appStaticParams, loadApp, PolicyShell } from "../shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]/privacy">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: `${app?.name} Privacy Policy` };
}

export default async function PrivacyPage({ params }: PageProps<"/apps/[slug]/privacy">) {
  const app = await loadApp(params);
  const { developer, policy } = getShared();
  const p = app.privacy;
  const thirdParties = thirdPartiesFor(app);
  const email = supportEmail();
  const collects = p.dataCollected.length > 0;

  return (
    <PolicyShell app={app} title="Privacy Policy">
      <p>
        This Privacy Policy explains how {developer.displayName} (&ldquo;{developer.shortName}&rdquo;,
        &ldquo;we&rdquo;, &ldquo;us&rdquo;) handles information when you use <strong>{app.name}</strong>{" "}
        (the &ldquo;App&rdquo;, package <code>{app.packageName}</code>). By using the App you agree to this policy.
      </p>

      <h2>Information we collect</h2>
      {collects ? (
        <table>
          <thead>
            <tr><th>Data</th><th>Why</th><th>Shared</th><th>Optional</th></tr>
          </thead>
          <tbody>
            {p.dataCollected.map((d) => (
              <tr key={d.type}>
                <td>{d.type}</td>
                <td>{d.purpose}</td>
                <td>{d.shared ? "Yes, with the services listed below" : "No"}</td>
                <td>{d.optional ? "Yes" : "No"}</td>
              </tr>
            ))}
          </tbody>
        </table>
      ) : (
        <p>The App does not collect personal information that identifies you. Any data you create stays on your device unless stated below.</p>
      )}
      {p.analytics && (
        <p>We collect anonymous usage statistics (such as screens viewed and feature usage) to understand how the App is used and improve it.</p>
      )}
      {p.crashReporting && (
        <p>If the App crashes, a diagnostic report (device model, OS version, app version and stack trace) is sent so we can fix problems. It does not include your content.</p>
      )}
      {p.accounts && (
        <p>If you create an account, we store the details you provide (such as email address and display name) to sign you in and sync your data.</p>
      )}

      <h2>How we use information</h2>
      <ul>
        <li>To provide, maintain and improve the App.</li>
        <li>To respond to support requests.</li>
        {p.ads && <li>To show ads that keep the App free.</li>}
        {p.purchases && <li>To process and restore purchases.</li>}
        <li>To detect, prevent and fix technical or security issues.</li>
      </ul>
      <p>We do not sell your personal information.</p>

      {p.ads && (
        <>
          <h2>Advertising</h2>
          <p>
            The App shows ads served by Google AdMob, which may use your device&rsquo;s advertising ID and
            approximate location to show relevant ads and measure performance. You can reset your advertising ID
            or opt out of personalised ads in your device settings (Settings → Google → Ads).
          </p>
        </>
      )}

      {p.purchases && (
        <>
          <h2>Purchases</h2>
          <p>Payments are processed by Google Play. We never see or store your payment card details; we only receive confirmation of what you purchased.</p>
        </>
      )}

      <h2>Third-party services</h2>
      <p>The App uses the following services, each governed by its own privacy policy:</p>
      <ul>
        {thirdParties.map((tp) => (
          <li key={tp.id}>
            <a href={tp.policyUrl} target="_blank" rel="noopener noreferrer">{tp.name}</a> — {tp.purpose}
          </li>
        ))}
      </ul>

      <h2>Data retention and deletion</h2>
      <p>
        We keep information only as long as needed for the purposes above.
        {p.accounts ? (
          <>
            {" "}You can delete your account and associated data at any time — see{" "}
            <a href={appUrls(app).deleteAccount}>how to delete your account</a>. Requests are completed within{" "}
            {policy.deletionResponseDays} days.
          </>
        ) : (
          <> Uninstalling the App removes the data it stores on your device. You can also email us to request deletion of anything we hold.</>
        )}
      </p>

      <h2>Children</h2>
      {p.childDirected ? (
        <p>The App is designed for children and complies with Google Play&rsquo;s Families Policy. We do not knowingly collect personal information from children, and any ads shown are certified for families.</p>
      ) : (
        <p>The App is not directed to children under {policy.minimumAge}. We do not knowingly collect personal information from them. If you believe a child has provided us data, contact us and we will delete it.</p>
      )}

      <h2>Security</h2>
      <p>We use reasonable safeguards, including encryption in transit, to protect information. No method of transmission or storage is completely secure.</p>

      <h2>Your rights</h2>
      <p>Depending on where you live, you may have the right to access, correct, export or delete your personal information, or object to its processing. Email us to exercise these rights.</p>

      {p.extra && (
        <>
          <h2>Additional information</h2>
          <p className="whitespace-pre-line">{p.extra}</p>
        </>
      )}

      <h2>Changes</h2>
      <p>We may update this policy. Changes are posted on this page with a new effective date.</p>

      <h2>Contact</h2>
      <p>
        {developer.displayName}
        {developer.address && <>, {developer.address}</>} — <a href={`mailto:${email}`}>{email}</a>
      </p>
    </PolicyShell>
  );
}
