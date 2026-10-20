#!/usr/bin/env python3
"""Google Play Console CLI over the official Android Publisher API v3.

Stdlib only; JWTs are signed with the `openssl` CLI. Auth comes from a
service-account JSON key: --key PATH or env PLAY_SERVICE_ACCOUNT_JSON.

Every mutating command runs inside an edit, validates it, and then DELETES
the edit unless --commit is given, so the default is a dry run.
"""
import argparse
import base64
import json
import mimetypes
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications"
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications"
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
IMAGE_TYPES = [
    "icon", "featureGraphic", "phoneScreenshots", "sevenInchScreenshots",
    "tenInchScreenshots", "tvBanner", "tvScreenshots", "wearScreenshots",
]


class PlayError(Exception):
    pass


def _b64(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def access_token(key_path: str, scope: str = SCOPE) -> str:
    with open(key_path) as f:
        sa = json.load(f)
    now = int(time.time())
    header = _b64(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = _b64(json.dumps({
        "iss": sa["client_email"], "scope": scope, "aud": sa["token_uri"],
        "iat": now, "exp": now + 3600,
    }).encode())
    signing_input = f"{header}.{claims}".encode()
    with tempfile.TemporaryDirectory() as d:
        pem = os.path.join(d, "k.pem")
        fd = os.open(pem, os.O_WRONLY | os.O_CREAT, 0o600)
        with os.fdopen(fd, "w") as f:
            f.write(sa["private_key"])
        sig = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", pem],
            input=signing_input, capture_output=True, check=True,
        ).stdout
    jwt = f"{header}.{claims}.{_b64(sig)}"
    body = urllib.parse.urlencode({
        "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
        "assertion": jwt,
    }).encode()
    req = urllib.request.Request(sa["token_uri"], data=body, method="POST")
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)["access_token"]
    except urllib.error.HTTPError as e:
        raise PlayError(f"token exchange failed: {e.code} {e.read().decode()}")


class Play:
    def __init__(self, token: str, package: str):
        self.token = token
        self.pkg = package
        self.edit = None

    def call(self, method, path, body=None, data=None, ctype=None, upload=False, query=None):
        base = UPLOAD if upload else API
        url = f"{base}/{self.pkg}{path}"
        if query:
            url += "?" + urllib.parse.urlencode(query)
        headers = {"Authorization": f"Bearer {self.token}"}
        if body is not None:
            data = json.dumps(body).encode()
            ctype = "application/json"
        if ctype:
            headers["Content-Type"] = ctype
        req = urllib.request.Request(url, data=data, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=600) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            raise PlayError(f"{method} {path}: {e.code} {e.read().decode()}")

    # --- edit lifecycle ---
    def begin(self):
        self.edit = self.call("POST", "/edits", body={})["id"]
        return self.edit

    def finish(self, commit: bool, not_for_review: bool = False):
        self.call("POST", f"/edits/{self.edit}:validate")
        if commit:
            q = {"changesNotSentForReview": "true"} if not_for_review else None
            self.call("POST", f"/edits/{self.edit}:commit", query=q)
            print("COMMITTED")
        else:
            self.call("DELETE", f"/edits/{self.edit}")
            print("DRY RUN: edit validated and discarded (pass --commit to apply)")

    def abort(self):
        if self.edit:
            try:
                self.call("DELETE", f"/edits/{self.edit}")
            except PlayError:
                pass

    def e(self, path):
        return f"/edits/{self.edit}{path}"


# --- commands ---

def cmd_check(p, a):
    p.begin()
    details = p.call("GET", p.e("/details"))
    tracks = p.call("GET", p.e("/tracks")).get("tracks", [])
    p.abort()
    print(json.dumps({"package": p.pkg, "details": details,
                      "tracks": [t["track"] for t in tracks]}, indent=2))


def cmd_tracks(p, a):
    p.begin()
    out = p.call("GET", p.e("/tracks"))
    p.abort()
    print(json.dumps(out, indent=2))


def cmd_listing_get(p, a):
    p.begin()
    out = p.call("GET", p.e(f"/listings/{a.lang}" if a.lang else "/listings"))
    p.abort()
    print(json.dumps(out, indent=2))


def cmd_upload(p, a):
    p.begin()
    with open(a.aab, "rb") as f:
        res = p.call("POST", p.e("/bundles"), data=f.read(),
                     ctype="application/octet-stream", upload=True,
                     query={"uploadType": "media"})
    vc = res["versionCode"]
    print(f"uploaded versionCode {vc}")
    release = {"versionCodes": [str(vc)], "status": a.status}
    if a.name:
        release["name"] = a.name
    if a.status == "inProgress":
        release["userFraction"] = a.fraction
    if a.notes:
        release["releaseNotes"] = [{"language": a.lang, "text": a.notes}]
    p.call("PUT", p.e(f"/tracks/{a.track}"),
           body={"track": a.track, "releases": [release]})
    print(f"track {a.track}: versionCode {vc} status {a.status}")
    p.finish(a.commit)


def cmd_promote(p, a):
    p.begin()
    src = p.call("GET", p.e(f"/tracks/{a.from_track}"))
    rel = next((r for r in src.get("releases", []) if r.get("versionCodes")), None)
    if not rel:
        raise PlayError(f"no release with versionCodes on {a.from_track}")
    new = {k: v for k, v in rel.items() if k in ("versionCodes", "name", "releaseNotes")}
    new["status"] = a.status
    if a.status == "inProgress":
        new["userFraction"] = a.fraction
    p.call("PUT", p.e(f"/tracks/{a.to_track}"), body={"track": a.to_track, "releases": [new]})
    print(f"{a.from_track} -> {a.to_track}: versionCodes {new['versionCodes']} status {a.status}")
    p.finish(a.commit)


def cmd_listing(p, a):
    p.begin()
    body = {"language": a.lang}
    try:
        body.update(p.call("GET", p.e(f"/listings/{a.lang}")))
    except PlayError:
        pass
    for field, val in (("title", a.title), ("shortDescription", a.short),
                       ("fullDescription", a.full_file and open(a.full_file).read()),
                       ("video", a.video)):
        if val:
            body[field] = val
    p.call("PUT", p.e(f"/listings/{a.lang}"), body=body)
    print(f"listing {a.lang}: " + ", ".join(k for k in body if k != "language"))
    p.finish(a.commit)


def cmd_details(p, a):
    p.begin()
    body = p.call("GET", p.e("/details"))
    for field, val in (("contactEmail", a.email), ("contactWebsite", a.website),
                       ("contactPhone", a.phone), ("defaultLanguage", a.default_lang)):
        if val:
            body[field] = val
    p.call("PUT", p.e("/details"), body=body)
    print("details: " + json.dumps(body))
    p.finish(a.commit)


def cmd_images(p, a):
    p.begin()
    if a.replace:
        p.call("DELETE", p.e(f"/listings/{a.lang}/{a.type}"))
    for path in a.files:
        ctype = mimetypes.guess_type(path)[0] or "image/png"
        with open(path, "rb") as f:
            p.call("POST", p.e(f"/listings/{a.lang}/{a.type}"), data=f.read(),
                   ctype=ctype, upload=True, query={"uploadType": "media"})
        print(f"{a.type}: uploaded {os.path.basename(path)}")
    p.finish(a.commit)


def cmd_testers(p, a):
    p.begin()
    p.call("PUT", p.e(f"/testers/{a.track}"), body={"googleGroups": a.groups})
    print(f"testers {a.track}: {a.groups}")
    p.finish(a.commit)


def cmd_data_safety(p, a):
    csv = open(a.csv).read()
    if not a.commit:
        print(f"DRY RUN: would POST {len(csv)} bytes of data-safety CSV (no edit/validate for this endpoint)")
        return
    p.call("POST", "/dataSafety", body={"safetyLabels": csv})
    print("data safety labels updated")


def cmd_reviews(p, a):
    out = p.call("GET", "/reviews", query={"maxResults": a.max})
    for r in out.get("reviews", []):
        c = r["comments"][0]["userComment"]
        print(f"[{c.get('starRating')}*] {r.get('authorName', '?')}: {c.get('text', '').strip()}")
    if not out.get("reviews"):
        print("no reviews (API only returns reviews from the last week)")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--key", default=os.environ.get("PLAY_SERVICE_ACCOUNT_JSON"),
                    help="service account JSON (default: $PLAY_SERVICE_ACCOUNT_JSON)")
    ap.add_argument("--package", required=True, help="application ID, e.g. com.example.app")
    sub = ap.add_subparsers(dest="cmd", required=True)

    def mut(sp):
        sp.add_argument("--commit", action="store_true", help="apply changes (default: dry run)")
        return sp

    sub.add_parser("check", help="verify access; print details + track names").set_defaults(fn=cmd_check)
    sub.add_parser("tracks", help="list tracks and releases").set_defaults(fn=cmd_tracks)

    s = sub.add_parser("listing-get", help="show store listing(s)")
    s.add_argument("--lang")
    s.set_defaults(fn=cmd_listing_get)

    s = mut(sub.add_parser("upload", help="upload AAB and assign to a track"))
    s.add_argument("--aab", required=True)
    s.add_argument("--track", default="internal", help="internal|alpha|beta|production|<custom closed track>")
    s.add_argument("--status", default="draft", choices=["draft", "completed", "inProgress", "halted"])
    s.add_argument("--fraction", type=float, default=0.1, help="rollout fraction for inProgress")
    s.add_argument("--name")
    s.add_argument("--notes", help="release notes text")
    s.add_argument("--lang", default="en-US")
    s.set_defaults(fn=cmd_upload)

    s = mut(sub.add_parser("promote", help="copy latest release from one track to another"))
    s.add_argument("--from", dest="from_track", required=True)
    s.add_argument("--to", dest="to_track", required=True)
    s.add_argument("--status", default="draft", choices=["draft", "completed", "inProgress"])
    s.add_argument("--fraction", type=float, default=0.1)
    s.set_defaults(fn=cmd_promote)

    s = mut(sub.add_parser("listing", help="update store listing text"))
    s.add_argument("--lang", default="en-US")
    s.add_argument("--title", help="max 30 chars")
    s.add_argument("--short", help="short description, max 80 chars")
    s.add_argument("--full-file", help="file with full description, max 4000 chars")
    s.add_argument("--video", help="YouTube URL")
    s.set_defaults(fn=cmd_listing)

    s = mut(sub.add_parser("details", help="update contact details"))
    s.add_argument("--email")
    s.add_argument("--website")
    s.add_argument("--phone")
    s.add_argument("--default-lang")
    s.set_defaults(fn=cmd_details)

    s = mut(sub.add_parser("images", help="upload listing images"))
    s.add_argument("--lang", default="en-US")
    s.add_argument("--type", required=True, choices=IMAGE_TYPES)
    s.add_argument("--replace", action="store_true", help="delete existing images of this type first")
    s.add_argument("files", nargs="+")
    s.set_defaults(fn=cmd_images)

    s = mut(sub.add_parser("testers", help="set Google Groups allowed on a testing track"))
    s.add_argument("--track", required=True)
    s.add_argument("groups", nargs="+", help="group emails, e.g. testers@googlegroups.com")
    s.set_defaults(fn=cmd_testers)

    s = mut(sub.add_parser("data-safety", help="upload Data safety CSV exported from Play Console"))
    s.add_argument("--csv", required=True)
    s.set_defaults(fn=cmd_data_safety)

    s = sub.add_parser("reviews", help="recent reviews")
    s.add_argument("--max", type=int, default=20)
    s.set_defaults(fn=cmd_reviews)

    a = ap.parse_args()
    if not a.key:
        sys.exit("no key: pass --key or set PLAY_SERVICE_ACCOUNT_JSON")
    p = Play(access_token(a.key), a.package)
    try:
        a.fn(p, a)
    except PlayError as e:
        p.abort()
        sys.exit(f"error: {e}")


if __name__ == "__main__":
    main()
