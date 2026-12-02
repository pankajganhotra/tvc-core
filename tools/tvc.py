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
import pwd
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
import firebase  # noqa: E402  (Firebase REST helpers)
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


def tvc_path(p: str) -> str:
    """Expand ~ for ~/.tvc state; falls back to the account's real home when $HOME is overridden (agent runs)."""
    out = os.path.expanduser(p)
    if p.startswith("~/") and not os.path.exists(out):
        real = os.path.join(pwd.getpwuid(os.getuid()).pw_dir, p[2:])
        if os.path.exists(real) or not os.path.exists(os.path.dirname(out)):
            return real
    return out


def service_key() -> str:
    key = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON") or tvc_path(
        shared()["playConsole"]["serviceAccountKey"])
    if not os.path.exists(key):
        sys.exit(f"no Play service account key at {key}.\n"
                 "Create one (Play Console → Setup → API access → service account → JSON key), save it there, "
                 "chmod 600, and invite the account in Play Console. See README → 'Play Console access'.")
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
    if a.game:  # games are app-only: no web version
        app["platforms"] = ["android"]
        app["web"]["appProject"] = app["web"]["appUrl"] = ""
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
  6. ./tvc play {slug} check            once the app exists in Play Console""" + ("" if a.game else f"""
  7. Web (non-game default): follow docs/adr/001-flutter-web-apps.md; appUrl {app['web']['appUrl']}
     is pre-filled, keep it only once the domain is live. Games: re-run with --game."""))
    if not a.no_repo:
        create_app_repo(slug, pkg, a.owner, a.repo_dir, a.game)


def create_app_repo(slug, pkg, owner, repo_dir, game=False):
    """Private app repo from templates/app-repo: CI + release workflows, pushed to GitHub."""
    if not shutil.which("gh"):
        print("\ngh not installed: skipped the app repo. Copy templates/app-repo by hand.")
        return
    owner = owner or subprocess.run(["gh", "api", "user", "--jq", ".login"], capture_output=True, text=True).stdout.strip()
    if not owner:
        print("\ngh is not logged in: skipped the app repo. Run `gh auth login`, then re-run with a fresh slug or create it by hand.")
        return
    d = Path(os.path.expanduser(repo_dir or "~/Projects")) / slug
    if d.exists():
        print(f"\n{d} already exists: skipped the app repo.")
        return
    shutil.copytree(ROOT / "templates" / "app-repo", d)
    if game:  # games are app-only: no web deploy workflow
        (d / ".github" / "workflows" / "web.yml").unlink(missing_ok=True)
    for f in d.rglob("*"):
        if f.is_file():
            f.write_text(f.read_text().replace("OWNER/tvc-core", f"{owner}/tvc-core")
                         .replace("in.co.thevibecoder.PACKAGE", pkg))
    sh = lambda *c: run(c, cwd=d, check=True)
    sh("git", "init", "-q", "-b", "main")
    sh("git", "add", "-A")
    who = []  # reuse this repo's git identity; a fresh repo has none
    for k in ("user.name", "user.email"):
        v = subprocess.run(["git", "-C", str(ROOT), "config", k], capture_output=True, text=True).stdout.strip()
        who += ["-c", f"{k}={v}"]
    sh("git", *who, "commit", "-qm", "App repo from tvc-core template")
    sh("gh", "repo", "create", f"{owner}/{slug}", "--private", "--source", ".", "--push")
    print(f"""
app repo: https://github.com/{owner}/{slug}  (private, local {d})
  - put the Flutter project in app/; CI and release workflows are already in .github/workflows
  - non-games: .github/workflows/web.yml deploys web (PR = preview, main = prod): set working-directory and the
    <slug>-web Vercel project id (create the project first); repo secret VERCEL_TOKEN (owner adds it)
  - add the tvc_core dependency (git url https://github.com/{owner}/tvc-core.git, path packages/tvc_core, ref v0.1.0)
  - secrets: ./tvc keys gh-secrets {slug} --repo {owner}/{slug} --with-play-key
    and TVC_CORE_TOKEN (fine-grained PAT, contents:read on {owner}/tvc-core): CI cannot fetch tvc_core without it""")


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

KEYSTORE_NAMES = ("upload-keystore.p12", "upload-keystore.jks", "upload-keystore.keystore")


def keys_dir(slug: str) -> Path:
    return Path(tvc_path(shared()["android"]["keysDir"])) / slug


def keystore_path(slug: str) -> Path:
    """The app's upload keystore: generated ones are .p12, imported ones keep their format."""
    d = keys_dir(slug)
    return next((d / n for n in KEYSTORE_NAMES if (d / n).exists()), d / KEYSTORE_NAMES[0])


def key_alias(app: dict) -> str:
    return app.get("signing", {}).get("keyAlias") or KEY_ALIAS


def keychain_service() -> str:
    return shared()["android"]["keychainService"]


def keychain_get(slug: str, which: str = "store") -> str:
    """Store password lives under account '<slug>'; a differing key password under '<slug>:key'."""
    def find(account):
        if not shutil.which("security"):
            f = secret_file(account)
            return f.read_text().strip() if f.exists() else None
        r = subprocess.run(["security", "find-generic-password", "-s", keychain_service(), "-a", account, "-w"],
                           capture_output=True, text=True)
        return r.stdout.strip() if r.returncode == 0 else None
    pw = (find(f"{slug}:key") if which == "key" else None) or find(slug)
    if pw is None:
        sys.exit(f"no keystore password in Keychain for '{slug}' (service {keychain_service()})")
    return pw


def secret_file(account: str) -> Path:
    # shortcut: off macOS the password is a 0600 file next to the keystores, not an OS keyring;
    # switch to secret-tool/libsecret if this machine ever has other users.
    return Path(tvc_path(shared()["android"]["keysDir"])) / ".passwords" / account.replace(":", "__")


def keychain_set(account: str, password: str) -> None:
    if not shutil.which("security"):
        f = secret_file(account)
        f.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        f.touch(mode=0o600)
        f.write_text(password)
        return
    # -U updates an existing item. The password is briefly visible in this process's argv;
    # acceptable on a single-user Mac, and keytool itself only ever receives it via env.
    subprocess.run(["security", "add-generic-password", "-U", "-s", keychain_service(), "-a", account,
                    "-l", f"TVC upload key: {account}", "-w", password], check=True)


def keytool_env(slug: str) -> dict:
    return {**os.environ, "TVC_STOREPASS": keychain_get(slug)}


def fingerprints(slug: str, alias: str) -> dict:
    out = subprocess.run(["keytool", "-list", "-v", "-keystore", keystore_path(slug), "-alias", alias,
                          "-storepass:env", "TVC_STOREPASS"], capture_output=True, text=True,
                         env=keytool_env(slug), check=True).stdout
    fp = {}
    for algo, field in (("SHA1", "uploadKeySha1"), ("SHA256", "uploadKeySha256")):
        m = re.search(rf"^\s*{algo}:\s*([0-9A-F:]+)\s*$", out, re.M)
        if m:
            fp[field] = m.group(1)
    return fp


def refuse_existing(slug: str) -> None:
    ks = keystore_path(slug)
    if ks.exists():
        sys.exit(f"{ks} already exists. An upload key is for life — losing or replacing it needs a "
                 "Play Console upload-key reset. Refusing to overwrite.")


def cmd_keys_gen(a):
    app = load_app(a.slug)
    refuse_existing(a.slug)
    if app.get("signing", {}).get("uploadKeySha256"):
        sys.exit(f"{a.slug} already has an upload key on record. If it was made elsewhere, use "
                 f"`./tvc keys import {a.slug} --props <android>/key.properties` instead.")
    ks = keys_dir(a.slug) / KEYSTORE_NAMES[0]
    ks.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(ks.parent, 0o700)
    password = secrets.token_urlsafe(24)
    keychain_set(a.slug, password)
    run(["keytool", "-genkeypair", "-keystore", ks, "-storetype", "PKCS12", "-alias", KEY_ALIAS,
         "-keyalg", "RSA", "-keysize", "4096", "-validity", "10000", "-dname", shared()["android"]["certDname"],
         "-storepass:env", "TVC_STOREPASS", "-keypass:env", "TVC_STOREPASS"],
        env={**os.environ, "TVC_STOREPASS": password}, check=True, capture_output=True)
    os.chmod(ks, 0o600)
    app.setdefault("signing", {}).update(fingerprints(a.slug, KEY_ALIAS), keyAlias=KEY_ALIAS,
                                         createdAt=dt.date.today().isoformat())
    save_app(app)
    print_key_summary(app, ks)


def parse_props(path: Path) -> dict:
    props = {}
    for line in path.read_text().splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            k, v = line.split("=", 1)
            props[k.strip()] = v.strip()
    return props


def resolve_store_file(props_path: Path, store_file: str) -> Path:
    p = Path(store_file).expanduser()
    if p.is_absolute():
        return p
    # Gradle resolves storeFile relative to android/app, where file() is called.
    for base in (props_path.parent / "app", props_path.parent):
        if (base / p).exists():
            return (base / p).resolve()
    return (props_path.parent / "app" / p).resolve()


def cmd_keys_import(a):
    """Bring an existing upload key (already registered with Play) under tvc management."""
    app = load_app(a.slug)
    refuse_existing(a.slug)
    props_path = Path(a.props).expanduser().resolve()
    props = parse_props(props_path)
    missing = {"storePassword", "keyAlias", "storeFile"} - props.keys()
    if missing:
        sys.exit(f"{props_path} is missing {', '.join(sorted(missing))}")
    src = Path(a.keystore).expanduser() if a.keystore else resolve_store_file(props_path, props["storeFile"])
    if not src.exists():
        sys.exit(f"keystore not found: {src} (pass --keystore)")
    ext = src.suffix.lower() if src.suffix.lower() in (".jks", ".keystore", ".p12") else ".jks"
    dest = keys_dir(a.slug) / f"upload-keystore{ext}"
    dest.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(dest.parent, 0o700)
    shutil.copy2(src, dest)
    os.chmod(dest, 0o600)
    keychain_set(a.slug, props["storePassword"])
    if props.get("keyPassword") and props["keyPassword"] != props["storePassword"]:
        keychain_set(f"{a.slug}:key", props["keyPassword"])
    try:
        fp = fingerprints(a.slug, props["keyAlias"])
    except subprocess.CalledProcessError:
        dest.unlink()
        sys.exit("keytool could not open the keystore with those credentials; nothing imported")
    signing = app.setdefault("signing", {})
    if signing.get("uploadKeySha256") and signing["uploadKeySha256"] != fp.get("uploadKeySha256"):
        dest.unlink()
        sys.exit("this keystore's fingerprint differs from the one on record; refusing to import")
    signing.update(fp, keyAlias=props["keyAlias"])
    signing.setdefault("createdAt", dt.date.fromtimestamp(src.stat().st_mtime).isoformat())
    save_app(app)
    print(f"imported {src} → {dest}\n(original left in place; remove it once your backup includes {dest.parent})")
    print_key_summary(app, dest)


def print_key_summary(app: dict, ks: Path) -> None:
    s = app["slug"]
    print(f"""keystore  {ks}
alias     {key_alias(app)}
password  {'macOS Keychain' if shutil.which('security') else 'file ' + str(secret_file(s)) + ' ·'} service '{keychain_service()}', account '{s}'
SHA-1     {app['signing'].get('uploadKeySha1')}
SHA-256   {app['signing'].get('uploadKeySha256')}

BACK UP {ks.parent} (encrypted drive / password manager). Fingerprints are in apps/{s}/app.json.
Wire the Android build:  ./tvc keys props {s} <path/to/android>""")


def cmd_keys_show(a):
    app = load_app(a.slug)
    ks = keystore_path(a.slug)
    print(f"keystore      {ks} {'(present)' if ks.exists() else '(MISSING)'}")
    for k in ("keyAlias", "uploadKeySha1", "uploadKeySha256", "appSigningKeySha256", "createdAt"):
        print(f"{k:<20}{app.get('signing', {}).get(k, '—')}")


def cmd_keys_props(a):
    app = load_app(a.slug)
    android = Path(a.android_dir).expanduser().resolve()
    if not android.is_dir():
        sys.exit(f"{android} is not a directory")
    out = android / "key.properties"
    out.write_text(f"storePassword={keychain_get(a.slug)}\nkeyPassword={keychain_get(a.slug, 'key')}\n"
                   f"keyAlias={key_alias(app)}\nstoreFile={keystore_path(a.slug)}\n")
    os.chmod(out, 0o600)
    print(f"wrote {out} (contains the password — make sure key.properties is in that repo's .gitignore)")
    rc = subprocess.run(["git", "-C", str(android), "check-ignore", "-q", str(out)],
                        stderr=subprocess.DEVNULL).returncode
    if rc == 128:
        print("note: not a git repo yet — keep key.properties in .gitignore when you init one")
    elif rc != 0:
        print("WARNING: key.properties is NOT git-ignored in that repo. Add it before committing.")


def cmd_keys_backup(a):
    """Encrypted archive of every keystore plus its Keychain passwords (restorable without this Mac)."""
    import getpass
    import tarfile
    root = Path(tvc_path(shared()["android"]["keysDir"]))
    slugs = sorted(d.name for d in root.iterdir() if d.is_dir() and not d.name.startswith(".")) if root.exists() else []
    if not slugs:
        sys.exit(f"no keystores under {root}")
    passphrase = getpass.getpass("backup passphrase (store it in your password manager): ")
    if len(passphrase) < 12 or passphrase != getpass.getpass("repeat passphrase: "):
        sys.exit("passphrases differ or are shorter than 12 characters")
    secrets_doc = {s: {"storePassword": keychain_get(s), "keyPassword": keychain_get(s, "key"),
                       "keyAlias": key_alias(load_app(s)) if (app_dir(s) / "app.json").exists() else KEY_ALIAS}
                   for s in slugs}
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        tar.add(root, arcname="keys")
        data = json.dumps(secrets_doc, indent=2).encode()
        info = tarfile.TarInfo("passwords.json")
        info.size = len(data)
        tar.addfile(info, io.BytesIO(data))
    out = Path(a.out or f"~/Desktop/tvc-keys-{dt.date.today().isoformat()}.tar.gz.enc").expanduser()
    subprocess.run(["openssl", "enc", "-aes-256-cbc", "-salt", "-pbkdf2", "-iter", "600000",
                    "-out", str(out), "-pass", "env:TVC_BACKUP_PASS"],
                   input=buf.getvalue(), env={**os.environ, "TVC_BACKUP_PASS": passphrase}, check=True)
    os.chmod(out, 0o600)
    print(f"""wrote {out} ({len(slugs)} app keys: {', '.join(slugs)})
Copy it somewhere off this Mac (iCloud Drive, USB drive). Restore with:
  openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -in {out.name} | tar xz""")


def cmd_keys_app_signing(a):
    app = load_app(a.slug)
    sha = a.sha256.strip().upper()
    if not re.fullmatch(r"([0-9A-F]{2}:){31}[0-9A-F]{2}", sha):
        sys.exit("expected SHA-256 like AB:CD:…  (Play Console → Test and release → App integrity → App signing)")
    app.setdefault("signing", {})["appSigningKeySha256"] = sha
    if a.sha1:
        sha1 = a.sha1.strip().upper()
        if not re.fullmatch(r"([0-9A-F]{2}:){19}[0-9A-F]{2}", sha1):
            sys.exit("expected SHA-1 like AB:CD:…")
        app["signing"]["appSigningKeySha1"] = sha1
    save_app(app)
    print(f"recorded app signing key for {a.slug}; assetlinks.json updates on next deploy")


def cmd_keys_pem(a):
    app = load_app(a.slug)
    out = Path(a.out or f"{a.slug}-upload-cert.pem")
    run(["keytool", "-export", "-rfc", "-keystore", keystore_path(a.slug), "-alias", key_alias(app),
         "-file", out, "-storepass:env", "TVC_STOREPASS"], env=keytool_env(a.slug), check=True)
    print(f"wrote public certificate {out} (for Play upload-key reset requests; not secret)")


def cmd_keys_gh_secrets(a):
    app = load_app(a.slug)
    if not shutil.which("gh"):
        sys.exit("gh CLI not found (brew install gh && gh auth login)")
    values = {
        "ANDROID_KEYSTORE_B64": base64.b64encode(keystore_path(a.slug).read_bytes()).decode(),
        "ANDROID_KEYSTORE_PASSWORD": keychain_get(a.slug),
        "ANDROID_KEY_PASSWORD": keychain_get(a.slug, "key"),
        "ANDROID_KEY_ALIAS": key_alias(app),
    }
    if a.with_play_key:
        values["PLAY_SERVICE_ACCOUNT_JSON"] = Path(service_key()).read_text()
    print(f"setting {', '.join(values)} on GitHub repo {a.repo}")
    for name, value in values.items():
        subprocess.run(["gh", "secret", "set", name, "--repo", a.repo], input=value, text=True, check=True)
    print("done. Use .github/workflows/android-release.yml from this repo (see README).")


def cmd_secrets(a):
    """Print (never run) the `gh secret set` commands for an app's 5 Actions secrets; no values are echoed."""
    load_app(a.slug)
    ks, sa = keystore_path(a.slug), service_key_path()
    pw = secret_file(a.slug)
    print(f"# run these yourself; values come from files/keychain, none are printed here\n"
          f"# keystore  {ks} {'(present)' if ks.exists() else '(MISSING: ./tvc keys gen/import)'}\n"
          f"# play key  {sa} {'(present)' if os.path.exists(sa) else '(MISSING)'}")
    repo = a.repo or "<owner>/<app-repo>"
    pwsrc = f'"$(cat {pw})"' if not shutil.which("security") else \
        f'"$(security find-generic-password -s {keychain_service()} -a {a.slug} -w)"'
    for name, src in (("ANDROID_KEYSTORE_B64", f"base64 -w0 {ks} | gh secret set ANDROID_KEYSTORE_B64 --repo {repo}"),
                      ("ANDROID_KEYSTORE_PASSWORD", f"printf %s {pwsrc} | gh secret set ANDROID_KEYSTORE_PASSWORD --repo {repo}"),
                      ("ANDROID_KEY_ALIAS", f"printf %s {key_alias(load_app(a.slug))} | gh secret set ANDROID_KEY_ALIAS --repo {repo}"),
                      ("ANDROID_KEY_PASSWORD", f"printf %s {pwsrc} | gh secret set ANDROID_KEY_PASSWORD --repo {repo}   # only if it differs; else omit"),
                      ("PLAY_SERVICE_ACCOUNT_JSON", f"gh secret set PLAY_SERVICE_ACCOUNT_JSON --repo {repo} < {sa}")):
        print(src)


def service_key_path() -> str:
    return os.environ.get("PLAY_SERVICE_ACCOUNT_JSON") or tvc_path(shared()["playConsole"]["serviceAccountKey"])


# --- Firebase / Play signing certs --------------------------------------------------
# All dry runs unless --apply; idempotent; never delete, never touch billing.

def cmd_play_shas(a):
    app = load_app(a.slug)
    key = service_key_path()
    if not os.path.exists(key):
        sys.exit("needs PLAY_SERVICE_ACCOUNT_JSON (or ~/.tvc/play-service-account.json): the Play service account "
                 "from TVCA-5 (README → 'Play Console access'). Until then record the cert by hand: "
                 f"./tvc keys app-signing {a.slug} <SHA-256>")
    try:
        got = firebase.play_app_signing(play, key, app["packageName"])
    except (firebase.FirebaseError, play.PlayError) as e:
        sys.exit(f"play shas: {e}")
    sg = app.get("signing", {})
    print(f"{a.slug}: Play app-signing cert (from versionCode {got['versionCode']})")
    for label, field, val in (("SHA-1", "appSigningKeySha1", got.get("sha1")), ("SHA-256", "appSigningKeySha256", got.get("sha256"))):
        new = firebase.colon(val) if val else None
        state = "unchanged" if sg.get(field) == new else ("recorded" if not sg.get(field) else f"DIFFERS from recorded {sg[field]}")
        print(f"  {label}: {new or '(not available)'}  [{state}]")
    if not a.apply:
        print("dry run: pass --apply to record these in apps/%s/app.json (signing.appSigningKeySha1/Sha256)" % a.slug)
        return
    for field, val in (("appSigningKeySha1", got.get("sha1")), ("appSigningKeySha256", got.get("sha256"))):
        if val:
            app.setdefault("signing", {})[field] = firebase.colon(val)
    save_app(app)
    print("recorded")


def fb_target(a):
    app = load_app(a.slug)
    try:
        api = firebase.Api()
        return app, api, firebase.android_app(api, app)
    except firebase.FirebaseError as e:
        sys.exit(f"firebase: {e}")


def cmd_firebase_add_shas(a):
    app, api, info = fb_target(a)
    have = {c["shaHash"] for c in api.call("GET", f"{firebase.FIREBASE}/{info['name']}/sha").get("certificates", [])}
    todo = []
    print(f"{a.slug}: Firebase project {firebase.project_id(app)}, Android app {info['appId']}")
    for label, h in firebase.known_shas(app).items():
        present = h in have
        print(f"  {'✓ present' if present else '+ missing':<10} {label}: {firebase.colon(h)}")
        if not present:
            todo.append(h)
    for want in ("Play app-signing SHA-1", "Play app-signing SHA-256"):
        if want not in firebase.known_shas(app):
            print(f"  ! {want} not recorded: run `./tvc play shas {a.slug} --apply` (needs the Play service account)")
    if not todo:
        print("nothing to add")
        return
    if not a.apply:
        print(f"dry run: {len(todo)} to add; pass --apply")
        return
    for h in todo:
        try:
            api.call("POST", f"{firebase.FIREBASE}/{info['name']}/sha", {"shaHash": h, "certType": firebase.cert_type(h)})
        except firebase.FirebaseError as e:
            if "409" not in str(e):  # already exists
                sys.exit(f"firebase: {e}")
        print(f"  added {firebase.colon(h)}")


def cmd_firebase_sync_config(a):
    app, api, info = fb_target(a)
    cfg = api.call("GET", f"{firebase.FIREBASE}/{info['name']}/config")
    content = base64.b64decode(cfg["configFileContents"])
    if a.out:
        dest = Path(a.out).expanduser()
    else:
        repo = Path(a.repo_dir).expanduser() if a.repo_dir else Path(tvc_path("~/Projects")) / Path(app["repo"]).stem if app.get("repo") else None
        dest = (repo and firebase.find_google_services(repo)) or None
        if not dest:
            sys.exit(f"no google-services.json found under {repo}; pass --out <path> (usually <app>/android/app/google-services.json)")
    cur = dest.read_bytes() if dest.exists() else None
    state = "new file" if cur is None else ("identical" if json.loads(cur) == json.loads(content) else "differs")
    print(f"{a.slug}: google-services.json → {dest} [{state}]")
    if state == "identical":
        return
    if not a.apply:
        print("dry run: pass --apply to write")
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(content)
    print("written")


def cmd_firebase_auth_google(a):
    app, api, info = fb_target(a)
    pid = firebase.project_id(app)
    cur = firebase.google_provider(api, pid)
    if cur and cur.get("enabled"):
        print(f"{a.slug}: Google sign-in already enabled in {pid} (web client {cur.get('clientId')}); nothing to do")
        return
    client = a.client_id or os.environ.get("TVC_GOOGLE_WEB_CLIENT_ID") or firebase.web_client_id(api, info)
    secret = os.environ.get("TVC_GOOGLE_WEB_CLIENT_SECRET")
    print(f"{a.slug}: Google sign-in is NOT enabled in {pid}")
    print(f"  provider public name {app['name']!r}, support email {a.support_email or '(owner account, set in console consent)'}")
    print(f"  web OAuth client: {client or 'none found'}; secret: {'from TVC_GOOGLE_WEB_CLIENT_SECRET' if secret else 'not provided'}")
    if not (client and secret):
        sys.exit("cannot enable from the CLI without a web OAuth client id + secret. Create the client once "
                 "(Firebase console → Authentication → Sign-in method → Google → Enable, which auto-creates 'Web client "
                 "(auto created by Google Service)'), or export TVC_GOOGLE_WEB_CLIENT_ID/SECRET and re-run with --apply.")
    if not a.apply:
        print("dry run: pass --apply to enable the provider")
        return
    try:
        firebase.enable_google(api, pid, client, secret)
    except firebase.FirebaseError as e:
        sys.exit(f"firebase: {e}")
    print("enabled; run `./tvc firebase sync-config %s --apply` to refresh google-services.json" % a.slug)


# --- Play Console -----------------------------------------------------------

def play_cmd(app: dict, *args):
    return [sys.executable, PLAY_PY, "--key", service_key(), "--package", app["packageName"], *args]


def cmd_play(a):
    if a.args[:1] == ["shas"]:  # `tvc play <slug> shas [--apply]`
        return cmd_play_shas(argparse.Namespace(slug=a.slug, apply="--apply" in a.args))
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


def cmd_share(a):
    """Upload an AAB to Play internal app sharing and record the install link (no review)."""
    app = load_app(a.slug)
    url = (f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/"
           f"internalappsharing/{app['packageName']}/artifacts/bundle?uploadType=media")
    token = play.access_token(service_key())
    req = urllib.request.Request(url, data=Path(a.aab).read_bytes(), method="POST", headers={
        "Authorization": f"Bearer {token}", "Content-Type": "application/octet-stream"})
    try:
        with urllib.request.urlopen(req, timeout=900) as r:
            link = json.load(r)["downloadUrl"]
    except urllib.error.HTTPError as e:
        sys.exit(f"upload failed: {e.code} {e.read().decode()[:300]}")
    app["quickInstallUrl"] = link
    save_app(app)
    print(f"{link}\nrecorded as quickInstallUrl in apps/{a.slug}/app.json — commit and push to publish it")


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


# --- adopt existing projects ------------------------------------------------

ACRONYMS = {"kyc", "ai", "ar", "vr", "ui", "id", "gps", "pdf", "qr", "sms", "otp", "upi", "tv", "io"}

# pubspec dependency → (privacy flags, third-party catalog ids, data collected)
SDK_HINTS = {
    "firebase_auth": ({"accounts"}, ["firebase-auth"], [("Email address", "Account sign-in")]),
    "google_sign_in": ({"accounts"}, ["google-sign-in"], [("Name and email address", "Account sign-in")]),
    "supabase_flutter": ({"accounts"}, ["supabase"], [("Email address", "Account sign-in")]),
    "firebase_analytics": ({"analytics"}, ["firebase-analytics"], []),
    "firebase_crashlytics": ({"crashReporting"}, ["firebase-crashlytics"], []),
    "sentry_flutter": ({"crashReporting"}, ["sentry"], []),
    "google_mobile_ads": ({"ads"}, ["admob"], [("Device or other IDs", "Advertising")]),
    "in_app_purchase": ({"purchases"}, ["google-play-billing"], [("Purchase history", "Purchases")]),
    "purchases_flutter": ({"purchases"}, ["revenuecat", "google-play-billing"], [("Purchase history", "Purchases")]),
    "firebase_messaging": (set(), ["firebase-cloud-messaging"], [("Device or other IDs", "Push notifications")]),
    "firebase_storage": (set(), ["firebase-storage"], [("Photos and files you upload", "App functionality")]),
    "cloud_firestore": (set(), ["firebase-firestore"], [("App content you create", "App functionality")]),
    "google_mlkit_subject_segmentation": (set(), ["google-ml-kit"], []),
}


def kebab(s: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def title_case(slug: str) -> str:
    return " ".join(w.upper() if w in ACRONYMS else w.capitalize() for w in slug.split("-"))


def git_remote(project: Path) -> str:
    cfg = project / ".git" / "config"
    if not cfg.exists():
        return ""
    m = re.search(r'\[remote "origin"\][^\[]*?url\s*=\s*(\S+)', cfg.read_text(), re.S)
    return m.group(1) if m else ""


def cmd_import(a):
    project = Path(a.project).expanduser().resolve()
    pub = project / "pubspec.yaml"
    gradle = next((g for g in (project / "android/app/build.gradle.kts", project / "android/app/build.gradle")
                   if g.exists()), None)
    if not pub.exists() or not gradle:
        sys.exit(f"{project} needs pubspec.yaml and android/app/build.gradle(.kts)")
    pubtext, gtext = pub.read_text(), gradle.read_text()
    m = re.search(r'applicationId\s*=?\s*"([^"]+)"', gtext)
    if not m:
        sys.exit(f"no applicationId in {gradle}")
    pkg = m.group(1)
    slug = a.slug or kebab(project.name)
    if not SLUG_RE.match(slug):
        sys.exit(f"bad slug '{slug}'; pass --slug")
    if app_dir(slug).exists():
        sys.exit(f"apps/{slug} already exists")
    taken = {load_app(s)["packageName"]: s for s in all_slugs()}
    if pkg in taken:
        sys.exit(f"package {pkg} already registered as {taken[pkg]}")
    desc = (re.search(r"^description:\s*(.+)$", pubtext, re.M) or [None, ""])[1].strip().strip("'\"")
    if desc.startswith("A new Flutter"):
        desc = ""
    name = a.name or (desc.split(" — ")[0] if " — " in desc else title_case(slug))
    deps = set(re.findall(r"^\s{2}([a-z0-9_]+):", pubtext, re.M))

    shutil.copytree(APPS / "_template", app_dir(slug))
    for f in app_dir(slug).rglob("*"):
        if f.is_file():
            f.write_text(f.read_text().replace("__SLUG__", slug).replace("__NAME__", name).replace("__PACKAGE__", pkg))
    app = load_app(slug)
    app["description"] = desc.split(" — ", 1)[1].rstrip(".").capitalize() + "." if " — " in desc else desc
    app["repo"] = git_remote(project)
    app["localPath"] = str(project)
    privacy = app["privacy"]
    tps, data = [], []
    for dep, (flags, ids, collected) in SDK_HINTS.items():
        if dep in deps:
            for fl in flags:
                privacy[fl] = True
            tps += [i for i in ids if i not in tps]
            data += [c for c in collected if c not in data]
    privacy["thirdParties"] = tps
    privacy["dataCollected"] = [{"type": t, "purpose": p, "shared": False, "optional": False} for t, p in data]
    save_app(app)

    icon = next((p for p in (project / "assets/icon/icon.png",
                             project / "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png") if p.exists()), None)
    if icon:
        shutil.copy2(icon, app_dir(slug) / "icon.png")
    warnings = []
    if pkg.startswith("com.example"):
        warnings.append(f"applicationId {pkg} is rejected by Google Play — change it before the first upload "
                        f"(suggested: {shared()['android']['packagePrefix']}.{slug.replace('-', '')})")
    if re.search(r'release\s*\{[^}]*getByName\("debug"\)', gtext, re.S):
        warnings.append("release build is signed with the debug key — run ./tvc keys gen, then keys props")
    if list(project.glob("android/*.jks")) or list(project.glob("android/app/*.jks")):
        warnings.append("a .jks keystore sits inside the project — make sure *.jks is git-ignored")
    print(f"imported {project.name} → apps/{slug}  ({name}, {pkg})")
    print(f"  detected SDKs: {', '.join(sorted(d for d in deps if d in SDK_HINTS)) or 'none'}")
    print(f"  privacy draft: {', '.join(k for k in ('accounts', 'ads', 'analytics', 'crashReporting', 'purchases') if privacy[k]) or 'no personal data'} — REVIEW apps/{slug}/app.json")
    print(f"  icon: {icon.relative_to(project) if icon else 'none found'}")
    for w in warnings:
        print(f"  ! {w}")


def play_json(app: dict, *args) -> dict:
    r = subprocess.run(play_cmd(app, *args), capture_output=True, text=True)
    if r.returncode:
        raise play.PlayError(r.stderr.strip() or r.stdout.strip())
    return json.loads(r.stdout)


def cmd_listing_pull(a):
    app = load_app(a.slug)
    data = play_json(app, "listing-get", "--lang", a.lang)
    d = app_dir(a.slug) / "listing" / a.lang
    d.mkdir(parents=True, exist_ok=True)
    for field, fname in (("title", "title.txt"), ("shortDescription", "short.txt"), ("fullDescription", "full.txt")):
        (d / fname).write_text((data.get(field) or "").strip() + "\n")
    if not app.get("tagline") and data.get("shortDescription"):
        app["tagline"] = data["shortDescription"][:80]
    if data.get("fullDescription") and len(app.get("description", "")) < 40:
        app["description"] = data["fullDescription"].strip()
    save_app(app)
    print(f"pulled {a.lang} listing → apps/{a.slug}/listing/{a.lang}/")


TRACK_STATUS = [("production", "production"), ("beta", "open"), ("alpha", "closed"), ("internal", "internal")]


def cmd_sync(a):
    """Mirror Play track state into the registry: status + release history."""
    for slug in a.slugs or all_slugs():
        app = load_app(slug)
        try:
            tracks = {t["track"]: t.get("releases", []) for t in play_json(app, "tracks").get("tracks", [])}
        except play.PlayError as e:
            print(f"{slug}: skipped ({str(e).splitlines()[0][:120]})")
            continue
        live = lambda rels: [r for r in rels if r.get("status") in ("completed", "inProgress")]  # noqa: E731
        status = next((st for tr, st in TRACK_STATUS if live(tracks.get(tr, []))), None)
        if status is None and any(live(r) for t, r in tracks.items() if t not in dict(TRACK_STATUS)):
            status = "closed"  # custom closed-testing tracks
        if status and app["status"] not in ("suspended", "archived"):
            app["status"] = status
            save_app(app)
        f = app_dir(slug) / "releases.json"
        history = load_json(f) if f.exists() else []
        seen = {(h["track"], h["versionCode"], h["status"]) for h in history}
        now = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
        added = 0
        for track, rels in tracks.items():
            for r in rels:
                for vc in r.get("versionCodes", []):
                    key = (track, str(vc), r.get("status", ""))
                    if key not in seen:
                        notes = next((n["text"] for n in r.get("releaseNotes", [])), "")
                        history.append({"at": now, "track": track, "versionCode": str(vc),
                                        "status": r.get("status", ""), "notes": notes or r.get("name", "")})
                        seen.add(key)
                        added += 1
        if added:
            save_json(f, history)
        print(f"{slug}: status {app['status']}, {added} new release record(s)")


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
    sys.exit("the site lives in its own repo (pankajganhotra/tvc-site); push there, or push a registry change here and the deploy hook rebuilds it")


def cmd_domains(a):
    """Attach <slug>.<domain> to a Vercel project (the app's own web project, or this site)."""
    app = load_app(a.slug)
    domain = shared()["developer"]["domain"]
    host = f"{a.slug}.{domain}"
    project = a.project or app.get("web", {}).get("vercelProject") or "tvc-site"
    rc = run(["vercel", "domains", "add", host, project], cwd=ROOT).returncode
    if rc == 0:
        web = app.setdefault("web", {})
        if project == "tvc-site":
            web["subdomain"] = True
        else:
            web["vercelProject"] = project
            web["url"] = web.get("url") or f"https://{host}"
        save_app(app)
        print(f"{host} → {project}; recorded in apps/{a.slug}/app.json")
    sys.exit(rc)


# --- free assets ------------------------------------------------------------

ASSET_HOME = Path(tvc_path("~/.tvc/assets"))
ASSET_UA = {"User-Agent": "thevibecoder-co-in/1.0 (+https://www.thevibecoder.co.in)"}
CREDITS_BEGIN, CREDITS_END = "<!-- tvc:assets begin -->", "<!-- tvc:assets end -->"


def asset_catalog() -> dict:
    return load_json(ROOT / "shared" / "assets.json")


def find_pack(pid: str) -> dict:
    if pid.startswith("polyhaven:"):
        base = next(p for p in asset_catalog()["packs"] if p["id"] == "polyhaven")
        asset = pid.split(":", 1)[1]
        return {**base, "id": f"polyhaven-{asset}", "asset": asset,
                "url": f"https://polyhaven.com/a/{asset}", "name": asset}
    for p in asset_catalog()["packs"]:
        if p["id"] == pid:
            return p
    sys.exit(f"unknown asset pack '{pid}'. See ./tvc assets list")


def pack_url(p: dict) -> str:
    return p.get("url") or f"https://kenney.nl/assets/{p['slug']}"


def http_get(url: str) -> bytes:
    req = urllib.request.Request(url, headers=ASSET_UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def extract_zip(data: bytes, dest: Path) -> int:
    import zipfile
    n = 0
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for m in z.infolist():
            target = (dest / m.filename).resolve()
            if not str(target).startswith(str(dest.resolve()) + os.sep) or m.is_dir():
                continue  # skip directories and anything escaping dest
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(z.read(m))
            n += 1
    return n


def write_source(dest: Path, p: dict, url: str) -> None:
    save_json(dest / ".tvc-source.json", {
        "id": p["id"], "name": p.get("name") or p["id"], "author": p["author"], "license": p["license"],
        "page": pack_url(p), "download": url, "fetched": dt.date.today().isoformat()})


def fetch_kenney(p: dict, dest: Path) -> None:
    page = http_get(pack_url(p)).decode("utf-8", "replace")
    m = re.search(r"https://kenney\.nl/media/pages/assets/[^\"' ]+\.zip", page)
    if not m:
        sys.exit(f"no zip link on {pack_url(p)} (page layout changed?)")
    title = re.search(r"<title>([^<&]+)", page)
    p = {**p, "name": title.group(1).strip() if title else p["id"]}
    n = extract_zip(http_get(m.group(0)), dest)
    write_source(dest, p, m.group(0))
    print(f"{p['id']}: {n} files → {dest}")


def fetch_polyhaven(p: dict, dest: Path, res: str) -> None:
    api = "https://api.polyhaven.com"
    info = json.loads(http_get(f"{api}/info/{p['asset']}"))
    files = json.loads(http_get(f"{api}/files/{p['asset']}"))
    kind = {0: "hdri", 1: "texture", 2: "model"}.get(info.get("type"))
    wanted = []  # (url, relative path)
    if kind == "hdri":
        f = files["hdri"][res]["hdr"]
        wanted.append((f["url"], Path(f["url"]).name))
    elif kind == "model":
        f = files["gltf"][res]["gltf"]
        wanted.append((f["url"], Path(f["url"]).name))
        wanted += [(v["url"], k) for k, v in f.get("include", {}).items()]
    else:
        for comp, by_res in files.items():
            if comp in ("blend", "gltf", "mtlx") or res not in by_res:
                continue
            f = by_res[res].get("jpg") or by_res[res].get("png")
            if f:
                wanted.append((f["url"], Path(f["url"]).name))
    for url, rel in wanted:
        out = (dest / rel).resolve()
        if not str(out).startswith(str(dest.resolve()) + os.sep):
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(http_get(url))
    authors = ", ".join(info.get("authors", {})) or "Poly Haven"
    write_source(dest, {**p, "name": info.get("name", p["asset"]), "author": f"{authors} (Poly Haven)"},
                 f"{api}/files/{p['asset']}")
    print(f"{p['id']}: {kind} {res}, {len(wanted)} files → {dest}")


def fetch_pack(pid: str, res: str = "1k", force: bool = False) -> Path:
    p = find_pack(pid)
    dest = ASSET_HOME / p["id"]
    if (dest / ".tvc-source.json").exists() and not force:
        return dest
    if p["source"] == "manual":
        print(f"{p['id']} needs a manual download: {pack_url(p)}")
        print(f"then: ./tvc assets add-local {p['id']} <downloaded.zip>")
        subprocess.run(["open", pack_url(p)])
        sys.exit(1)
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)
    if p["source"] == "kenney":
        fetch_kenney(p, dest)
    elif p["source"] == "polyhaven":
        fetch_polyhaven(p, dest, res)
    return dest


def cmd_assets_list(a):
    for p in asset_catalog()["packs"]:
        if a.kind and p["kind"] != a.kind:
            continue
        if a.tag and a.tag not in p.get("tags", []):
            continue
        have = "✓" if (ASSET_HOME / p["id"] / ".tvc-source.json").exists() else "·"
        print(f"{have} {p['id']:<32} {p['kind']:<5} {p['license']:<6} {', '.join(p.get('tags', []))}")
    print(f"\n✓ = downloaded to {ASSET_HOME}")


def cmd_assets_fetch(a):
    for pid in a.ids:
        dest = fetch_pack(pid, a.res, a.force)
        print(f"{pid}: {dest}")


def cmd_assets_add_local(a):
    p = find_pack(a.id)
    dest = ASSET_HOME / p["id"]
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)
    n = extract_zip(Path(a.zip).read_bytes(), dest)
    write_source(dest, p, f"local:{Path(a.zip).name}")
    print(f"{p['id']}: {n} files → {dest}")


def update_credits(project: Path, entries: dict) -> Path:
    f = project / "CREDITS.md"
    text = f.read_text() if f.exists() else "# Credits\n\nThird-party assets used in this app.\n\n"
    if CREDITS_BEGIN not in text:
        text = text.rstrip() + f"\n\n{CREDITS_BEGIN}\n{CREDITS_END}\n"
    head, rest = text.split(CREDITS_BEGIN, 1)
    block, tail = rest.split(CREDITS_END, 1)
    lines = {re.search(r"`([^`]+)`", l).group(1): l for l in block.strip().splitlines() if "`" in l}
    lines.update(entries)
    body = "\n".join(lines[k] for k in sorted(lines))
    f.write_text(f"{head}{CREDITS_BEGIN}\n{body}\n{CREDITS_END}{tail}")
    return f


def cmd_assets_use(a):
    import fnmatch
    app = load_app(a.slug)
    project = Path(a.project or app.get("localPath") or "")
    if not project.is_dir():
        sys.exit(f"no local project for {a.slug}: set localPath in apps/{a.slug}/app.json or pass --project")
    src = fetch_pack(a.id, a.res)
    meta = load_json(src / ".tvc-source.json")
    dest = project / (a.to or f"assets/vendor/{meta['id']}")
    globs = a.glob or ["*"]
    n = 0
    for f in sorted(src.rglob("*")):
        rel = f.relative_to(src)
        if not f.is_file() or rel.name.startswith(".") or rel.name in ("Preview.png", "Sample.png"):
            continue
        is_license = re.match(r"(?i)licen[cs]e", rel.name)
        if not is_license and not any(fnmatch.fnmatch(str(rel), g) or fnmatch.fnmatch(rel.name, g) for g in globs):
            continue
        out = dest / (rel.name if is_license else rel)
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(f, out)
        n += 1
    lic = asset_catalog()["licenses"].get(meta["license"], {"name": meta["license"]})
    entry = (f"- `{meta['id']}` **{meta['name']}** by {meta['author']}, {lic['name']}. "
             f"{meta['page']} → `{dest.relative_to(project)}`")
    credits = update_credits(project, {meta["id"]: entry})
    print(f"{n} files → {dest}\ncredits → {credits}")
    if (project / "pubspec.yaml").exists():
        print(f"Flutter: add `- {dest.relative_to(project)}/` (and subfolders you use) under flutter: assets: in pubspec.yaml")


def cmd_doctor(a):
    ok = True
    for tool in ("keytool", "openssl", "security", "pnpm", "vercel", "gh"):
        path = shutil.which(tool)
        print(f"{'✓' if path else '✗'} {tool:<9} {path or 'not found'}")
        ok &= bool(path) or tool in ("gh", "security")  # no `security` off macOS: passwords go to files
    key = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON") or tvc_path(shared()["playConsole"]["serviceAccountKey"])
    if os.path.exists(key):
        mode = oct(os.stat(key).st_mode & 0o777)
        print(f"{'✓' if mode == '0o600' else '!'} play key  {key} ({mode}{'' if mode == '0o600' else ' — chmod 600'})")
    else:
        print(f"✗ play key  {key} missing: create a service-account JSON key, invite it in Play Console, "
              "chmod 600 (README → Play Console access). GitHub Actions reads the same JSON from the "
              "PLAY_SERVICE_ACCOUNT_JSON secret (`./tvc secrets <slug>` prints the commands)")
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
    s.add_argument("--game", action="store_true", help="game: Android only (default is Android + web, per ADR 001)")
    s.add_argument("--no-repo", action="store_true", help="skip creating the private GitHub app repo")
    s.add_argument("--owner", help="GitHub owner for the app repo (default: the gh login)")
    s.add_argument("--repo-dir", help="where to clone the app repo (default: ~/Projects)")
    s.set_defaults(fn=cmd_new)

    s = sub.add_parser("import", help="adopt an existing Flutter/Android project into the registry")
    s.add_argument("project", help="path to the app project")
    s.add_argument("--slug", help="default: kebab-case of the folder name")
    s.add_argument("--name", help="default: Title Case from pubspec description or slug")
    s.set_defaults(fn=cmd_import)

    s = sub.add_parser("sync", help="mirror Play track state into status + releases.json")
    s.add_argument("slugs", nargs="*")
    s.set_defaults(fn=cmd_sync)

    sub.add_parser("list", help="list apps").set_defaults(fn=cmd_list)
    sub.add_parser("check", help="validate registry + readiness").set_defaults(fn=cmd_check)

    k = sub.add_parser("keys", help="upload signing keys").add_subparsers(dest="keys_cmd", required=True)
    s = k.add_parser("gen", help="generate upload keystore (password → Keychain)")
    s.add_argument("slug")
    s.set_defaults(fn=cmd_keys_gen)
    s = k.add_parser("import", help="adopt an existing upload key (already used on Play) from key.properties")
    s.add_argument("slug")
    s.add_argument("--props", required=True, help="the app's android/key.properties")
    s.add_argument("--keystore", help="keystore path if storeFile in key.properties is wrong")
    s.set_defaults(fn=cmd_keys_import)
    s = k.add_parser("backup", help="encrypted archive of all keystores + their passwords")
    s.add_argument("--out", help="default: ~/Desktop/tvc-keys-<date>.tar.gz.enc")
    s.set_defaults(fn=cmd_keys_backup)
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
    s.add_argument("--sha1", help="also record the app-signing SHA-1 (for Firebase)")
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

    s = sub.add_parser("secrets", help="print gh secret set commands for an app's 5 Actions secrets (does not run them)")
    s.add_argument("slug")
    s.add_argument("--repo", help="owner/name of the app's repo")
    s.set_defaults(fn=cmd_secrets)

    fp = sub.add_parser("firebase", help="Firebase setup for an app (dry run unless --apply)").add_subparsers(dest="fb_cmd", required=True)
    s = fp.add_parser("auth-google", help="enable the Google sign-in provider (Spark, no billing)")
    s.add_argument("slug")
    s.add_argument("--client-id", help="web OAuth client id (default: from google-services.json); secret via $TVC_GOOGLE_WEB_CLIENT_SECRET")
    s.add_argument("--support-email")
    s.add_argument("--apply", action="store_true")
    s.set_defaults(fn=cmd_firebase_auth_google)
    s = fp.add_parser("add-shas", help="add debug + upload + Play app-signing SHAs to the Firebase Android app")
    s.add_argument("slug")
    s.add_argument("--apply", action="store_true")
    s.set_defaults(fn=cmd_firebase_add_shas)
    s = fp.add_parser("sync-config", help="pull google-services.json into the app repo")
    s.add_argument("slug")
    s.add_argument("--repo-dir")
    s.add_argument("--out")
    s.add_argument("--apply", action="store_true")
    s.set_defaults(fn=cmd_firebase_sync_config)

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
    s = lp.add_parser("pull", help="pull the Play listing into apps/<slug>/listing/<lang>/")
    s.add_argument("slug")
    s.add_argument("--lang", default="en-US")
    s.set_defaults(fn=cmd_listing_pull)
    s = lp.add_parser("push", help="push apps/<slug>/listing/<lang>/*.txt + contact details")
    s.add_argument("slug")
    s.add_argument("--lang", default="en-US")
    s.add_argument("--commit", action="store_true")
    s.set_defaults(fn=cmd_listing_push)

    s = sub.add_parser("share", help="internal app sharing: upload an AAB, get a no-review install link")
    s.add_argument("slug")
    s.add_argument("--aab", required=True)
    s.set_defaults(fn=cmd_share)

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

    s = sub.add_parser("deploy", help="(moved) the site is deployed from the tvc-site repo")
    s.add_argument("--prod", action="store_true")
    s.set_defaults(fn=cmd_deploy)

    s = sub.add_parser("domains", help="attach <slug>.<domain> to a Vercel project")
    s.add_argument("slug")
    s.add_argument("--project", help="Vercel project name (default: app.web.vercelProject or this site)")
    s.set_defaults(fn=cmd_domains)

    asp = sub.add_parser("assets", help="free CC0 asset packs (shared/assets.json)").add_subparsers(dest="assets_cmd", required=True)
    s = asp.add_parser("list", help="list catalog packs")
    s.add_argument("--kind", choices=["2d", "3d", "ui", "audio", "font"])
    s.add_argument("--tag")
    s.set_defaults(fn=cmd_assets_list)
    s = asp.add_parser("fetch", help="download packs into ~/.tvc/assets/<id>/ (polyhaven:<asset-id> works too)")
    s.add_argument("ids", nargs="+")
    s.add_argument("--res", default="1k", help="Poly Haven resolution: 1k, 2k, 4k")
    s.add_argument("--force", action="store_true", help="re-download")
    s.set_defaults(fn=cmd_assets_fetch)
    s = asp.add_parser("add-local", help="register a manually downloaded zip for a manual pack")
    s.add_argument("id")
    s.add_argument("zip")
    s.set_defaults(fn=cmd_assets_add_local)
    s = asp.add_parser("use", help="copy a pack (or matching files) into an app + update its CREDITS.md")
    s.add_argument("slug")
    s.add_argument("id")
    s.add_argument("--glob", action="append", help="file pattern, repeatable (default: everything)")
    s.add_argument("--to", help="destination inside the project (default: assets/vendor/<id>)")
    s.add_argument("--project", help="project dir (default: app.json localPath)")
    s.add_argument("--res", default="1k")
    s.set_defaults(fn=cmd_assets_use)

    sub.add_parser("doctor", help="check local tooling, keys and access").set_defaults(fn=cmd_doctor)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
