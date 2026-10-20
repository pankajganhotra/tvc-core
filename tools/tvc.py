#!/usr/bin/env python3
"""tvc — TVC - TheVibeCoder apps console.

One registry (apps/<slug>/app.json + shared/shared.json) drives the website,
policy pages, signing keys, Play Console and KPIs. Stdlib only.

Secrets never enter the repo:
  upload keystores   ~/.tvc/keys/<slug>/upload-keystore.p12
  keystore passwords macOS Keychain (service from shared.json android.keychainService)
  Play service acct  ~/.tvc/play-service-account.json  (or $PLAY_SERVICE_ACCOUNT_JSON)

Play Console mutations are dry runs unless --commit is passed.
"""
import argparse
import base64
import csv
import datetime as dt
import io
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import play  # noqa: E402  (vendored Play Console CLI)

ROOT = Path(__file__).resolve().parent.parent
APPS = ROOT / "apps"
PLAY_PY = ROOT / "tools" / "play.py"
SLUG_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
KEY_ALIAS = "upload"
SCOPES = " ".join([
    "https://www.googleapis.com/auth/androidpublisher",
    "https://www.googleapis.com/auth/playdeveloperreporting",
    "https://www.googleapis.com/auth/devstorage.read_only",
])


# --- registry ---------------------------------------------------------------

def load_json(path: Path):
    with open(path) as f:
        return json.load(f)


def save_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")


def shared() -> dict:
    return load_json(ROOT / "shared" / "shared.json")


def app_dir(slug: str) -> Path:
    return APPS / slug


def load_app(slug: str) -> dict:
    f = app_dir(slug) / "app.json"
    if not f.exists():
        sys.exit(f"unknown app '{slug}'. Known: {', '.join(all_slugs()) or '(none)'}")
    return load_json(f)


def save_app(app: dict) -> None:
    save_json(app_dir(app["slug"]) / "app.json", app)


def all_slugs() -> list:
    return sorted(d.name for d in APPS.iterdir()
                  if d.is_dir() and not d.name.startswith("_") and (d / "app.json").exists())


def urls(app: dict) -> dict:
    base = f"{shared()['developer']['website']}/apps/{app['slug']}"
    return {"page": base, "privacy": f"{base}/privacy", "terms": f"{base}/terms",
            "deleteAccount": f"{base}/delete-account", "support": f"{base}/support"}


def service_key() -> str:
    key = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON") or os.path.expanduser(
        shared()["playConsole"]["serviceAccountKey"])
    if not os.path.exists(key):
        sys.exit(f"no Play service account key at {key}. See README → 'Play Console access'.")
    return key


def run(cmd, **kw):
    print("$ " + " ".join(str(c) for c in cmd), file=sys.stderr)
    return subprocess.run([str(c) for c in cmd], **kw)


# --- new / list / check -----------------------------------------------------

def cmd_new(a):
    slug = a.slug
    if not SLUG_RE.match(slug):
        sys.exit("slug must be lowercase letters/digits separated by single dashes, e.g. habit-tracker")
    dest = app_dir(slug)
    if dest.exists():
        sys.exit(f"{dest.relative_to(ROOT)} already exists")
    pkg = a.package or f"{shared()['android']['packagePrefix']}.{slug.replace('-', '')}"
    taken = {load_app(s)["packageName"]: s for s in all_slugs()}
    if pkg in taken:
        sys.exit(f"package {pkg} already used by {taken[pkg]}")
    shutil.copytree(APPS / "_template", dest)
    for f in dest.rglob("*"):
        if f.is_file():
            f.write_text(f.read_text().replace("__SLUG__", slug).replace("__NAME__", a.name)
                         .replace("__PACKAGE__", pkg))
    app = load_app(slug)
    if a.tagline:
        app["tagline"] = a.tagline
    save_app(app)
    u = urls(app)
    print(f"""created apps/{slug}/  ({a.name}, {pkg})

Next:
  1. Edit apps/{slug}/app.json — tagline, description, privacy flags, thirdParties
     (ids from shared/shared.json). Add apps/{slug}/icon.png (512x512).
  2. ./tvc keys gen {slug}              upload keystore + fingerprints
  3. Use applicationId "{pkg}" in the Android project.
  4. git commit + push → Vercel deploys policy pages:
       privacy        {u['privacy']}
       delete account {u['deleteAccount']}
  5. Play Console (web, API can't): Create app → paste the URLs above in
     App content → Privacy policy / Data deletion; first AAB upload is manual.
  6. ./tvc play {slug} check            once the app exists in Play Console""")


def cmd_list(a):
    rows = [load_app(s) for s in all_slugs()]
    if not rows:
        print("no apps yet — ./tvc new <slug> --name \"App Name\"")
        return
    w = max(len(r["slug"]) for r in rows)
    for r in rows:
        key = "key✓" if r.get("signing", {}).get("uploadKeySha256") else "key✗"
        print(f"{r['slug']:<{w}}  {r['status']:<12} {key}  {r['packageName']}")


def cmd_check(a):
    sys.exit(run(["pnpm", "exec", "tsx", "scripts/validate.ts"], cwd=ROOT).returncode)


# --- keys -------------------------------------------------------------------

def keystore_path(slug: str) -> Path:
    return Path(os.path.expanduser(shared()["android"]["keysDir"])) / slug / "upload-keystore.p12"


def keychain_service() -> str:
    return shared()["android"]["keychainService"]


def keychain_get(slug: str) -> str:
    r = subprocess.run(["security", "find-generic-password", "-s", keychain_service(), "-a", slug, "-w"],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"no keystore password in Keychain for '{slug}' (service {keychain_service()})")
    return r.stdout.strip()


def keychain_set(slug: str, password: str) -> None:
    # -U updates an existing item. The password is briefly visible in this process's argv;
    # acceptable on a single-user Mac, and keytool itself only ever receives it via env.
    subprocess.run(["security", "add-generic-password", "-U", "-s", keychain_service(), "-a", slug,
                    "-l", f"TVC upload key: {slug}", "-w", password], check=True)


def fingerprints(slug: str) -> dict:
    env = {**os.environ, "TVC_STOREPASS": keychain_get(slug)}
    out = subprocess.run(["keytool", "-list", "-v", "-keystore", keystore_path(slug), "-alias", KEY_ALIAS,
                          "-storepass:env", "TVC_STOREPASS"], capture_output=True, text=True, env=env,
                         check=True).stdout
    fp = {}
    for algo, field in (("SHA1", "uploadKeySha1"), ("SHA256", "uploadKeySha256")):
        m = re.search(rf"^\s*{algo}:\s*([0-9A-F:]+)\s*$", out, re.M)
        if m:
            fp[field] = m.group(1)
    return fp


def cmd_keys_gen(a):
    app = load_app(a.slug)
    ks = keystore_path(a.slug)
    if ks.exists():
        sys.exit(f"{ks} already exists. An upload key is for life — losing or replacing it needs a "
                 "Play Console upload-key reset. Refusing to overwrite.")
    ks.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(ks.parent, 0o700)
    password = secrets.token_urlsafe(24)
    keychain_set(a.slug, password)
    dname = shared()["android"]["certDname"]
    run(["keytool", "-genkeypair", "-keystore", ks, "-storetype", "PKCS12", "-alias", KEY_ALIAS,
         "-keyalg", "RSA", "-keysize", "4096", "-validity", "10000", "-dname", dname,
         "-storepass:env", "TVC_STOREPASS", "-keypass:env", "TVC_STOREPASS"],
        env={**os.environ, "TVC_STOREPASS": password}, check=True, capture_output=True)
    os.chmod(ks, 0o600)
    app.setdefault("signing", {}).update(fingerprints(a.slug))
    app["signing"]["createdAt"] = dt.date.today().isoformat()
    save_app(app)
    print(f"""keystore  {ks}
password  macOS Keychain → service '{keychain_service()}', account '{a.slug}'
SHA-1     {app['signing'].get('uploadKeySha1')}
SHA-256   {app['signing'].get('uploadKeySha256')}

BACK UP {ks.parent} (e.g. to an encrypted drive / password manager). Fingerprints were written to apps/{a.slug}/app.json.
Wire the Android build:  ./tvc keys props {a.slug} <path/to/android>""")


def cmd_keys_show(a):
    app = load_app(a.slug)
    ks = keystore_path(a.slug)
    print(f"keystore      {ks} {'(present)' if ks.exists() else '(MISSING)'}")
    for k in ("uploadKeySha1", "uploadKeySha256", "appSigningKeySha256", "createdAt"):
        print(f"{k:<20}{app.get('signing', {}).get(k, '—')}")


def cmd_keys_props(a):
    load_app(a.slug)
    android = Path(a.android_dir).expanduser().resolve()
    if not android.is_dir():
        sys.exit(f"{android} is not a directory")
    pw = keychain_get(a.slug)
    out = android / "key.properties"
    out.write_text(f"storePassword={pw}\nkeyPassword={pw}\nkeyAlias={KEY_ALIAS}\nstoreFile={keystore_path(a.slug)}\n")
    os.chmod(out, 0o600)
    print(f"wrote {out} (contains the password — make sure key.properties is in that repo's .gitignore)")
    ignored = subprocess.run(["git", "-C", str(android), "check-ignore", "-q", str(out)]).returncode == 0
    if not ignored:
        print("WARNING: key.properties is NOT git-ignored in that repo. Add it before committing.")


def cmd_keys_app_signing(a):
    app = load_app(a.slug)
    sha = a.sha256.strip().upper()
    if not re.fullmatch(r"([0-9A-F]{2}:){31}[0-9A-F]{2}", sha):
        sys.exit("expected SHA-256 like AB:CD:…  (Play Console → Test and release → App integrity → App signing)")
    app.setdefault("signing", {})["appSigningKeySha256"] = sha
    save_app(app)
    print(f"recorded app signing key for {a.slug}; assetlinks.json updates on next deploy")


def cmd_keys_pem(a):
    load_app(a.slug)
    out = Path(a.out or f"{a.slug}-upload-cert.pem")
    run(["keytool", "-export", "-rfc", "-keystore", keystore_path(a.slug), "-alias", KEY_ALIAS,
         "-file", out, "-storepass:env", "TVC_STOREPASS"],
        env={**os.environ, "TVC_STOREPASS": keychain_get(a.slug)}, check=True)
    print(f"wrote public certificate {out} (for Play upload-key reset requests; not secret)")


def cmd_keys_gh_secrets(a):
    load_app(a.slug)
    if not shutil.which("gh"):
        sys.exit("gh CLI not found (brew install gh && gh auth login)")
    ks = keystore_path(a.slug)
    pw = keychain_get(a.slug)
    values = {
        "ANDROID_KEYSTORE_B64": base64.b64encode(ks.read_bytes()).decode(),
        "ANDROID_KEYSTORE_PASSWORD": pw,
        "ANDROID_KEY_ALIAS": KEY_ALIAS,
    }
    if a.with_play_key:
        values["PLAY_SERVICE_ACCOUNT_JSON"] = Path(service_key()).read_text()
    print(f"setting {', '.join(values)} on GitHub repo {a.repo}")
    for name, value in values.items():
        subprocess.run(["gh", "secret", "set", name, "--repo", a.repo], input=value, text=True, check=True)
    print("done. Use .github/workflows/android-release.yml from this repo (see README).")


# --- Play Console -----------------------------------------------------------

def play_cmd(app: dict, *args):
    return [sys.executable, PLAY_PY, "--key", service_key(), "--package", app["packageName"], *args]


def cmd_play(a):
    app = load_app(a.slug)
    sys.exit(subprocess.run(play_cmd(app, *a.args)).returncode)


def cmd_release(a):
    app = load_app(a.slug)
    track = a.track or shared()["playConsole"]["defaultTrack"]
    if track == "production" and a.commit and not a.yes:
        sys.exit("production release: re-run with --yes to confirm")
    args = ["upload", "--aab", a.aab, "--track", track, "--status", a.status]
    if a.notes:
        args += ["--notes", a.notes]
    if a.status == "inProgress":
        args += ["--fraction", str(a.fraction)]
    if a.commit:
        args.append("--commit")
    r = subprocess.run(play_cmd(app, *args), capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    sys.stderr.write(r.stderr)
    if r.returncode != 0:
        sys.exit(r.returncode)
    m = re.search(r"uploaded versionCode (\d+)", r.stdout)
    if a.commit and m:
        f = app_dir(a.slug) / "releases.json"
        history = load_json(f) if f.exists() else []
        history.append({"at": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
                        "track": track, "versionCode": m.group(1), "status": a.status,
                        "notes": a.notes or ""})
        save_json(f, history)
        print(f"recorded in apps/{a.slug}/releases.json — commit it to update the dashboard")


def cmd_listing_push(a):
    app = load_app(a.slug)
    d = app_dir(a.slug) / "listing" / a.lang
    read = lambda n: (d / n).read_text().strip() if (d / n).exists() else ""  # noqa: E731
    title, short = read("title.txt"), read("short.txt")
    args = ["listing", "--lang", a.lang]
    if title:
        args += ["--title", title]
    if short:
        args += ["--short", short]
    if read("full.txt"):
        args += ["--full-file", d / "full.txt"]
    if a.commit:
        args.append("--commit")
    rc = subprocess.run(play_cmd(app, *args)).returncode
    if rc:
        sys.exit(rc)
    dev = shared()["developer"]
    details = ["details", "--email", dev["supportEmail"], "--website", urls(app)["page"]]
    sys.exit(subprocess.run(play_cmd(app, *details, *(["--commit"] if a.commit else []))).returncode)


def cmd_testers(a):
    app = load_app(a.slug)
    groups = a.groups or shared()["playConsole"]["testerGroups"]
    if not groups:
        sys.exit("no tester groups: pass them or set playConsole.testerGroups in shared/shared.json")
    args = ["testers", "--track", a.track, *groups] + (["--commit"] if a.commit else [])
    sys.exit(subprocess.run(play_cmd(app, *args)).returncode)


# --- KPIs -------------------------------------------------------------------

def http(token: str, method: str, url: str, body=None) -> bytes:
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": f"Bearer {token}", **({"Content-Type": "application/json"} if data else {})})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        raise play.PlayError(f"{e.code} {e.read().decode()[:300]}")


def kpi_reviews(token: str, pkg: str) -> dict:
    url = f"{play.API}/{pkg}/reviews?maxResults=100"
    out = json.loads(http(token, "GET", url) or b"{}")
    reviews = []
    for r in out.get("reviews", []):
        c = r["comments"][0]["userComment"]
        secs = int(c.get("lastModified", {}).get("seconds", 0))
        reviews.append({"stars": c.get("starRating", 0), "author": r.get("authorName", ""),
                        "text": c.get("text", "").strip(),
                        "at": dt.datetime.fromtimestamp(secs, dt.timezone.utc).isoformat(timespec="seconds")})
    avg = round(sum(r["stars"] for r in reviews) / len(reviews), 2) if reviews else None
    return {"count": len(reviews), "average": avg, "latest": reviews[:5]}


def _date(d: dict) -> dt.date:
    return dt.date(d["year"], d["month"], d["day"])


def kpi_vitals(token: str, pkg: str) -> dict:
    base = f"https://playdeveloperreporting.googleapis.com/v1beta1/apps/{pkg}"
    result, window = {}, ""
    for metric_set, metric in (("crashRateMetricSet", "crashRate"), ("anrRateMetricSet", "anrRate")):
        info = json.loads(http(token, "GET", f"{base}/{metric_set}"))
        daily = next(f for f in info["freshnessInfo"]["freshnesses"] if f["aggregationPeriod"] == "DAILY")
        end = _date(daily["latestEndTime"])
        start = end - dt.timedelta(days=28)
        tz = {"id": "America/Los_Angeles"}
        body = {"timelineSpec": {"aggregationPeriod": "DAILY",
                                 "startTime": {"year": start.year, "month": start.month, "day": start.day, "timeZone": tz},
                                 "endTime": {"year": end.year, "month": end.month, "day": end.day, "timeZone": tz}},
                "metrics": [metric, "distinctUsers"]}
        rows = json.loads(http(token, "POST", f"{base}/{metric_set}:query", body)).get("rows", [])
        num = den = 0.0
        for row in rows:
            m = {x["metric"]: float(x.get("decimalValue", {}).get("value", 0)) for x in row.get("metrics", [])}
            num += m.get(metric, 0) * m.get("distinctUsers", 0)
            den += m.get("distinctUsers", 0)
        result[metric] = round(num / den, 6) if den else None
        window = f"{start.isoformat()}..{end.isoformat()}"
    return {"crashRate": result.get("crashRate"), "anrRate": result.get("anrRate"), "window": window}


def kpi_installs(token: str, pkg: str, bucket: str) -> dict:
    today = dt.date.today().replace(day=1)
    for month in (today, (today - dt.timedelta(days=1)).replace(day=1)):
        ym = month.strftime("%Y%m")
        obj = urllib.parse.quote(f"stats/installs/installs_{pkg}_{ym}_overview.csv", safe="")
        try:
            raw = http(token, "GET", f"https://storage.googleapis.com/storage/v1/b/{bucket}/o/{obj}?alt=media")
        except play.PlayError as e:
            if str(e).startswith("404"):
                continue
            raise
        text = raw.decode("utf-16") if raw[:2] in (b"\xff\xfe", b"\xfe\xff") else raw.decode("utf-8-sig")
        rows = list(csv.DictReader(io.StringIO(text)))
        num = lambda r, k: float(r[k]) if r.get(k) not in (None, "") else None  # noqa: E731
        last = rows[-1] if rows else {}
        return {"month": month.strftime("%Y-%m"),
                "dailyUserInstalls": num(last, "Daily User Installs"),
                "dailyUserUninstalls": num(last, "Daily User Uninstalls"),
                "activeDevices": num(last, "Active Device Installs"),
                "series": [{"date": r["Date"], "installs": num(r, "Daily User Installs") or 0} for r in rows]}
    raise play.PlayError("no installs report yet for this or last month")


def cmd_kpi_pull(a):
    slugs = a.slugs or [s for s in all_slugs()
                        if load_app(s)["status"] in ("internal", "closed", "open", "production")]
    if not slugs:
        print("no released apps to pull (status internal/closed/open/production)")
        return
    token = play.access_token(service_key(), SCOPES)
    bucket = shared()["playConsole"].get("statsBucket", "")
    for slug in slugs:
        app = load_app(slug)
        pkg = app["packageName"]
        out = {"fetchedAt": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"), "errors": []}
        sources = [("reviews", lambda: kpi_reviews(token, pkg)), ("vitals", lambda: kpi_vitals(token, pkg))]
        if bucket:
            sources.append(("installs", lambda: kpi_installs(token, pkg, bucket)))
        for name, fn in sources:
            try:
                out[name] = fn()
            except (play.PlayError, KeyError, StopIteration, ValueError) as e:
                out["errors"].append(f"{name}: {e}")
        save_json(app_dir(slug) / "kpis.json", out)
        print(f"{slug}: " + ", ".join(k for k in ("reviews", "vitals", "installs") if k in out)
              + (f"  ({len(out['errors'])} error(s))" if out["errors"] else ""))
        for e in out["errors"]:
            print(f"  ! {e}")
    print("commit apps/*/kpis.json and push to refresh the dashboard")


# --- web / deploy -----------------------------------------------------------

def cmd_policy_check(a):
    base = a.base.rstrip("/") if a.base else shared()["developer"]["website"]
    bad = 0
    for slug in all_slugs():
        for p in ("privacy", "terms", "support", "delete-account"):
            url = f"{base}/apps/{slug}/{p}"
            try:
                with urllib.request.urlopen(urllib.request.Request(url, method="HEAD"), timeout=20) as r:
                    code = r.status
            except urllib.error.HTTPError as e:
                code = e.code
            except urllib.error.URLError as e:
                code = f"ERR {e.reason}"
            ok = code == 200
            bad += not ok
            print(f"{'✓' if ok else '✗'} {code}  {url}")
    for extra in ("app-ads.txt", ".well-known/assetlinks.json"):
        url = f"{base}/{extra}"
        try:
            with urllib.request.urlopen(url, timeout=20) as r:
                print(f"✓ {r.status}  {url}")
        except (urllib.error.HTTPError, urllib.error.URLError) as e:
            bad += 1
            print(f"✗ {getattr(e, 'code', e)}  {url}")
    sys.exit(1 if bad else 0)


def cmd_deploy(a):
    cmd = ["vercel", "deploy", "--yes"] + (["--prod"] if a.prod else [])
    sys.exit(run(cmd, cwd=ROOT).returncode)


def cmd_domains(a):
    """Attach <slug>.<domain> to a Vercel project (the app's own web project, or this site)."""
    app = load_app(a.slug)
    domain = shared()["developer"]["domain"]
    host = f"{a.slug}.{domain}"
    project = a.project or app.get("web", {}).get("vercelProject") or "tvc-apps-infra"
    rc = run(["vercel", "domains", "add", host, project], cwd=ROOT).returncode
    if rc == 0:
        web = app.setdefault("web", {})
        if project == "tvc-apps-infra":
            web["subdomain"] = True
        else:
            web["vercelProject"] = project
            web["url"] = web.get("url") or f"https://{host}"
        save_app(app)
        print(f"{host} → {project}; recorded in apps/{a.slug}/app.json")
    sys.exit(rc)


def cmd_doctor(a):
    ok = True
    for tool in ("keytool", "openssl", "security", "pnpm", "vercel", "gh"):
        path = shutil.which(tool)
        print(f"{'✓' if path else '✗'} {tool:<9} {path or 'not found'}")
        ok &= bool(path) or tool in ("gh",)
    key = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON") or os.path.expanduser(shared()["playConsole"]["serviceAccountKey"])
    if os.path.exists(key):
        mode = oct(os.stat(key).st_mode & 0o777)
        print(f"{'✓' if mode == '0o600' else '!'} play key  {key} ({mode}{'' if mode == '0o600' else ' — chmod 600'})")
    else:
        print(f"✗ play key  {key} missing (see README → Play Console access)")
    for slug in all_slugs():
        ks = keystore_path(slug)
        print(f"{'✓' if ks.exists() else '·'} keystore  {slug}: {ks if ks.exists() else 'not generated'}")
    sys.exit(0 if ok else 1)


# --- CLI --------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(prog="tvc", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("new", help="add an app from apps/_template")
    s.add_argument("slug")
    s.add_argument("--name", required=True, help="display name (max 30 chars)")
    s.add_argument("--package", help="applicationId (default: <packagePrefix>.<slug>)")
    s.add_argument("--tagline")
    s.set_defaults(fn=cmd_new)

    sub.add_parser("list", help="list apps").set_defaults(fn=cmd_list)
    sub.add_parser("check", help="validate registry + readiness").set_defaults(fn=cmd_check)

    k = sub.add_parser("keys", help="upload signing keys").add_subparsers(dest="keys_cmd", required=True)
    s = k.add_parser("gen", help="generate upload keystore (password → Keychain)")
    s.add_argument("slug")
    s.set_defaults(fn=cmd_keys_gen)
    s = k.add_parser("show", help="show keystore location + fingerprints")
    s.add_argument("slug")
    s.set_defaults(fn=cmd_keys_show)
    s = k.add_parser("props", help="write android/key.properties for local release builds")
    s.add_argument("slug")
    s.add_argument("android_dir")
    s.set_defaults(fn=cmd_keys_props)
    s = k.add_parser("app-signing", help="record Play App Signing SHA-256 (for App Links)")
    s.add_argument("slug")
    s.add_argument("sha256")
    s.set_defaults(fn=cmd_keys_app_signing)
    s = k.add_parser("pem", help="export upload certificate (public) as PEM")
    s.add_argument("slug")
    s.add_argument("--out")
    s.set_defaults(fn=cmd_keys_pem)
    s = k.add_parser("gh-secrets", help="push keystore (+ optional Play key) to a GitHub repo's Actions secrets")
    s.add_argument("slug")
    s.add_argument("--repo", required=True, help="owner/name of the app's repo")
    s.add_argument("--with-play-key", action="store_true", help="also set PLAY_SERVICE_ACCOUNT_JSON")
    s.set_defaults(fn=cmd_keys_gh_secrets)

    s = sub.add_parser("play", help="run any play.py command for an app (package + key filled in)")
    s.add_argument("slug")
    s.add_argument("args", nargs=argparse.REMAINDER)
    s.set_defaults(fn=cmd_play)

    s = sub.add_parser("release", help="upload an AAB to a track (dry run unless --commit)")
    s.add_argument("slug")
    s.add_argument("--aab", required=True)
    s.add_argument("--track", help="default: playConsole.defaultTrack")
    s.add_argument("--status", default="completed", choices=["draft", "completed", "inProgress", "halted"])
    s.add_argument("--fraction", type=float, default=0.1)
    s.add_argument("--notes")
    s.add_argument("--commit", action="store_true")
    s.add_argument("--yes", action="store_true", help="confirm a production release")
    s.set_defaults(fn=cmd_release)

    lp = sub.add_parser("listing", help="store listing").add_subparsers(dest="listing_cmd", required=True)
    s = lp.add_parser("push", help="push apps/<slug>/listing/<lang>/*.txt + contact details")
    s.add_argument("slug")
    s.add_argument("--lang", default="en-US")
    s.add_argument("--commit", action="store_true")
    s.set_defaults(fn=cmd_listing_push)

    s = sub.add_parser("testers", help="set tester Google Groups on a track (default: shared groups)")
    s.add_argument("slug")
    s.add_argument("--track", default="alpha")
    s.add_argument("groups", nargs="*")
    s.add_argument("--commit", action="store_true")
    s.set_defaults(fn=cmd_testers)

    kp = sub.add_parser("kpi", help="KPIs").add_subparsers(dest="kpi_cmd", required=True)
    s = kp.add_parser("pull", help="pull reviews, vitals, installs → apps/<slug>/kpis.json")
    s.add_argument("slugs", nargs="*", help="default: every released app")
    s.set_defaults(fn=cmd_kpi_pull)

    pp = sub.add_parser("policy", help="policy pages").add_subparsers(dest="policy_cmd", required=True)
    s = pp.add_parser("check", help="verify every policy URL returns 200")
    s.add_argument("--base", help="default: shared developer.website (use a preview URL to test)")
    s.set_defaults(fn=cmd_policy_check)

    s = sub.add_parser("deploy", help="deploy the site with the Vercel CLI (CI normally does this)")
    s.add_argument("--prod", action="store_true")
    s.set_defaults(fn=cmd_deploy)

    s = sub.add_parser("domains", help="attach <slug>.<domain> to a Vercel project")
    s.add_argument("slug")
    s.add_argument("--project", help="Vercel project name (default: app.web.vercelProject or this site)")
    s.set_defaults(fn=cmd_domains)

    sub.add_parser("doctor", help="check local tooling, keys and access").set_defaults(fn=cmd_doctor)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
