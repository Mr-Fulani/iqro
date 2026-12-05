"use client";

import {
  useEffect,
  useId,
  useRef,
  useState,
  useSyncExternalStore,
  type CSSProperties,
  type KeyboardEvent,
  type ReactNode,
  type RefObject,
} from "react";
import type { TajweedFragment, TajweedReference } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import {
  arabicParts,
  countDots,
  countsLabel,
  highlightRuns,
  joinedRuns,
  localizedText,
  readTajweedNames,
  ruleText,
  subscribeTajweedNames,
  writeTajweedNames,
  type TajweedNames,
  type TajweedPart,
} from "../lib/tajweed";

/* Pieces of the tajweed cards: the word card, the rule card and the breakdown. */

type ColorStyle = CSSProperties & { "--tajweed-color": string };

export function colorStyle(color: string): ColorStyle {
  return { "--tajweed-color": color };
}

export function Letters({ parts, reference }: { parts: TajweedPart[]; reference: TajweedReference }) {
  return (
    <span className="tajweed-letters" dir="rtl" lang="ar">
      {parts.map((part, index) => (
        <span key={`${part.verseKey}-${part.word.position}`}>
          {index > 0 && " "}
          {joinedRuns(highlightRuns(part.word.text, [part.fragment])).map((run, runIndex) => run.code ? (
            <mark
              key={runIndex}
              style={colorStyle(reference.rules.find((rule) => rule.code === run.code)?.color ?? "currentColor")}
            >
              {run.text}
            </mark>
          ) : run.text)}
        </span>
      ))}
    </span>
  );
}

/** An explanation whose Arabic examples keep their own direction and font. */
export function Explanation({ text }: { text: string }) {
  return (
    <p>
      {arabicParts(text).map((part, index) => part.arabic
        ? <bdi key={index} className="tajweed-inline-arabic" lang="ar">{part.text}</bdi>
        : part.text)}
    </p>
  );
}

/** The reader's choice of plain names or terms, shared by every chip and card. */
export function useTajweedNames(): TajweedNames {
  return useSyncExternalStore(subscribeTajweedNames, readTajweedNames, () => "simple");
}

/** «Простые / Термины»: how chips and cards name the rules. */
export function NamesSwitch() {
  const { t } = useI18n();
  const names = useTajweedNames();
  return (
    <div className="tajweed-names" role="radiogroup" aria-label={t("tajweed.namesLabel")} data-testid="tajweed-names">
      {(["simple", "terms"] as const).map((value) => (
        <button
          key={value}
          type="button"
          role="radio"
          aria-checked={names === value}
          onClick={() => writeTajweedNames(value)}
        >
          {t(value === "simple" ? "tajweed.namesSimple" : "tajweed.namesTerms")}
        </button>
      ))}
    </div>
  );
}

const FAMILY_ICONS: Record<string, string> = {
  madd: "M3 12h17m-5-5 5 5-5 5",
  nasal: "M3 8h10a2.5 2.5 0 1 0-2.5-2.5M3 12h15a2.5 2.5 0 1 1-2.5 2.5M3 16h6",
  qalqalah: "M5 10v4M9.5 6v12M14 9v6M18.5 4v16",
  silent: "M4 9.5v5h3.5l4.5 4v-13l-4.5 4H4ZM16 9.5l5 5m0-5-5 5",
};

/** A family's icon on a disc of the current tajweed colour. */
export function FamilyBadge({ family }: { family: string | undefined }) {
  return (
    <span className="tajweed-family-badge" aria-hidden="true">
      <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
        <path d={FAMILY_ICONS[family ?? ""] ?? "M12 5v14M5 12h14"} />
      </svg>
    </span>
  );
}

/** How long a lengthening is held: six dots, filled for its counts. */
export function CountDots({ counts }: { counts: readonly number[] }) {
  const { t } = useI18n();
  const label = countsLabel(counts);
  return (
    <span className="tajweed-counts" role="img" aria-label={t("tajweed.counts", { counts: label })}>
      {countDots(counts).map((dot, index) => <i key={index} data-dot={dot} />)}
      <b>{label}</b>
    </span>
  );
}

/**
 * One rule for a beginner, tinted with the rule's colour in the Mushaf: its
 * family, how to read in plain words, the term in small print, and the reason,
 * folded until asked for. With «Термины» the term comes first.
 */
export function RuleCard({
  reference,
  code,
  variant,
  whyTitle,
  letters,
  step,
  children,
}: {
  reference: TajweedReference;
  code: string;
  variant?: string;
  /** «Почему здесь» of a word, «Когда действует» of a rule. */
  whyTitle: string;
  /** The word with the rule's letters coloured, shown with the reason. */
  letters?: ReactNode;
  step?: number;
  /** What follows the card's texts: the places of a rule. */
  children?: ReactNode;
}) {
  const { locale, t } = useI18n();
  const names = useTajweedNames();
  const [open, setOpen] = useState(false);
  const detailId = useId();
  const text = ruleText(reference, code, locale, variant);
  if (!text) return null;
  return (
    <section
      className={step ? "tajweed-rule tajweed-step" : "tajweed-rule"}
      style={colorStyle(text.color)}
      data-rule={code}
      data-names={names}
      data-step={step}
    >
      <p className="tajweed-rule-family">
        <FamilyBadge family={text.family?.code} />
        <span>{text.family ? localizedText(text.family.name, locale) : ""}</span>
        {text.counts.length > 0 && <CountDots counts={text.counts} />}
      </p>
      <h3 className="tajweed-rule-name">
        {text.name}
        {text.variantName && ` · ${text.variantName}`}
        {text.arabicName !== text.name && <> · <bdi lang="ar">{text.arabicName}</bdi></>}
      </h3>
      <div className="tajweed-rule-how"><Explanation text={text.simpleHow || text.how} /></div>
      <button
        type="button"
        className="tajweed-rule-more"
        aria-expanded={open}
        aria-controls={detailId}
        onClick={() => setOpen((value) => !value)}
      >
        {whyTitle}
        <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d="m6 9 6 6 6-6" />
        </svg>
      </button>
      {open && (
        <div className="tajweed-rule-detail" id={detailId}>
          {letters && <p>{letters}</p>}
          <Explanation text={text.why} />
          {text.simpleHow && (
            <>
              <h4>{t("tajweed.howDetail")}</h4>
              <Explanation text={text.how} />
            </>
          )}
        </div>
      )}
      {children}
    </section>
  );
}

/** A word with the letters of its rules in their Mushaf colours. */
export function HighlightedWord({
  reference,
  text,
  fragments,
}: {
  reference: TajweedReference;
  text: string;
  fragments: readonly TajweedFragment[];
}) {
  return (
    <span dir="rtl" lang="ar">
      {joinedRuns(highlightRuns(text, fragments)).map((run, index) => run.code ? (
        <mark key={index} style={colorStyle(reference.rules.find((item) => item.code === run.code)?.color ?? "currentColor")}>
          {run.text}
        </mark>
      ) : run.text)}
    </span>
  );
}

/**
 * The sheet the tajweed cards open in: a bottom sheet on a phone, a dialog on a
 * wide screen. Esc, a tap on the shade and, on a touch screen, a swipe down
 * from the handle close it; focus returns to the opener.
 * The title takes focus when the sheet opens and whenever `focusKey` changes.
 * Content that closes the sheet itself calls `close()` on `dialogRef`.
 */
export function TajweedDialog({
  title,
  focusKey,
  onClose,
  onKeyDown,
  className,
  testId,
  dialogRef,
  children,
}: {
  title: ReactNode;
  focusKey: string;
  onClose: () => void;
  onKeyDown?: (event: KeyboardEvent<HTMLDialogElement>) => void;
  className?: string;
  testId: string;
  dialogRef?: RefObject<HTMLDialogElement | null>;
  children: ReactNode;
}) {
  const { direction, locale, t } = useI18n();
  const own = useRef<HTMLDialogElement | null>(null);
  const dialog = dialogRef ?? own;
  const heading = useRef<HTMLHeadingElement | null>(null);
  const opener = useRef<Element | null>(null);
  const drag = useRef<{ pointer: number; startY: number; offset: number } | null>(null);
  const titleId = useId();

  useEffect(() => {
    const element = dialog.current;
    opener.current = document.activeElement;
    if (element && !element.open) element.showModal();
    return () => {
      const previous = opener.current;
      if (previous instanceof HTMLElement && previous.isConnected) previous.focus({ preventScroll: true });
    };
  }, [dialog]);

  useEffect(() => {
    heading.current?.focus({ preventScroll: true });
  }, [focusKey]);

  return (
    <dialog
      ref={dialog}
      className={className ? `tajweed-sheet ${className}` : "tajweed-sheet"}
      lang={locale}
      dir={direction}
      aria-labelledby={titleId}
      onClose={onClose}
      onClick={(event) => {
        if (event.target === event.currentTarget) dialog.current?.close();
      }}
      // The card opens after its lazy chunk loads, so the click's activation has
      // expired and Chrome would spend the first Esc on a cancel request.
      onKeyDown={(event) => {
        if (event.key !== "Escape") {
          onKeyDown?.(event);
          return;
        }
        event.preventDefault();
        dialog.current?.close();
      }}
      data-testid={testId}
    >
      <div
        className="tajweed-sheet-head"
        // Like the app's bottom sheet: dragging the handle down far enough closes it.
        onPointerDown={(event) => {
          if (event.pointerType === "mouse" || (event.target as Element).closest("button")) return;
          event.currentTarget.setPointerCapture(event.pointerId);
          drag.current = { pointer: event.pointerId, startY: event.clientY, offset: 0 };
        }}
        onPointerMove={(event) => {
          const current = drag.current;
          const element = dialog.current;
          if (!current || current.pointer !== event.pointerId || !element) return;
          current.offset = Math.max(0, event.clientY - current.startY);
          element.style.transform = `translateY(${current.offset}px)`;
        }}
        onPointerUp={(event) => {
          const current = drag.current;
          const element = dialog.current;
          drag.current = null;
          if (!current || current.pointer !== event.pointerId || !element) return;
          element.style.transform = "";
          if (current.offset > Math.min(120, element.offsetHeight / 4)) element.close();
        }}
        onPointerCancel={() => {
          drag.current = null;
          if (dialog.current) dialog.current.style.transform = "";
        }}
        data-testid="tajweed-sheet-handle"
      >
        <span className="tajweed-sheet-handle" aria-hidden="true" />
        <button
          type="button"
          className="tajweed-sheet-close"
          onClick={() => dialog.current?.close()}
          aria-label={t("common.close")}
        >
          ×
        </button>
      </div>
      <h2 id={titleId} ref={heading} tabIndex={-1} className="tajweed-sheet-title">
        {title}
      </h2>
      {children}
    </dialog>
  );
}
