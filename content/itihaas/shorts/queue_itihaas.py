"""Queue one rendered Itihaas Short on the Reelfarm YouTube channel (TVC-84).
usage: python3 queue_itihaas.py SLUG LANG MP4 SCHEDULED_FOR_ISO [--replace]
Idempotent: skips if a generation with input.itihaas == SLUG-LANG already exists.
--replace: that generation exists (e.g. held for a re-voice): overwrite its Drive video in place, update the asset,
set the voice, and move its post to SCHEDULED_FOR_ISO. Narration is always the Arjun clone (render_short.py)."""
import json, subprocess, sys, urllib.parse, urllib.request, uuid

slug, lang, mp4, when = sys.argv[1:5]
replace = "--replace" in sys.argv[5:]
VOICE = {"voice": {"name": "clone:arjun"}}  # the publisher holds any video that does not name its voice
key = f"{slug}-{lang}"
DB = open("/home/user/.tvc/supabase-reelfarm-dburl").read().strip()
WS = "7bc9cf2f-318d-4308-b7c8-f5387738da8c"
ACCOUNT = "82104a14-890a-465b-be9f-537d7972ac11"  # youtube / Reelfarm
L = json.load(open(f"/home/user/Projects/tvc-core/content/itihaas/lessons/{slug}.json"))


def sql(q, *args):
    cmd = ["psql", DB, "-v", "ON_ERROR_STOP=1", "-Atq"]
    for i, a in enumerate(args):
        cmd += ["-v", f"p{i}={a}"]
    return subprocess.run(cmd, input=q, capture_output=True, text=True, check=True).stdout.strip()


existing = sql("select id from generations where input->>'itihaas' = :'p0'", key)
if existing and not replace:
    sys.exit(f"{key}: already queued")
if replace and not existing:
    sys.exit(f"{key}: nothing to replace")

brand = {"en": "Itihaas in 60 seconds", "hi": "इतिहास, 60 सेकंड में"}[lang]
src = "; ".join(s["publisher"] for s in L["sources"][:3])
caption = f"{L['title'][lang]} | {brand}\n\n{L['hook'][lang]}\n\n" + \
    ("Sources: " if lang == "en" else "स्रोत: ") + src
tags = (["#history", "#indianhistory", "#itihaas"] if lang == "en" else ["#इतिहास", "#history", "#itihaas"]) + \
    [f"#{t}" for t in L["tags"][:3]]

gen = existing or str(uuid.uuid4())
path = f"{WS}/{gen}/final.mp4"
data = open(mp4, "rb").read()
# Reelfarm media store = owner Drive, layout <Reelfarm>/<bucket>/<path> (drive-storage.ts). Upload first, rows after.
G = json.load(open("/home/user/.tvc/reelfarm-gdrive-oauth"))
API = "https://www.googleapis.com/drive/v3"


def call(url, body=None, method=None, ctype="application/json", token=None):
    h = {"Content-Type": ctype} if body is not None else {}
    if token:
        h["Authorization"] = f"Bearer {token}"
    return json.loads(urllib.request.urlopen(urllib.request.Request(url, data=body, method=method, headers=h),
                                             timeout=600).read() or b"{}")


tok = call("https://oauth2.googleapis.com/token", urllib.parse.urlencode({
    "client_id": G["GDRIVE_CLIENT_ID"], "client_secret": G["GDRIVE_CLIENT_SECRET"],
    "refresh_token": G["GDRIVE_REFRESH_TOKEN"], "grant_type": "refresh_token"}).encode(),
    ctype="application/x-www-form-urlencoded")["access_token"]
parent = "root"
for name in ["Reelfarm", "assets-private", WS, gen]:
    qq = f"'{parent}' in parents and name='{name}' and mimeType='application/vnd.google-apps.folder' and trashed=false"
    hit = call(f"{API}/files?orderBy=createdTime&fields=files(id)&q={urllib.parse.quote(qq)}", token=tok)["files"]
    parent = hit[0]["id"] if hit else call(f"{API}/files?fields=id", json.dumps(
        {"name": name, "mimeType": "application/vnd.google-apps.folder", "parents": [parent]}).encode(),
        token=tok)["id"]
dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of",
                                     "csv=p=0", mp4]).strip())
if replace:
    qq = f"'{parent}' in parents and name='final.mp4' and trashed=false"
    old = call(f"{API}/files?fields=files(id)&q={urllib.parse.quote(qq)}", token=tok)["files"]
    assert len(old) == 1, old
    up = call(f"https://www.googleapis.com/upload/drive/v3/files/{old[0]['id']}?uploadType=media&fields=id,size", data,
              ctype="video/mp4", token=tok, method="PATCH")
    assert int(up["size"]) == len(data), up
    sql("update assets set duration_s = :'p0', bytes = :'p1' where generation_id = :'p2' and kind = 'video'",
        str(round(dur)), str(len(data)), gen)
    sql("update generations set ai_metadata = coalesce(ai_metadata, '{}'::jsonb) || :'p0'::jsonb where id = :'p1'",
        json.dumps(VOICE), gen)
    post = sql("update scheduled_posts set scheduled_for = :'p0' where generation_id = :'p1' and status = 'queued' "
               "returning id", when, gen)
    assert post, f"{key}: no queued post to reschedule"
    print(json.dumps({"key": key, "replaced": gen, "post": post, "when": when, "seconds": round(dur, 1)}))
    sys.exit()
boundary = "itihaas" + uuid.uuid4().hex
meta = json.dumps({"name": "final.mp4", "parents": [parent], "mimeType": "video/mp4"}).encode()
body = (f"--{boundary}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n".encode() + meta +
        f"\r\n--{boundary}\r\nContent-Type: video/mp4\r\n\r\n".encode() + data + f"\r\n--{boundary}--".encode())
up = call("https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart&fields=id,size", body,
          ctype=f"multipart/related; boundary={boundary}", token=tok)
assert int(up["size"]) == len(data), up
gen = sql("insert into generations (id, workspace_id, mode, status, input, ai_metadata, completed_at) "
          "values (:'p0', :'p1', 'voiceover_reel', 'ready', :'p2'::jsonb, :'p3'::jsonb, now()) returning id",
          gen, WS, json.dumps({"itihaas": key, "source": "TVC-84", "lesson": slug, "lang": lang}), json.dumps(VOICE))
asset = sql("insert into assets (workspace_id, generation_id, kind, storage_path, mime, width, height, duration_s, "
            "codec, fps, bytes) values (:'p0', :'p1', 'video', :'p2', 'video/mp4', 1080, 1920, :'p3', 'h264', 30, :'p4') "
            "returning id", WS, gen, path, str(round(dur)), str(len(data)))
sql("update generations set output_asset_ids = jsonb_build_array(:'p0') where id = :'p1'", asset, gen)
post = sql("insert into scheduled_posts (workspace_id, generation_id, social_account_id, post_type, caption, hashtags, "
           "scheduled_for) values (:'p0', :'p1', :'p2', 'yt_short', :'p3', :'p4'::jsonb, :'p5') returning id",
           WS, gen, ACCOUNT, caption, json.dumps(tags), when)
print(json.dumps({"key": key, "generation": gen, "post": post, "when": when, "seconds": round(dur, 1)}))
