#!/usr/bin/env python3
"""Draws our own Lottie animations: python3 tools/lottie/make.py openpace projects/openpace/assets/lottie
Every coloured group is named after a colour of the app theme (brand, tint, ink, line, accent, paper), and
TvcLottie paints it at run time, so one file serves light and dark. 400 x 400, 60 frames a second, played once."""
import json, math, sys
from pathlib import Path

GREY = {"brand": .35, "tint": .85, "ink": .1, "line": .7, "accent": .5, "paper": 1}
EASE = {"i": {"x": [.2], "y": [1]}, "o": {"x": [.3], "y": [0]}}
EASE3 = {"i": {"x": [.2] * 3, "y": [1] * 3}, "o": {"x": [.3] * 3, "y": [0] * 3}}

def still(v): return {"a": 0, "k": v}
def keys(*kv, ease=EASE):
    """(frame, value) pairs with a soft stop."""
    out = [{"t": t, "s": v if isinstance(v, list) else [v], **ease} for t, v in kv]
    del out[-1]["i"], out[-1]["o"]; return {"a": 1, "k": out}
def pop(t, big=112): return keys((t, [0, 0, 100]), (t + 16, [big, big, 100]), (t + 26, [100, 100, 100]), ease=EASE3)
COLOUR = {}  # real colours, for a page that does not paint the groups itself
def rgb(name): v = GREY[name]; return still(COLOUR.get(name) or [v, v, v, 1])
def fill(name, o=100): return {"ty": "fl", "nm": "fill", "c": rgb(name), "o": still(o), "r": 1}
def stroke(name, w, dash=None):
    s = {"ty": "st", "nm": "stroke", "c": rgb(name), "o": still(100), "w": still(w), "lc": 2, "lj": 2}
    if dash: s["d"] = [{"n": "d", "nm": "dash", "v": still(dash[0])}, {"n": "g", "nm": "gap", "v": still(dash[1])}]
    return s
def rect(x, y, w, h, r): return {"ty": "rc", "nm": "rect", "p": still([x, y]), "s": still([w, h]), "r": still(r), "d": 1}
def oval(x, y, w, h=None): return {"ty": "el", "nm": "oval", "p": still([x, y]), "s": still([w, h or w]), "d": 1}
def curve(points, closed=False, soft=.5):
    """A smooth line through the points."""
    n, i, o = len(points), [], []
    for k, (x, y) in enumerate(points):
        a, b = points[(k - 1) % n if closed else max(0, k - 1)], points[(k + 1) % n if closed else min(n - 1, k + 1)]
        dx, dy = (b[0] - a[0]) * soft / 2, (b[1] - a[1]) * soft / 2
        i.append([-dx, -dy]); o.append([dx, dy])
    return {"ty": "sh", "nm": "path", "ks": still({"i": i, "o": o, "v": [list(p) for p in points], "c": closed})}
def arc(x, y, r, a0, a1):
    """Part of a circle, in degrees, 0 to the right and 90 down."""
    return curve([(x + r * math.cos(math.radians(a0 + (a1 - a0) * k / 8)), y + r * math.sin(math.radians(a0 + (a1 - a0) * k / 8))) for k in range(9)], False, 1 / 3)
def poly(points, closed=False): return curve(points, closed, 0)
def trim(t0, t1): return {"ty": "tm", "nm": "trim", "s": still(0), "e": keys((t0, 0), (t1, 100)), "o": still(0), "m": 1}
def group(colour, *shapes): return {"ty": "gr", "nm": colour, "it": [*shapes, {"ty": "tr", "p": still([0, 0]), "a": still([0, 0]), "s": still([100, 100]), "r": still(0), "o": still(100)}]}
def layer(name, groups, at=(200, 200), anchor=None, scale=None, opacity=None, pos=None, rot=None):
    return {"ty": 4, "nm": name, "sr": 1, "ip": 0, "op": 180, "st": 0, "bm": 0, "shapes": groups,
            "ks": {"p": pos or still([*at, 0]), "a": still([*(anchor or at), 0]), "s": scale or still([100, 100, 100]), "r": rot or still(0), "o": opacity or still(100)}}
def save(out, name, layers, frames=180):
    """Layers are given from back to front."""
    for n, l in enumerate(reversed(layers), 1): l["ind"] = n; l["op"] = frames
    f = Path(out) / f"{name}.json"; f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(json.dumps({"v": "5.7.0", "fr": 60, "ip": 0, "op": frames, "w": 400, "h": 400, "nm": name, "ddd": 0, "assets": [], "layers": list(reversed(layers))}, separators=(",", ":"))); print(f, f.stat().st_size)
def along(points, t0, t1):
    """The same smooth line as curve(), as a moving position at an even pace."""
    segs = []; n = len(points)
    tan = [((points[min(n - 1, k + 1)][0] - points[max(0, k - 1)][0]) * .25, (points[min(n - 1, k + 1)][1] - points[max(0, k - 1)][1]) * .25) for k in range(n)]
    def at(k, u):
        p0, p3 = points[k], points[k + 1]; p1 = (p0[0] + tan[k][0], p0[1] + tan[k][1]); p2 = (p3[0] - tan[k + 1][0], p3[1] - tan[k + 1][1]); v = 1 - u
        return tuple(v**3 * p0[i] + 3 * v * v * u * p1[i] + 3 * v * u * u * p2[i] + u**3 * p3[i] for i in (0, 1))
    pts = [at(k, u / 40) for k in range(n - 1) for u in range(40)] + [points[-1]]; d = [0.0]
    for a, b in zip(pts, pts[1:]): d.append(d[-1] + math.dist(a, b))
    def ease(x, x1=.3, y1=0, x2=.2, y2=1):  # the curve of EASE, so the dot stays on the tip of the line
        lo, hi = 0.0, 1.0
        for _ in range(40):
            u = (lo + hi) / 2; bx = 3 * (1 - u)**2 * u * x1 + 3 * (1 - u) * u * u * x2 + u**3; lo, hi = (u, hi) if bx < x else (lo, u)
        return 3 * (1 - u)**2 * u * y1 + 3 * (1 - u) * u * u * y2 + u**3
    line = {"i": {"x": [1], "y": [1]}, "o": {"x": [0], "y": [0]}}; out = []; steps = 45
    for s in range(steps + 1):
        want = ease(s / steps) * d[-1]; k = min(range(len(d)), key=lambda j: abs(d[j] - want)); out.append({"t": round(t0 + (t1 - t0) * s / steps, 1), "s": [round(pts[k][0], 1), round(pts[k][1], 1), 0], **line})
    del out[-1]["i"], out[-1]["o"]; return {"a": 1, "k": out}

def openpace(out):
    disc = lambda: layer("disc", [group("tint", oval(200, 200, 340), fill("tint"))], scale=keys((0, [86, 86, 100]), (30, [100, 100, 100]), ease=EASE3))
    # 1. a route draws itself over the hills of a map
    way = [(98, 268), (128, 214), (176, 228), (206, 178), (178, 128), (232, 104), (282, 138), (268, 198), (302, 244)]
    hills = [layer(f"hill {k}", [group("line", curve([(200 + math.cos(a / 8 * math.tau) * r * (1 + .13 * math.sin(a * 2.1 + k)), 196 + math.sin(a / 8 * math.tau) * r * .78 * (1 + .11 * math.cos(a * 1.7 + k))) for a in range(8)], True, .36), stroke("line", 3))], opacity=keys((4 + k * 5, 0), (26 + k * 5, 100))) for k, r in enumerate((48, 88, 128))]
    save(out, "route", [disc(), *hills, layer("route", [group("brand", curve(way), trim(24, 126), stroke("brand", 13))]),
        layer("start", [group("ink", oval(*way[0], 28), fill("ink")), ][::-1], at=way[0], scale=pop(14)),
        layer("runner", [group("brand", oval(0, 0, 20), fill("brand")), group("paper", oval(0, 0, 38), fill("paper"))], at=(0, 0), pos=along(way, 24, 126), scale=keys((20, [0, 0, 100]), (30, [100, 100, 100]), ease=EASE3)),
        layer("arrived", [group("brand", oval(*way[-1], 44), stroke("brand", 5))], at=way[-1], scale=keys((124, [60, 60, 100]), (164, [210, 210, 100]), ease=EASE3), opacity=keys((123, 0), (126, 90), (164, 0)))])
    # 2. splits rise one by one and a voice says each of them
    tall = [74, 98, 84, 114, 134]; bars = [layer(f"split {k}", [group("brand" if k == 4 else "line", rect(118 + k * 41, 290 - h / 2, 28, h, 9), fill("brand" if k == 4 else "line"))], at=(118 + k * 41, 290), scale=keys((14 + k * 15, [100, 0, 100]), (40 + k * 15, [100, 100, 100]), ease=EASE3)) for k, h in enumerate(tall)]
    waves = [layer(f"wave {k}", [group("accent", arc(196, 104, 38 + k * 24, -42, 42), stroke("accent", 9))], opacity=keys((92 + k * 12, 0), (104 + k * 12, 100))) for k in range(2)]
    save(out, "splits", [disc(), layer("ground", [group("ink", poly([(92, 292), (308, 292)]), trim(4, 30), stroke("ink", 5))]), *bars,
        layer("speaker", [group("ink", poly([(142, 91), (160, 91), (188, 68), (188, 140), (160, 117), (142, 117)], True), fill("ink"), stroke("ink", 8))], at=(166, 104), scale=pop(78)), *waves])
    # 3. everything stays on the phone: the lock closes over your route
    small = [(168, 196), (178, 162), (204, 172), (212, 132), (236, 148)]
    save(out, "yours", [disc(), layer("phone", [group("ink", rect(200, 196, 156, 268, 30), stroke("ink", 9)), group("paper", rect(200, 196, 156, 268, 30), fill("paper")), ], scale=keys((0, [90, 90, 100]), (28, [100, 100, 100]), ease=EASE3)),
        layer("ear", [group("ink", poly([(188, 80), (212, 80)]), stroke("ink", 7))], opacity=keys((16, 0), (28, 100))),
        layer("little route", [group("brand", curve(small), trim(26, 84), stroke("brand", 9))]),
        layer("shackle", [group("accent", poly([(178, 262), (178, 246)]), stroke("accent", 11)), group("accent", arc(200, 246, 22, 180, 360), stroke("accent", 11)), group("accent", poly([(222, 262), (222, 246)]), stroke("accent", 11))], at=(200, 262), pos=keys((84, [200, 246, 0]), (106, [200, 246, 0]), (118, [200, 264, 0]), ease={"i": {"x": .2, "y": 1}, "o": {"x": .3, "y": 0}}), opacity=keys((82, 0), (92, 100))),
        layer("lock", [group("paper", oval(200, 276, 13), fill("paper")), group("accent", rect(200, 278, 72, 54, 15), fill("accent"))], at=(200, 278), scale=pop(80))])

def reelfarm(out):
    """One small picture for each step of "Set up a channel". The website is light only, so its real colours are baked in."""
    for name, h in {"brand": "7a1fd1", "tint": "efe9fd", "ink": "1b1a2b", "line": "c9b8f2", "accent": "d92a8c", "paper": "ffffff"}.items(): COLOUR[name] = [round(int(h[i:i + 2], 16) / 255, 3) for i in (0, 2, 4)] + [1]
    disc = lambda: layer("disc", [group("tint", oval(200, 200, 370), fill("tint"))], scale=keys((0, [86, 86, 100]), (24, [100, 100, 100]), ease=EASE3))
    play = lambda x, y, r, c="paper": group(c, poly([(x - r * .55, y - r * .8), (x + r * .85, y), (x - r * .55, y + r * .8)], True), fill(c), stroke(c, r * .35))
    leaf = lambda side: group("accent", curve([(200, 268), (200 + side * 44, 222), (200 + side * 92, 222), (200 + side * 62, 266)], True, .6), fill("accent"))
    grow = lambda t: keys((t, [0, 0, 100]), (t + 26, [100, 100, 100]), ease=EASE3)
    # 1. niche: a seed grows into a reel
    save(out, "niche", [disc(), layer("stem", [group("ink", curve([(200, 334), (196, 280), (200, 200)]), trim(12, 48), stroke("ink", 12))]),
        *[layer(f"leaf {s}", [leaf(s)], at=(200, 268), scale=grow(34 + 8 * (s > 0))) for s in (-1, 1)],
        layer("ground", [group("ink", poly([(96, 336), (304, 336)]), trim(0, 24), stroke("ink", 14))]),
        layer("reel", [play(200, 136, 30), group("brand", rect(200, 136, 112, 156, 26), fill("brand"))], at=(200, 212), scale=pop(48, 108))], 110)
    # 2. voice: a microphone, and the sound beside it
    bars = [layer(f"sound {x}", [group("accent", rect(200 + x, 170, 20, h, 10), fill("accent"))], at=(200 + x, 170), scale=keys((26 + abs(x) // 8, [100, 0, 100]), (42 + abs(x) // 8, [100, 100, 100]), (58 + abs(x) // 8, [100, 45, 100]), (74 + abs(x) // 8, [100, 118, 100]), (92 + abs(x) // 8, [100, 100, 100]), ease=EASE3)) for x, h in ((-142, 52), (-106, 104), (106, 104), (142, 52))]
    save(out, "voice", [disc(), *bars, layer("stand", [group("ink", arc(200, 186, 68, 0, 180), trim(10, 40), stroke("ink", 13)), group("ink", poly([(200, 256), (200, 312)]), trim(30, 48), stroke("ink", 13)), group("ink", poly([(156, 314), (244, 314)]), trim(40, 58), stroke("ink", 13))]),
        layer("microphone", [group("paper", poly([(180, 132), (220, 132)]), stroke("paper", 9)), group("paper", poly([(180, 160), (220, 160)]), stroke("paper", 9)), group("brand", rect(200, 158, 88, 148, 44), fill("brand"))], at=(200, 170), scale=pop(4, 108))], 120)
    # 3. captions: the words light up as they are said
    words = [(162, 250, 52), (232, 250, 60), (174, 288, 76), (246, 288, 40)]
    save(out, "captions", [disc(), layer("reel", [group("brand", rect(200, 200, 204, 300, 38), fill("brand"))], scale=pop(0, 105)),
        layer("person", [group("line", oval(200, 128, 62), fill("line")), group("line", curve([(140, 212), (158, 176), (200, 166), (242, 176), (260, 212)]), fill("line"))], at=(200, 170), scale=grow(16)),
        *[layer(f"said {k}", [group("accent", rect(x, y, w + 14, 34, 17), fill("accent"))], at=(x, y), scale=keys((46 + 16 * k, [70, 70, 100]), (56 + 16 * k, [100, 100, 100]), ease=EASE3), opacity=keys((45 + 16 * k, 0), (49 + 16 * k, 100), *([] if k == 3 else [(60 + 16 * k, 100), (66 + 16 * k, 0)]))) for k, (x, y, w) in enumerate(words)],
        *[layer(f"word {k}", [group("paper", rect(x, y, w, 22, 11), fill("paper"))], at=(x, y), opacity=keys((26 + 4 * k, 0), (34 + 4 * k, 100))) for k, (x, y, w) in enumerate(words)]], 125)
    # 4. connect and schedule: posts drop into the days
    days = [(134 + c * 66, 198 + r * 62) for r in range(2) for c in range(3)]; posts = (0, 2, 4)
    save(out, "schedule", [disc(), layer("page", [group("ink", rect(200, 206, 236, 224, 34), stroke("ink", 12)), group("paper", rect(200, 206, 236, 224, 34), fill("paper"))], scale=pop(0, 105)),
        layer("top", [group("ink", poly([(90, 154), (310, 154)]), trim(14, 36), stroke("ink", 12)), group("ink", poly([(148, 78), (148, 112)]), stroke("ink", 14)), group("ink", poly([(252, 78), (252, 112)]), stroke("ink", 14))], opacity=keys((12, 0), (18, 100))),
        *[layer(f"day {k}", [group("line", oval(x, y, 20), fill("line"))], at=(x, y), scale=grow(20 + 3 * k)) for k, (x, y) in enumerate(days)],
        *[layer(f"post {k}", [play(x, y, 11), group("brand" if n % 2 == 0 else "accent", rect(x, y, 46, 50, 14), fill("brand" if n % 2 == 0 else "accent"))], at=(x, y), scale=pop(46 + 14 * n)) for n, k in enumerate(posts) for x, y in [days[k]]]], 115)
    # 5. ready: the finished reel is ticked, with two more behind it
    side = lambda s: layer(f"next {s}", [group("line", rect(200, 200, 142, 208, 30), fill("line"))], pos=keys((20, [200, 200, 0]), (48, [200 + s * 72, 206, 0]), ease={"i": {"x": .2, "y": 1}, "o": {"x": .3, "y": 0}}), rot=keys((20, 0), (48, s * 11)))
    save(out, "ready", [disc(), side(-1), side(1), layer("reel", [play(200, 186, 38), group("brand", rect(200, 196, 164, 238, 34), fill("brand"))], scale=pop(0, 106)),
        layer("tick", [group("paper", poly([(246, 292), (264, 310), (298, 272)]), trim(66, 86), stroke("paper", 14)), group("accent", oval(272, 290, 98), fill("accent")), group("tint", oval(272, 290, 120), fill("tint"))], at=(272, 290), scale=pop(48))], 110)

if __name__ == "__main__":
    {"openpace": openpace, "reelfarm": reelfarm}[sys.argv[1]](sys.argv[2])
