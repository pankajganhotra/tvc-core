import assert from "node:assert/strict";
import { test } from "node:test";
import { checkLesson, loadLessons } from "./lessons";

const t = (en: string) => ({ en });
const valid = () => ({
  schemaVersion: 1,
  id: "demo",
  series: "history-in-60-seconds",
  title: t("Demo"),
  hook: t("Hook"),
  era: t("Era"),
  when: { sortYear: -261, label: t("c. 261 BCE") },
  place: t("Place"),
  tags: ["demo"],
  cards: Array.from({ length: 6 }, (_, i) => ({ heading: t(`H${i}`), body: t("Body"), sourceIds: ["s1"] })),
  quiz: Array.from({ length: 3 }, () => ({ question: t("Q?"), options: [t("a"), t("b"), t("c")], answerIndex: 1, explain: t("x") })),
  sources: [
    { id: "s1", title: "A", publisher: "P", url: "https://a.example/x", accessed: "2026-12-18" },
    { id: "s2", title: "B", publisher: "P", url: "https://b.example/y", accessed: "2026-12-18" },
  ],
  factCheck: { status: "passed", checkedOn: "2026-12-18", method: "m", notes: [] },
  short: { title: t("T"), beats: Array.from({ length: 5 }, () => ({ say: t("Line"), caption: t("Cap") })), question: t("Q?") },
});

test("a valid lesson has no problems", () => assert.deepEqual(checkLesson(valid(), "demo"), []));

test("rejects fewer than 2 sources, unknown source refs and Hindi text", () => {
  const l = valid();
  l.sources = [l.sources[0]];
  l.cards[0].sourceIds = ["s9"];
  assert.ok(checkLesson(l).some((e) => e.startsWith("sources")));
  const m = valid();
  m.cards[0].sourceIds = ["s9"];
  assert.ok(checkLesson(m).includes("cards.0: unknown source s9"));
  const h = valid();
  (h.title as Record<string, string>).hi = "अशोक";
  assert.ok(checkLesson(h).length > 0, "English only: a hi field is rejected");
});

test("rejects unfinished fact-check, wrong answer index, too many cards and a Short over 60 s", () => {
  const l = valid();
  l.factCheck.status = "pending";
  l.quiz[0].answerIndex = 3;
  assert.ok(checkLesson(l).includes("factCheck.status is pending"));
  assert.ok(checkLesson(l).includes("quiz.0: answerIndex out of range"));
  const c = valid();
  c.cards = [...c.cards, ...c.cards];
  assert.ok(checkLesson(c).some((e) => e.startsWith("cards")));
  const s = valid();
  s.short.beats[0].say.en = "word ".repeat(160);
  assert.ok(checkLesson(s).some((e) => e.startsWith("short.en")));
});

test("every committed History in 60 Seconds lesson passes", () => {
  const lessons = loadLessons();
  assert.ok(lessons.length >= 10, `expected 10 lessons, found ${lessons.length}`);
  for (const { file, raw } of lessons) assert.deepEqual(checkLesson(raw, file.replace(/\.json$/, "")), [], file);
});
