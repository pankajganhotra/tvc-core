// Lesson-engine contract v1 (Past Minute and later lesson apps). Mirrors content/past-minute/lesson.schema.json,
// plus the cross-field rules a JSON Schema can't express. `pnpm check` runs it over every lesson file.
import fs from "node:fs";
import path from "node:path";
import { z } from "zod";

// Hindi strings may hold digits and symbols (years, "3.1416") but never Latin letters.
const LATIN = /[A-Za-z]/;
const text = z.strictObject({
  en: z.string().min(1),
  // English is the default (TVC-247); Hindi is an optional translation.
  hi: z.string().min(1).refine((s) => !LATIN.test(s), "hi must be Devanagari, no Latin letters").optional(),
});
const sourceRef = z.string().regex(/^s[0-9]+$/);
const isoDate = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);

export const lessonSchema = z.strictObject({
  schemaVersion: z.literal(1),
  id: z.string().regex(/^[a-z0-9]+(-[a-z0-9]+)*$/),
  series: z.literal("past-minute"),
  title: text,
  hook: text,
  era: text,
  when: z.strictObject({ sortYear: z.number().int(), label: text }),
  place: text,
  tags: z.array(z.string().regex(/^[a-z0-9-]+$/)).min(1),
  cards: z.array(z.strictObject({ heading: text, body: text, sourceIds: z.array(sourceRef).min(1) })).min(6).max(8),
  quiz: z
    .array(
      z.strictObject({
        question: text,
        options: z.array(text).min(3).max(4),
        answerIndex: z.number().int().min(0).max(3),
        explain: text,
      }),
    )
    .length(3),
  sources: z
    .array(
      z.strictObject({
        id: sourceRef,
        title: z.string().min(1),
        publisher: z.string().min(1),
        url: z.string().url().startsWith("https://"),
        accessed: isoDate,
      }),
    )
    .min(2),
  factCheck: z.strictObject({
    status: z.enum(["passed", "failed", "pending"]),
    checkedOn: isoDate,
    method: z.string().min(1),
    notes: z.array(z.string()),
  }),
  short: z.strictObject({
    title: text,
    beats: z.array(z.strictObject({ say: text, caption: text })).min(5).max(9),
    question: text,
  }),
});

export type Lesson = z.infer<typeof lessonSchema>;

const words = (s?: string) => (s ? s.trim().split(/\s+/).length : 0);
// ~2.6 spoken words a second; the Short must fit in 60 s with the closing question.
export const MAX_SHORT_WORDS = 150;
export const MAX_CAPTION_WORDS = 8;

/** Returns a list of problems; empty means the lesson is publishable. */
export function checkLesson(raw: unknown, fileId?: string): string[] {
  const parsed = lessonSchema.safeParse(raw);
  if (!parsed.success) return parsed.error.issues.map((i) => `${i.path.join(".")}: ${i.message}`);
  const l = parsed.data;
  const errs: string[] = [];
  if (fileId && l.id !== fileId) errs.push(`id ${l.id} does not match file name ${fileId}`);
  const ids = new Set(l.sources.map((s) => s.id));
  if (ids.size !== l.sources.length) errs.push("duplicate source ids");
  if (new Set(l.sources.map((s) => s.url)).size < 2) errs.push("needs at least 2 distinct source URLs");
  l.cards.forEach((c, i) =>
    c.sourceIds.forEach((s) => ids.has(s) || errs.push(`cards.${i}: unknown source ${s}`)),
  );
  l.quiz.forEach((q, i) => {
    if (q.answerIndex >= q.options.length) errs.push(`quiz.${i}: answerIndex out of range`);
  });
  if (l.factCheck.status !== "passed") errs.push(`factCheck.status is ${l.factCheck.status}`);
  for (const lang of ["en", "hi"] as const) {
    const n = l.short.beats.reduce((a, b) => a + words(b.say[lang]), 0) + words(l.short.question[lang]);
    if (n > MAX_SHORT_WORDS) errs.push(`short.${lang}: ${n} spoken words, max ${MAX_SHORT_WORDS}`);
    l.short.beats.forEach((b, i) => {
      if (words(b.caption[lang]) > MAX_CAPTION_WORDS) errs.push(`short.beats.${i}.caption.${lang}: over ${MAX_CAPTION_WORDS} words`);
    });
  }
  return errs;
}

export function lessonDir(series = "past-minute") {
  return path.join(process.env.REGISTRY_DIR ?? ".", "content", series, "lessons");
}

export function loadLessons(series = "past-minute"): { file: string; raw: unknown }[] {
  const dir = lessonDir(series);
  if (!fs.existsSync(dir)) return [];
  return fs
    .readdirSync(dir)
    .filter((f) => f.endsWith(".json"))
    .sort()
    .map((f) => ({ file: f, raw: JSON.parse(fs.readFileSync(path.join(dir, f), "utf8")) }));
}
