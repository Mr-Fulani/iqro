"use client";

import type { TajweedAyah, TajweedFragment, TajweedReference } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import { findTajweedWord, joinedParts, ruleOccurrences, ruleText, wordSpan, type TajweedSelection } from "../lib/tajweed";
import { ruleLabel, wordRulesKey } from "../lib/tajweed-rules";
import { WordAudio, type StandInVoice } from "./TajweedAudio";
import { HighlightedWord, Letters, TajweedDialog } from "./TajweedParts";
import { NamesSwitch, RuleCard, useTajweedNames } from "./TajweedRuleCard";

type TajweedCardProps = {
  reference: TajweedReference;
  ayahs: TajweedAyah[];
  selection: TajweedSelection;
  /** Where the rule occurrences come from: the Mushaf page or one ayah. */
  scope: "page" | "ayah";
  recitationId: string | null;
  /** The voices for a word the reciter has no timing of. */
  fallbackVoices?: StandInVoice[];
  /** «Select from here»: the word becomes the selection; the card closes. */
  onSelectWord?: (verseKey: string, position: number) => void;
  onSelect: (selection: TajweedSelection) => void;
  onClose: () => void;
};

function fragmentGroups(fragments: readonly TajweedFragment[]): TajweedFragment[] {
  const seen = new Set<string>();
  return fragments.filter((fragment) => {
    const key = `${fragment.code}|${fragment.variant ?? ""}`;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

/**
 * The tajweed card: a bottom sheet on a phone, a dialog on a wide screen. It
 * explains a tapped word (a card per rule in it: how to read first, the reason
 * folded; the word's audio) or one rule from the legend with its occurrences.
 */
export default function TajweedCard({
  reference,
  ayahs,
  selection,
  scope,
  recitationId,
  fallbackVoices,
  onSelectWord,
  onSelect,
  onClose,
}: TajweedCardProps) {
  const { formatNumber, locale, t } = useI18n();
  const names = useTajweedNames();
  const selectionKey = selection.kind === "word" ? `${selection.verseKey}#${selection.position}` : selection.code;
  const found = selection.kind === "word" ? findTajweedWord(ayahs, selection.verseKey, selection.position) : null;
  const rule = selection.kind === "rule" ? ruleText(reference, selection.code, locale) : null;
  const wordRules = found
    ? fragmentGroups(found.word.rules).filter((fragment) => ruleText(reference, fragment.code, locale))
    : [];
  const title = selection.kind === "word"
    ? t(`tajweed.wordRules.${wordRulesKey(locale, wordRules.length)}`, { count: formatNumber(wordRules.length) })
    : ruleLabel(reference, selection.code, locale, names) || t("tajweed.ruleTitle");

  return (
    <TajweedDialog
      title={title}
      focusKey={selectionKey}
      onClose={onClose}
      testId="tajweed-card"
    >
      <NamesSwitch />
      {found && (
        <>
          <p className="tajweed-word">
            <HighlightedWord reference={reference} text={found.word.text} fragments={found.word.rules} />
            <small dir="ltr">{found.ayah.verse_key}</small>
          </p>
          {/* First, so a long explanation does not push them out of sight. */}
          {/* Every word card has its listen button. */}
          <WordAudio
            key={`${found.ayah.verse_key}#${found.word.position}`}
            recitationId={recitationId}
            verseKey={found.ayah.verse_key}
            position={found.word.position}
            span={wordSpan(found.ayah, found.word)}
            fallbackVoices={fallbackVoices}
            onSelectFrom={onSelectWord ? () => onSelectWord(found.ayah.verse_key, found.word.position) : undefined}
          />
          {wordRules.map((fragment) => (
            <RuleCard
              key={`${fragment.code}-${fragment.variant ?? ""}`}
              reference={reference}
              code={fragment.code}
              variant={fragment.variant}
              whyTitle={t("tajweed.whyHere")}
              letters={<Letters parts={joinedParts(found.ayah, found.word, fragment)} reference={reference} />}
            />
          ))}
        </>
      )}

      {selection.kind === "rule" && rule && (
        <RuleCard reference={reference} code={rule.code} whyTitle={t("tajweed.whenApplies")}>
          <h4>{scope === "page" ? t("tajweed.occurrencesPage") : t("tajweed.occurrencesAyah")}</h4>
          <ul className="tajweed-occurrences">
            {ruleOccurrences(ayahs, rule.code).map((parts) => (
              <li key={`${parts[0].verseKey}-${parts[0].word.position}`}>
                <button
                  type="button"
                  onClick={() => onSelect({ kind: "word", verseKey: parts[0].verseKey, position: parts[0].word.position })}
                >
                  <Letters parts={parts} reference={reference} />
                  <small>{parts[0].verseKey}</small>
                </button>
              </li>
            ))}
          </ul>
        </RuleCard>
      )}

      {reference.review_status === "pending_teacher_review" && (
        <p className="tajweed-review-note">{t("tajweed.reviewNote")}</p>
      )}
    </TajweedDialog>
  );
}
