import type { Metadata } from "next";
import { getApp, getShared, supportEmail } from "@/lib/registry";
import { appStaticParams, loadApp, PolicyShell } from "../shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]/delete-account">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: `Delete your ${app?.name} account` };
}

// Google Play requires a public URL describing how users request account and data deletion.
export default async function DeleteAccountPage({ params }: PageProps<"/apps/[slug]/delete-account">) {
  const app = await loadApp(params);
  const { developer, policy } = getShared();
  const email = supportEmail();
  const subject = encodeURIComponent(`Delete my ${app.name} account`);

  return (
    <PolicyShell app={app} title={`Delete your ${app.name} account and data`}>
      {app.privacy.accounts ? (
        <>
          <h2>Delete from the app</h2>
          <p>Open {app.name} → {app.privacy.deleteInApp ?? "Settings → Account"} → <strong>Delete account</strong>, then confirm.</p>

          <h2>Or request by email</h2>
          <p>
            Send an email from the address linked to your account to{" "}
            <a href={`mailto:${email}?subject=${subject}`}>{email}</a> with the subject
            &ldquo;Delete my {app.name} account&rdquo;. We may ask you to confirm ownership.
          </p>
        </>
      ) : (
        <>
          <p>{app.name} does not use accounts. All app data is stored on your device and is removed when you uninstall the App or clear its storage (Settings → Apps → {app.name} → Storage → Clear storage).</p>
          <p>To delete anything else we may hold (such as support emails), write to <a href={`mailto:${email}?subject=${subject}`}>{email}</a>.</p>
        </>
      )}

      {app.privacy.accounts && (
        <>
          <h2>What gets deleted</h2>
          <ul>
            <li>Your account profile and sign-in details.</li>
            <li>Content and data associated with your account.</li>
          </ul>

          <h2>What may be kept</h2>
          <ul>
            <li>Purchase records required by law or by Google Play, for up to the legally required period.</li>
            <li>Anonymous, aggregated analytics that cannot identify you.</li>
          </ul>
        </>
      )}
      <p>Deletion is completed within {policy.deletionResponseDays} days of your request. — {developer.displayName}</p>
    </PolicyShell>
  );
}
