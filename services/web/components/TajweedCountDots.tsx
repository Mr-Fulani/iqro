"use client";

import { useI18n } from "../lib/i18n-context";
import { countDots, countsLabel } from "../lib/tajweed-rules";
import "./tajweed-counts.css";

/** How long a lengthening is held: six dots, filled for its counts, in the current tajweed colour. */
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
