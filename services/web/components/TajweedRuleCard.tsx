"use client";

import { useId, useState, useSyncExternalStore, type ReactNode } from "react";
import type { TajweedReference } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import { localizedText, ruleText } from "../lib/tajweed";
import { countDots, countsLabel, readTajweedNames, subscribeTajweedNames, writeTajweedNames, type TajweedNames } from "../lib/tajweed-rules";
import { colorStyle, Explanation } from "./TajweedParts";
import "./tajweed-rules.css";

/* Tajweed for beginners: the rule card, the names switch, family icons and duration dots. */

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
