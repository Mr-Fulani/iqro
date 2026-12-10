// Draws the notes blocks of a thematic lesson (docs/courses/README.md, «Конспект») as
// plain server HTML: text only, no innerHTML, no client JS. Written without JSX so that
// `node --test` can render it. A «!» or «?» note opens with the HTML popover: the browser
// closes it on Escape and on a tap outside, with no script of ours.

import { createElement, Fragment, type ReactNode } from "react";

import { noteLinkPath, type NoteBlock, type Segment, type SegmentNote } from "./thematic-courses.ts";

export type CourseNotesLabels = {
  note: string;
  warning: string;
  help: string;
  close: string;
  newTab: string;
  ayah: string;
  hadith: string;
};

export type CourseNotesOptions = {
  /** Internal links get the language: `/{locale}/…`. */
  locale: string;
  /** Prefix of the notes' popover ids, unique among the notes of a page. */
  id?: string;
  /** Arabic runs in the interface font: the tajweed course in Arabic keeps its look. */
  plainArabic?: boolean;
  /**
   * The notes of a course topic as a summary, as in the app (course_note_sections.dart):
   * each `##` section a card of its own colour, evidences as plates, question numbers as chips.
   */
  sections?: boolean;
};

type Context = { labels: CourseNotesLabels; options: CourseNotesOptions; id: string };

/** «(№ 1862)», «(No. 1862–1863)», «(رقم 1862)» or the same without brackets. */
const QUESTION_NUMBER = /\((№|Nos?\.|رقم)\s(\d+(?:[–-]\d+)?)\)|(№|Nos?\.|رقم)\s(\d+(?:[–-]\d+)?)/g;

/** Text and question numbers («№ 1862», without brackets) in turn. */
export function splitQuestionNumbers(value: string): { text: string; number: boolean }[] {
  const parts: { text: string; number: boolean }[] = [];
  let start = 0;
  for (const match of value.matchAll(QUESTION_NUMBER)) {
    if (match.index > start) parts.push({ text: value.slice(start, match.index), number: false });
    parts.push({ text: `${match[1] ?? match[3]}\u00a0${match[2] ?? match[4]}`, number: true });
    start = match.index + match[0].length;
  }
  if (start < value.length) parts.push({ text: value.slice(start), number: false });
  return parts;
}

/** A segment that is a question number, drawn as a chip. */
type Piece = Segment & { number?: true };

/**
 * The line with its question numbers as pieces of their own. The server splits «رقم 1862»
 * into an Arabic run and the digits, so plain runs of one weight are searched together and
 * cut back at their own edges (the app's chipQuestionNumbers does the same).
 */
export function chipQuestionNumbers(items: Segment[]): Piece[] {
  const result: Piece[] = [];
  let index = 0;
  while (index < items.length) {
    const first = items[index]!;
    if (first.link || first.note) {
      result.push(first);
      index += 1;
      continue;
    }
    const run: Segment[] = [];
    while (index < items.length && !items[index]!.link && !items[index]!.note && !items[index]!.bold === !first.bold) {
      run.push(items[index]!);
      index += 1;
    }
    const value = run.map((item) => item.text).join("");
    const pieces = (from: number, to: number) => {
      let offset = 0;
      for (const item of run) {
        const start = Math.min(Math.max(from - offset, 0), item.text.length);
        const end = Math.min(Math.max(to - offset, 0), item.text.length);
        if (end > start) {
          const piece: Segment = { text: item.text.slice(start, end) };
          if (item.bold) piece.bold = true;
          if (item.lang) piece.lang = item.lang;
          result.push(piece);
        }
        offset += item.text.length;
      }
    };
    let position = 0;
    for (const match of value.matchAll(QUESTION_NUMBER)) {
      pieces(position, match.index);
      result.push({ text: `${match[1] ?? match[3]}\u00a0${match[2] ?? match[4]}`, number: true });
      position = match.index + match[0].length;
    }
    pieces(position, value.length);
  }
  return result;
}

function plain(value: string, item: Segment, context: Context): ReactNode {
  // Arabic runs keep their own direction inside a line of another script.
  return item.lang === "ar" && !context.options.plainArabic
    ? createElement("bdi", { lang: "ar", className: "course-notes-ar" }, value)
    : value;
}

function text(item: Piece, key: number, context: Context): ReactNode {
  if (item.number) return createElement("span", { key, className: "course-notes-num", dir: "auto" }, item.text);
  const content = plain(item.text, item, context);
  return item.bold
    ? createElement("strong", { key }, content)
    : createElement(Fragment, { key }, content);
}

/** The icon after a word and its popover: a heading, «Close» and the note's text. */
function mark(note: SegmentNote, key: number, id: string, context: Context): ReactNode {
  const { labels } = context;
  const label = note.kind === "warning" ? labels.warning : labels.help;
  return createElement(
    Fragment,
    { key },
    createElement(
      "button",
      {
        type: "button",
        className: `course-mark is-${note.kind}${context.options.sections ? " is-labelled" : ""}`,
        popoverTarget: id,
        "aria-label": label,
        title: label,
        "data-testid": "course-mark",
      },
      createElement("span", { "aria-hidden": true }, note.kind === "warning" ? "!" : "?"),
      context.options.sections
        ? createElement("span", { className: "course-mark-label", "aria-hidden": true }, label)
        : null,
    ),
    createElement(
      "span",
      {
        id,
        popover: "auto",
        className: `course-mark-popover is-${note.kind}`,
        role: "dialog",
        "aria-label": label,
        "data-testid": "course-mark-popover",
      },
      createElement(
        "span",
        { className: "course-mark-head" },
        createElement("strong", null, label),
        createElement(
          "button",
          {
            type: "button",
            className: "course-mark-close",
            popoverTarget: id,
            popoverTargetAction: "hide",
            "aria-label": labels.close,
            title: labels.close,
          },
          createElement("span", { "aria-hidden": true }, "×"),
        ),
      ),
      createElement(
        "span",
        { className: "course-mark-text" },
        ...note.text.map((item, index) => text(item, index, context)),
      ),
    ),
  );
}

/** One line: neighbouring segments of one link become one `<a>`. */
function line(segments: Segment[], context: Context, id: string): ReactNode[] {
  const items: Piece[] = context.options.sections ? chipQuestionNumbers(segments) : segments;
  const nodes: ReactNode[] = [];
  for (let index = 0; index < items.length; index += 1) {
    const item = items[index]!;
    if (item.note) {
      nodes.push(mark(item.note, index, `${id}-${index}`, context));
      continue;
    }
    if (!item.link) {
      nodes.push(text(item, index, context));
      continue;
    }
    const { href, kind } = item.link;
    const parts: ReactNode[] = [];
    let end = index;
    while (end < items.length && items[end]!.link?.href === href && !items[end]!.note) {
      parts.push(text(items[end]!, end, context));
      end += 1;
    }
    nodes.push(
      kind === "external"
        ? createElement(
          "a",
          { key: index, href, className: "course-notes-link", target: "_blank", rel: "noopener noreferrer" },
          ...parts,
          createElement("span", { className: "course-notes-external", "aria-hidden": true }, "↗"),
          createElement("span", { className: "sr-only" }, ` (${context.labels.newTab})`),
        )
        : createElement(
          "a",
          { key: index, href: `/${context.options.locale}${noteLinkPath(href)}`, className: "course-notes-link" },
          ...parts,
        ),
    );
    index = end - 1;
  }
  return nodes;
}

/** Lines of one block, a line break between them. */
function lines(items: Segment[][], context: Context, id: string): ReactNode[] {
  return items.flatMap((items, index) => [
    ...(index ? [createElement("br", { key: `br-${index}` })] : []),
    createElement(Fragment, { key: index }, ...line(items, context, `${id}-${index}`)),
  ]);
}

function block(item: NoteBlock, key: number, context: Context): ReactNode {
  const { dir } = item;
  const id = `${context.id}-${key}`;
  switch (item.type) {
    case "heading":
      return createElement("h3", { key, dir, className: "course-notes-heading" }, ...line(item.text, context, id));
    case "paragraph":
      return createElement("p", { key, dir }, ...lines(item.lines, context, id));
    case "list":
      return createElement(
        item.ordered ? "ol" : "ul",
        { key, dir, className: "course-notes-list" },
        ...item.items.map((entry, index) => createElement("li", { key: index }, ...line(entry, context, `${id}-${index}`))),
      );
    case "quote":
      return createElement(
        "figure",
        { key, dir, className: "course-notes-quote" },
        createElement("blockquote", null, ...lines(item.lines, context, id)),
        item.source === null
          ? null
          : createElement("figcaption", { dir: "auto" }, `— ${item.source}`),
      );
    case "note":
      return createElement(
        "aside",
        { key, dir, className: "course-notes-note" },
        createElement("strong", { className: "course-notes-note-label" }, context.labels.note),
        " ",
        ...lines(item.lines, context, id),
      );
  }
}

// ——— Sections of a course topic: the same rules as the app's course_note_sections.dart. ———

const ARABIC_LETTER = /[\u0600-\u06ff\u0750-\u077f\u08a0-\u08ff\ufb50-\ufdff\ufe70-\ufeff]/;
const STRONG_LETTER = /[A-Za-z\u00c0-\u024f\u0370-\u03ff\u0400-\u04ff\u0600-\u06ff\u0750-\u077f\u08a0-\u08ff\ufb50-\ufdff\ufe70-\ufeff]/;

/** The first strong letter decides, as the server decides a block's `dir`. */
function isArabic(value: string): boolean {
  const letter = STRONG_LETTER.exec(value)?.[0];
  return letter !== undefined && ARABIC_LETTER.test(letter);
}

const lineText = (items: Segment[]) => items.map((item) => item.text).join("");

/** A line that is all bold: the title of the quote after it. */
function isTitle(item: NoteBlock | undefined): item is Extract<NoteBlock, { type: "paragraph" }> {
  return item?.type === "paragraph" && item.lines.length === 1 && item.lines[0]!.length > 0
    && item.lines[0]!.every((segment) => segment.bold || (!segment.note && !segment.text.trim()));
}

/** A section: its heading (none for the text before the first one), blocks, number and colour. */
export type NoteSection = {
  heading: Extract<NoteBlock, { type: "heading" }> | null;
  blocks: NoteBlock[];
  /** «1», or «١» under an Arabic heading; numbered are headed sections only. */
  number: string | null;
  /** One of four colours in turn; null for «Evidences», a section with Arabic quotes. */
  accent: number | null;
};

const ARABIC_DIGITS = "٠١٢٣٤٥٦٧٨٩";

export function layoutNoteSections(blocks: NoteBlock[]): NoteSection[] {
  const sections: NoteSection[] = [];
  for (const item of blocks) {
    if (item.type === "heading") sections.push({ heading: item, blocks: [], number: null, accent: null });
    else {
      if (!sections.length) sections.push({ heading: null, blocks: [], number: null, accent: null });
      sections.at(-1)!.blocks.push(item);
    }
  }
  let coloured = 0;
  let numbered = 0;
  for (const item of sections) {
    const evidence = item.blocks.some((entry) => entry.type === "quote" && entry.lines.some((items) => isArabic(lineText(items))));
    if (evidence) continue;
    item.accent = coloured % 4;
    coloured += 1;
    if (!item.heading) continue;
    numbered += 1;
    item.number = item.heading.dir === "rtl"
      ? [...String(numbered)].map((digit) => ARABIC_DIGITS[Number(digit)]).join("")
      : String(numbered);
  }
  return sections;
}

/** A quote as it is drawn: Arabic lines, translation and «Ayah» if the Arabic opens with ﴿, else «Hadith». */
export function splitEvidence(item: Extract<NoteBlock, { type: "quote" }>) {
  const arabic = item.lines.filter((items) => isArabic(lineText(items)));
  const translation = item.lines.filter((items) => !isArabic(lineText(items)));
  const ayah = arabic.some((items) => lineText(items).trimStart().startsWith("﴿"));
  const kind: "ayah" | "hadith" | null = arabic.length ? (ayah ? "ayah" : "hadith") : null;
  return { arabic, translation, kind };
}

/** The title of the quote at `index`: the line of bold text just before it. */
export function evidenceTitle(blocks: NoteBlock[], index: number): Segment[] | null {
  const previous = blocks[index - 1];
  return isTitle(previous) ? previous.lines[0]! : null;
}

/** «Ayah» if its Arabic opens with ﴿, else «Hadith»; the Arabic large on a plate, the source last. */
function evidence(
  item: Extract<NoteBlock, { type: "quote" }>,
  title: Segment[] | null,
  key: number,
  context: Context,
): ReactNode {
  const id = `${context.id}-q${key}`;
  const { arabic, translation, kind } = splitEvidence(item);
  const ayah = kind === "ayah";
  return createElement(
    "figure",
    { key, dir: item.dir, className: `course-notes-evidence ${ayah ? "is-ayah" : "is-hadith"}` },
    arabic.length || title
      ? createElement(
        "div",
        { className: "course-notes-evidence-head" },
        arabic.length
          ? createElement("span", { className: "course-notes-kind" }, ayah ? context.labels.ayah : context.labels.hadith)
          : null,
        title ? createElement("strong", null, ...line(title, context, `${id}-t`)) : null,
      )
      : null,
    createElement(
      "blockquote",
      null,
      arabic.length
        ? createElement("p", { className: "course-notes-evidence-ar", dir: "rtl" }, ...lines(arabic, context, `${id}-a`))
        : null,
      translation.length
        ? createElement("p", { className: "course-notes-evidence-tr" }, ...lines(translation, context, `${id}-r`))
        : null,
    ),
    item.source
      ? createElement(
        "figcaption",
        { dir: isArabic(item.source) ? "rtl" : "ltr" },
        createElement("span", { className: "course-notes-book", "aria-hidden": true }),
        createElement("span", null, item.source),
      )
      : null,
  );
}

function section(item: NoteSection, key: number, context: Context): ReactNode {
  const id = `${context.id}-s${key}`;
  const body: ReactNode[] = [];
  item.blocks.forEach((entry, index) => {
    if (isTitle(entry) && item.blocks[index + 1]?.type === "quote") return;
    body.push(entry.type === "quote"
      ? evidence(entry, evidenceTitle(item.blocks, index), index, { ...context, id })
      : block(entry, index, { ...context, id }));
  });
  return createElement(
    "section",
    { key, className: `course-notes-section ${item.accent === null ? "is-evidence" : `is-c${item.accent}`}` },
    item.heading
      ? createElement(
        "div",
        { dir: item.heading.dir, className: "course-notes-section-head" },
        // The number beside the heading, not in it: the heading reads as the author wrote it.
        createElement("span", { className: "course-notes-badge", "aria-hidden": true }, item.number ?? ""),
        createElement("h3", { dir: item.heading.dir, className: "course-notes-section-title" }, ...line(item.heading.text, context, `${id}-h`)),
      )
      : null,
    ...body,
  );
}

export function renderCourseNotes(
  blocks: NoteBlock[],
  labels: CourseNotesLabels,
  options: CourseNotesOptions,
): ReactNode {
  const context = { labels, options, id: options.id ?? "course-note" };
  if (options.sections) {
    return createElement(
      "div",
      { className: "course-notes is-sections" },
      ...layoutNoteSections(blocks).map((item, index) => section(item, index, context)),
    );
  }
  return createElement(
    "div",
    { className: "course-notes" },
    ...blocks.map((item, index) => block(item, index, context)),
  );
}
