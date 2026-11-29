"""Firebase + Play-signing helpers for `tvc` (stdlib only).

Auth: $FIREBASE_TOKEN (refresh token from `firebase login:ci`) is exchanged for a short-lived
access token with the Firebase CLI's public OAuth client. Tokens and OAuth secrets are never printed.
All writes are free-tier (Spark) calls; nothing here touches billing or deletes anything.
"""
import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

# Public client of firebase-tools (same one `firebase login:ci` tokens belong to).
CLIENT_ID = "563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com"
CLIENT_SECRET = "j9iVZfS8kkCEFUPaAeJV0sAi"
FIREBASE = "https://firebase.googleapis.com/v1beta1"
IDTK = "https://identitytoolkit.googleapis.com/admin/v2"
DEBUG_KEYSTORE = ("~/.android/debug.keystore", "androiddebugkey", "android")


class FirebaseError(Exception):
    pass


def refresh_token() -> str:
    tok = os.environ.get("FIREBASE_TOKEN")
    if tok:
        return tok
    for home in (os.path.expanduser("~"), str(Path("/home") / os.environ.get("USER", ""))):
        f = Path(home) / ".config/configstore/firebase-tools.json"
        if f.exists():
            t = json.loads(f.read_text()).get("tokens", {}).get("refresh_token")
            if t:
                return t
    raise FirebaseError("needs FIREBASE_TOKEN (run `firebase login:ci` and export it) or a `firebase login` session")


def access_token() -> str:
    body = urllib.parse.urlencode({"client_id": CLIENT_ID, "client_secret": CLIENT_SECRET,
                                   "grant_type": "refresh_token", "refresh_token": refresh_token()}).encode()
    try:
        with urllib.request.urlopen(urllib.request.Request("https://oauth2.googleapis.com/token", data=body)) as r:
            return json.load(r)["access_token"]
    except urllib.error.HTTPError as e:
        raise FirebaseError(f"Firebase token exchange failed ({e.code}); is FIREBASE_TOKEN still valid?")


class Api:
    def __init__(self):
        self.token = access_token()

    def call(self, method, url, body=None, ok_missing=False):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": f"Bearer {self.token}", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            if ok_missing and e.code == 404:
                return None
            try:
                msg = json.loads(e.read()).get("error", {}).get("message", "")
            except ValueError:
                msg = ""
            raise FirebaseError(f"{method} {url.split('?')[0]}: {e.code} {msg}".strip())


# --- project / app resolution ------------------------------------------------

def project_id(app: dict) -> str:
    return (app.get("firebase") or {}).get("projectId") or f"tvc-{app['slug']}"


def android_app(api: Api, app: dict) -> dict:
    pid = project_id(app)
    res = api.call("GET", f"{FIREBASE}/projects/{pid}/androidApps", ok_missing=True)
    if res is None:
        raise FirebaseError(f"Firebase project '{pid}' not found (set firebase.projectId in apps/{app['slug']}/app.json)")
    for a in res.get("apps", []):
        if a["packageName"] == app["packageName"]:
            return a
    raise FirebaseError(f"project {pid} has no Android app for {app['packageName']}; add one in the console or "
                        f"`firebase apps:create ANDROID {app['packageName']} --project {pid}`")


# --- SHA helpers ---------------------------------------------------------------

def norm_sha(s: str) -> str:
    """'AB:CD…' or 'abcd…' -> lowercase hex without colons."""
    return s.replace(":", "").strip().lower()


def cert_type(hexsha: str) -> str:
    if len(hexsha) not in (40, 64):
        raise FirebaseError(f"bad SHA length: {len(hexsha)}")
    return "SHA_1" if len(hexsha) == 40 else "SHA_256"


def colon(hexsha: str) -> str:
    h = hexsha.upper()
    return ":".join(h[i:i + 2] for i in range(0, len(h), 2))


def tool(name: str):
    """Find a JDK/SDK tool on PATH, else in the usual local JDK/SDK dirs (agents run with a minimal PATH)."""
    found = shutil.which(name)
    if found:
        return found
    for base in ("/home/user/.local/jdk/bin", "/home/user/sdk/jdk/bin", os.path.expanduser("~/.local/jdk/bin")):
        if os.access(os.path.join(base, name), os.X_OK):
            return os.path.join(base, name)
    return None


def debug_shas() -> dict:
    ks, alias, pw = DEBUG_KEYSTORE
    ks = os.path.expanduser(ks)
    if not os.path.exists(ks):
        real = os.path.join(os.path.expanduser("~" + os.environ.get("USER", "")), ".android/debug.keystore")
        ks = real if os.path.exists(real) else "/home/user/.android/debug.keystore"
    if not os.path.exists(ks) or not tool("keytool"):
        return {}
    out = subprocess.run([tool("keytool"), "-list", "-v", "-keystore", ks, "-alias", alias, "-storepass", pw],
                         capture_output=True, text=True).stdout
    return parse_fingerprints(out)


def parse_fingerprints(text: str) -> dict:
    fp = {}
    for algo, key in (("SHA1", "sha1"), ("SHA-1", "sha1"), ("SHA256", "sha256"), ("SHA-256", "sha256")):
        m = re.search(rf"{algo}(?: digest)?:\s*([0-9A-Fa-f:]{{40,}})", text)
        if m and key not in fp:
            fp[key] = norm_sha(m.group(1))
    return fp


def _u32(b, o):
    return int.from_bytes(b[o:o + 4], "little")


def apk_block_cert(apk: str):
    """First signer certificate (DER) from the v2/v3 APK Signing Block, or None. Pure Python, no SDK needed."""
    with open(apk, "rb") as f:
        data = f.read()
    eocd = data.rfind(b"PK\x05\x06")
    if eocd < 0:
        return None
    cd = _u32(data, eocd + 16)
    if data[cd - 16:cd] != b"APK Sig Block 42":
        return None
    size = int.from_bytes(data[cd - 24:cd - 16], "little")
    pos, end = cd - size - 8 + 8, cd - 24
    while pos < end:
        plen = int.from_bytes(data[pos:pos + 8], "little")
        pid, val = _u32(data, pos + 8), data[pos + 12:pos + 8 + plen]
        pos += 8 + plen
        if pid in (0x7109871A, 0xF05368C0):  # v2, v3
            signers = val[4:]                     # skip sequence length
            signed = signers[4:]                  # first signer, skip its length
            sd = signed[4:4 + _u32(signed, 0)]    # signed data
            digests_len = _u32(sd, 0)
            certs = sd[4 + digests_len:]
            first = certs[4:]                     # skip certificates sequence length
            return first[4:4 + _u32(first, 0)]
    return None


def apk_cert_shas(apk: str) -> dict:
    """SHA-1/SHA-256 of the cert that signed an APK (apksigner if installed, else keytool for v1 signatures)."""
    signer = tool("apksigner")
    if signer:
        out = subprocess.run([signer, "verify", "--print-certs", apk], capture_output=True, text=True).stdout
        fp = {}
        for algo, key in (("SHA-1", "sha1"), ("SHA-256", "sha256")):
            m = re.search(rf"certificate {algo} digest: ([0-9a-f]+)", out)
            if m:
                fp[key] = m.group(1)
        if fp:
            return fp
    der = apk_block_cert(apk)
    if der:
        return {"sha1": hashlib.sha1(der).hexdigest(), "sha256": hashlib.sha256(der).hexdigest()}
    if not tool("keytool"):
        return {}
    out = subprocess.run([tool("keytool"), "-printcert", "-jarfile", apk], capture_output=True, text=True).stdout
    return parse_fingerprints(out)


def known_shas(app: dict) -> dict:
    """Every SHA we know for an app, label -> hex. Missing ones are simply absent."""
    sg = app.get("signing", {})
    out = {}
    dbg = debug_shas()
    for label, val in (("debug SHA-1", dbg.get("sha1")), ("debug SHA-256", dbg.get("sha256")),
                       ("upload SHA-1", sg.get("uploadKeySha1")), ("upload SHA-256", sg.get("uploadKeySha256")),
                       ("Play app-signing SHA-1", sg.get("appSigningKeySha1")),
                       ("Play app-signing SHA-256", sg.get("appSigningKeySha256"))):
        if val:
            out[label] = norm_sha(val)
    return out


# --- Play app-signing certificate ------------------------------------------------

def play_app_signing(play_mod, key_path: str, package: str) -> dict:
    """App-signing cert via generatedapks: SHA-256 from the API, SHA-1 from the generated universal APK."""
    p = play_mod.Play(play_mod.access_token(key_path), package)
    p.begin()
    try:
        codes = [int(c) for t in p.call("GET", p.e("/tracks")).get("tracks", [])
                 for r in t.get("releases", []) for c in r.get("versionCodes", [])]
    finally:
        p.abort()
    if not codes:
        raise FirebaseError(f"{package} has no uploaded release yet; Play creates the app-signing key on first upload")
    vc = max(codes)
    gen = p.call("GET", f"/generatedApks/{vc}")
    per_key = gen.get("generatedApks", [])
    if not per_key:
        raise FirebaseError(f"Play returned no generated APKs for versionCode {vc} (only available once the release is processed)")
    entry = per_key[0]
    out = {"versionCode": vc}
    if entry.get("certificateSha256Hash"):
        out["sha256"] = norm_sha(entry["certificateSha256Hash"])
    uni = entry.get("generatedUniversalApk") or {}
    if uni.get("downloadId"):
        url = f"{play_mod.API}/{package}/generatedApks/{vc}/downloads/{uni['downloadId']}:download?alt=media"
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {p.token}"})
        with tempfile.TemporaryDirectory() as d:
            apk = os.path.join(d, "universal.apk")
            try:
                with urllib.request.urlopen(req, timeout=600) as r, open(apk, "wb") as f:
                    shutil.copyfileobj(r, f)
            except urllib.error.HTTPError as e:
                raise FirebaseError(f"download of generated APK failed: {e.code}")
            out.update({k: v for k, v in apk_cert_shas(apk).items() if k not in out or k == "sha1"})
    if "sha1" not in out:
        raise FirebaseError("could not read the SHA-1 from the generated APK (install Android build-tools `apksigner` or a JDK `keytool`)")
    return out


# --- Google sign-in provider -----------------------------------------------------

def google_provider(api: Api, pid: str):
    return api.call("GET", f"{IDTK}/projects/{pid}/defaultSupportedIdpConfigs/google.com", ok_missing=True)


def enable_google(api: Api, pid: str, client_id: str, client_secret: str) -> None:
    api.call("POST", f"{IDTK}/projects/{pid}/defaultSupportedIdpConfigs?idpId=google.com",
             {"enabled": True, "clientId": client_id, "clientSecret": client_secret})


def web_client_id(api: Api, app_info: dict):
    """The web (type 3) OAuth client Firebase put into the app's google-services.json, if any."""
    cfg = api.call("GET", f"{FIREBASE}/{app_info['name']}/config")
    gs = json.loads(base64.b64decode(cfg["configFileContents"]))
    for c in gs["client"][0].get("oauth_client", []):
        if c.get("client_type") == 3:
            return c["client_id"]
    return None


def find_google_services(repo: Path):
    skip = {"build", ".dart_tool", "node_modules", ".git", ".gradle"}
    for root, dirs, files in os.walk(repo):
        dirs[:] = [d for d in dirs if d not in skip]
        if "google-services.json" in files:
            return Path(root) / "google-services.json"
    return None
