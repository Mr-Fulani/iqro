"use client";

import { useEffect, useRef, useState } from "react";
import type { TajweedAyah, TajweedReference } from "../lib/api";
import { useI18n } from "../lib/i18n-context";
import { localizedText, ruleOccurrences } from "../lib/tajweed";
import { legendSections, ruleLabel } from "../lib/tajweed-rules";
import { colorStyle } from "./TajweedParts";
import { FamilyBadge, NamesSwitch, useTajweedNames } from "./TajweedRuleCard";

type TajweedLegendProps = {
  reference: TajweedReference;
  codes: readonly string[];
  /** The ayahs the chips count their rules in. */
  ayahs: readonly TajweedAyah[];
  title: string;
  onSelectRule: (code: string) => void;
};

/**
 * The tajweed rules found on a page or in an ayah: a section per family with
 * one plain line of what the family asks for, and a chip per rule with how
 * often it occurs. Where the chips scroll in one row (the phone reader),
 * `data-overflow` marks the edges with more chips behind them, and the row
 * fades there instead of cutting a chip off.
 */
export function TajweedLegend({ reference, codes, ayahs, title, onSelectRule }: TajweedLegendProps) {
  const { direction, formatNumber, locale } = useI18n();
  const names = useTajweedNames();
  const sections = legendSections(reference, codes);
  const chips = sections.reduce((total, section) => total + section.rules.length, 0);
  const list = useRef<HTMLDivElement | null>(null);
  const [overflow, setOverflow] = useState("");

  useEffect(() => {
    const element = list.current;
    if (!element) return;
    const update = () => {
      const hidden = element.scrollWidth - element.clientWidth;
      // In RTL scrollLeft runs from 0 to a negative value.
      const scrolled = Math.abs(element.scrollLeft);
      setOverflow(hidden <= 1 ? "" : [scrolled > 1 ? "start" : "", scrolled < hidden - 1 ? "end" : ""]
        .filter(Boolean).join(" "));
    };
    update();
    element.addEventListener("scroll", update, { passive: true });
    const observer = new ResizeObserver(update);
    observer.observe(element);
    return () => {
      element.removeEventListener("scroll", update);
      observer.disconnect();
    };
  }, [chips, names]);

  if (!chips) return null;
  return (
    <section className="tajweed-legend" aria-label={title} lang={locale} dir={direction} data-testid="tajweed-legend">
      <div className="tajweed-legend-head">
        <p className="tajweed-legend-title">{title}</p>
        <NamesSwitch />
      </div>
      <div className="tajweed-legend-list" ref={list} data-overflow={overflow || undefined}>
        {sections.map(({ family, rules }) => (
          <section
            className="tajweed-family"
            key={family?.code ?? ""}
            style={family ? colorStyle(family.color) : undefined}
            data-family={family?.code}
          >
            {family && (
              <h4 className="tajweed-family-head">
                <FamilyBadge family={family.code} />
                <span><b>{localizedText(family.name, locale)}</b> — {localizedText(family.summary, locale)}</span>
              </h4>
            )}
            <ul>
              {rules.map((rule) => (
                <li key={rule.code}>
                  <button
                    type="button"
                    className="tajweed-chip"
                    style={colorStyle(rule.color)}
                    onClick={() => onSelectRule(rule.code)}
                    aria-haspopup="dialog"
                    data-rule={rule.code}
                  >
                    <span className="tajweed-dot" aria-hidden="true" />
                    <span className="tajweed-chip-name">{ruleLabel(reference, rule.code, locale, names)}</span>
                    <span className="tajweed-chip-count">{formatNumber(ruleOccurrences(ayahs, rule.code).length)}</span>
                  </button>
                </li>
              ))}
            </ul>
          </section>
        ))}
      </div>
    </section>
  );
}
