# Kafila Run · Instagram (organic)

Organic content for **[@thevibecoder.co.in](https://www.instagram.com/thevibecoder.co.in/)**. No paid ads yet.
Goal: get Android testers for Kafila Run and grow the TVC account.

- `posts.json`: calendar, slide copy, captions, hashtag sets, alt text (source of truth)
- `render.mjs`: renders `out/` with headless Chrome + ffmpeg. `node render.mjs` (all) or `node render.mjs 04-beat-147`
- `assets/`: gameplay shots (from `~/Projects/kafila-run/.playwright-mcp`), icon, Fredoka font (OFL)
- `out/`: upload-ready files. Grid posts 1080×1350, reels and stories 1080×1920

## Calendar (IST)

All 8 grid posts are **scheduled** on Instagram (2026-10-20, view/edit at instagram.com/scheduled_content/).
Stories, the reel's trending audio, the bio link and the highlight are manual in the phone app.

| # | Date | Time | Format | File(s) | Hook |
|---|------|------|--------|---------|------|
| 1 | Wed 21 Oct | 19:30 | Post | `01-teaser.png` | "The road is clear. For now." |
| 2 | Fri 23 Oct | 19:30 | Carousel ×5 | `02-reveal-1..5.png` | Reveal + how to play + tester CTA |
| – | Fri 23 Oct | after #2 | Story | `s1-poll.png` | Poll: Barricade vs Officer |
| 3 | Sun 25 Oct | 20:00 | Reel 13s | `03-reel-pov.mp4` (cover: `03-reel-pov-1.png`) | "POV: you're leading the march" |
| – | Sun 25 Oct | after #3 | Story | `s2-link.png` | Link sticker → app page |
| 4 | Tue 27 Oct | 19:30 | Post | `04-beat-147.png` | Score challenge |
| – | Tue 27 Oct | after #4 | Story | `s3-score.png` | Question sticker: best score |
| 5 | Thu 29 Oct | 19:30 | Post | `05-no-ads.png` | No ads / offline |
| 6 | Sat 31 Oct | 19:30 | Carousel ×4 | `06-behind-the-build-1..4.png` | Built by one dev with AI |
| 7 | Mon 2 Nov | 20:00 | Post | `07-meme-monday.png` | Meme |
| 8 | Wed 4 Nov | 19:30 | Post | `08-testers.png` | Tester call |

Captions, hashtags (`tags` → `hashtags` sets) and alt text per post are in `posts.json`.
Put hashtags in the caption (end), not a comment. 8–12 per post.

## One-time profile setup

- **Bio link:** `https://www.thevibecoder.co.in/apps/kafila-run` (switch to the TVC homepage once more apps are promoted)
- **Bio:** `TVC - TheVibeCoder · indie apps & games built with AI 🛠️ · Now testing: Kafila Run 🚩`
- **Highlights:** "Kafila Run" (stories s1–s3, use `03-reel-pov-6.png` as cover)

## Posting each item (Claude in Chrome)

1. instagram.com → **Create** → Post → select file(s) from `out/` in order
2. Crop: **Original** (4:5 for posts, 9:16 for reel) → no filter
3. Paste caption + hashtags from `posts.json`
4. Advanced settings → **Accessibility** → paste `alt`
5. Reel only: add a trending track from the IG audio library, pick slide 1 as cover
6. Stories: upload the PNG, then add the sticker named in its `sub` inside the dashed box
7. Share. Reply to every comment in the first hour

## Rules

- Light-hearted, cartoon street-march satire. No real people, parties, events or politics in copy, comments or replies.
- Only claim what is true in `apps/kafila-run/app.json` (privacy, offline, Android only, testing).
- Post #4 promises to reshare every score above 147: keep that promise or edit the caption.
- Edit copy in `posts.json`, re-run `render.mjs`, never hand-edit the PNGs.
