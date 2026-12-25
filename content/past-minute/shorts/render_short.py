"""Render one 'Past Minute' Short (1080x1920, H.264/AAC) from a lesson JSON, on CPU.

usage: python3 render_short.py LESSON.json OUT.mp4 [--lang en|hi] [--image photo.jpg --credit "Photo: ..."]  (English by default)
needs: edge-tts (free Microsoft neural voices), Pillow with raqm (Devanagari shaping), ffmpeg/ffprobe,
fonts Inter + Noto Sans Devanagari (OFL) in $PAST_MINUTE_FONTS (default ./fonts).
Readable-type rule: one sans family per script, bold captions >= 76 px, subtitles >= 48 px, high contrast
on a darkened background, nothing in the bottom 18% (platform UI) except the small photo credit.
"""
import argparse, json, os, subprocess, sys, tempfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, FPS = 1080, 1920, 30
VOICE = {"en": "en-IN-PrabhatNeural", "hi": "hi-IN-MadhurNeural"}
RATE = {"en": "+10%", "hi": "+15%"}  # both still sound natural; keeps a 110-word script under 60 s
BRAND = {"en": "Past Minute", "hi": "इतिहास, 60 सेकंड में"}
INK, MUTED, SAFFRON, NIGHT = (250, 246, 238), (226, 220, 208), (242, 169, 59), (20, 22, 44)
GAP = 0.25  # silence after each line


def font(lang, size, weight):
    d = os.environ.get("PAST_MINUTE_FONTS", "fonts")
    f = ImageFont.truetype(os.path.join(d, "NotoDeva.ttf" if lang == "hi" else "Inter.ttf"), size,
                           layout_engine=ImageFont.Layout.RAQM)
    f.set_variation_by_axes([weight] if lang == "hi" else [min(max(size / 2, 14), 32), weight])
    return f


def wrap(draw, text, f, width):
    lines, cur = [], ""
    for w in text.split():
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=f) <= width or not cur:
            cur = t
        else:
            lines.append(cur); cur = w
    return lines + ([cur] if cur else [])


def tts(text, lang, out):
    for _ in range(3):
        r = subprocess.run([sys.executable, "-m", "edge_tts", "--voice", VOICE[lang], "--rate", RATE[lang],
                            "--text", text, "--write-media", out], capture_output=True, timeout=90)
        if r.returncode == 0 and os.path.getsize(out) > 1000:
            return
    sys.exit(f"tts failed: {r.stderr[-300:]}")


def duration(path):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                          "-of", "csv=p=0", path]).strip())


def background(image):
    if image:
        im = Image.open(image).convert("RGB")
        s = max(W * 1.15 / im.width, H * 1.15 / im.height)
        im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
    else:
        im = Image.new("RGB", (int(W * 1.15), int(H * 1.15)), NIGHT)
        d = ImageDraw.Draw(im)
        for r in range(60, 1400, 90):  # quiet concentric rings, an original motif (sun / chakra feel)
            d.ellipse([im.width / 2 - r, 520 - r, im.width / 2 + r, 520 + r], outline=(34, 38, 70), width=3)
    # darken towards the text area so white type keeps > 7:1 contrast
    shade = Image.new("L", (1, 256))
    shade.putdata([int(95 + 140 * (y / 255) ** 1.2) for y in range(256)])
    mask = shade.resize(im.size)
    return Image.composite(Image.new("RGB", im.size, (8, 8, 18)), im, mask)


def overlay(lang, beat_i, n_beats, caption, say, when, credit, is_question):
    o = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(o)
    # progress: one segment per line
    seg = (W - 120 - (n_beats - 1) * 10) / n_beats
    for i in range(n_beats):
        x = 60 + i * (seg + 10)
        d.rounded_rectangle([x, 70, x + seg, 80], 5, fill=SAFFRON if i <= beat_i else (255, 255, 255, 70))
    fb = font(lang, 40, 650)
    bw = d.textlength(BRAND[lang], font=fb)
    d.rounded_rectangle([60, 116, 60 + bw + 56, 186], 35, fill=SAFFRON)
    d.text((88, 151), BRAND[lang], font=fb, fill=NIGHT, anchor="lm")
    d.text((60, 236), when, font=font(lang, 44, 500), fill=MUTED, anchor="lm")
    if is_question:
        fq = font(lang, 80 if lang == "en" else 76, 750)
        lines = wrap(d, caption, fq, W - 140)
        y = 760 - len(lines) * 55
        for ln in lines:
            d.text((W / 2, y), ln, font=fq, fill=INK, anchor="mm"); y += 112
        d.text((W / 2, y + 60), "Comment below" if lang == "en" else "कमेंट में बताइए",
               font=font(lang, 52, 600), fill=SAFFRON, anchor="mm")
    else:
        fc = font(lang, 84 if lang == "en" else 80, 800)
        lines = wrap(d, caption, fc, W - 140)
        y = 1000 - (len(lines) - 1) * 104
        for ln in lines:
            d.text((70, y), ln, font=fc, fill=INK, anchor="ls"); y += 104
        d.rectangle([70, y - 70, 190, y - 62], fill=SAFFRON)
        fs = font(lang, 50 if lang == "en" else 48, 450)
        y += 10
        for ln in wrap(d, say, fs, W - 140)[:5]:
            d.text((70, y), ln, font=fs, fill=MUTED, anchor="ls"); y += 74
    if credit:
        d.text((60, H - 70), credit, font=font("en", 26, 400), fill=(235, 235, 235, 200), anchor="ls")
    return o


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("lesson"); ap.add_argument("out"); ap.add_argument("--lang", choices=["en", "hi"], default="en")
    ap.add_argument("--image"); ap.add_argument("--credit", default="")
    a = ap.parse_args()
    L = json.load(open(a.lesson))
    lines = [(b["caption"][a.lang], b["say"][a.lang], False) for b in L["short"]["beats"]]
    lines.append((L["short"]["question"][a.lang], L["short"]["question"][a.lang], True))
    tmp = tempfile.mkdtemp(prefix="past-minute-")
    clips, segs, t = [], [], 0.0
    for i, (_, say, _) in enumerate(lines):
        p = os.path.join(tmp, f"{i}.mp3"); tts(say, a.lang, p)
        dur = duration(p) + GAP + (1.2 if i == len(lines) - 1 else 0)
        clips.append((p, dur)); segs.append((t, t + dur)); t += dur
    total = t
    if total > 59.5:
        sys.exit(f"too long: {total:.1f}s")
    # narration track: each line padded to its slot
    voice = os.path.join(tmp, "voice.wav")
    inputs = sum((["-i", p] for p, _ in clips), [])
    pads = "".join(f"[{i}:a]aresample=44100,apad=whole_dur={d:.3f}[a{i}];" for i, (_, d) in enumerate(clips))
    subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex",
                    pads + "".join(f"[a{i}]" for i in range(len(clips))) + f"concat=n={len(clips)}:v=0:a=1[o]",
                    "-map", "[o]", voice], check=True)
    bg = background(a.image)
    when = L["when"]["label"][a.lang]
    ovs = [overlay(a.lang, min(i, len(lines) - 2), len(lines) - 1, c, s, when, a.credit, q)
           for i, (c, s, q) in enumerate(lines)]
    n = int(total * FPS) + 1
    # original music bed: a soft drone (root + fifth + octave) with a slow swell, -26 dB under the voice
    bed = (f"aevalsrc='0.5*sin(2*PI*110*t)+0.35*sin(2*PI*164.8*t)+0.25*sin(2*PI*220*t)"
           f"*(0.6+0.4*sin(2*PI*t/7))':s=44100:d={total:.2f}")
    ff = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                           "-r", str(FPS), "-i", "-", "-i", voice, "-f", "lavfi", "-i", bed, "-filter_complex",
                           "[2:a]volume=0.05,afade=t=in:d=1.5,afade=t=out:st=%.2f:d=1.5[m];[1:a][m]amix=inputs=2:normalize=0,"
                           "loudnorm=I=-14:TP=-1.5:LRA=11[a]" % max(total - 1.5, 0),
                           "-map", "0:v", "-map", "[a]", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart",
                           "-shortest", a.out], stdin=subprocess.PIPE)
    bw, bh = bg.size
    base_w = min(bw, bh * W / H)
    for f in range(n):
        tt = f / FPS
        z = 1.0 + 0.1 * tt / total  # slow push-in over the whole Short
        cw = base_w / z; ch = cw * H / W
        cx, cy = bw / 2, min(max(bh * 0.45, ch / 2), bh - ch / 2)
        frame = bg.crop((int(cx - cw / 2), int(cy - ch / 2), int(cx + cw / 2), int(cy + ch / 2))).resize((W, H), Image.BILINEAR)
        i = next(k for k, (s, e) in enumerate(segs) if tt < e or k == len(segs) - 1)
        k = min(1.0, (tt - segs[i][0]) / 0.3)  # 0.3 s fade-in per line
        ov = ovs[i] if k >= 1 else Image.blend(Image.new("RGBA", (W, H), (0, 0, 0, 0)), ovs[i], k)
        frame.paste(ov, (0, 0), ov)
        ff.stdin.write(frame.tobytes())
    ff.stdin.close()
    if ff.wait():
        sys.exit("ffmpeg failed")
    print(json.dumps({"out": a.out, "seconds": round(total, 2), "lines": len(lines)}))


if __name__ == "__main__":
    main()
