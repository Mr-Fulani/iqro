---
name: IQRO mobile
description: Existing emerald and gold Flutter design system for Quran reading and daily practice.
colors:
  light-primary: "#0B5D4A"
  light-on-primary: "#FFFFFF"
  light-primary-container: "#D9EEE7"
  light-on-primary-container: "#063E33"
  light-secondary: "#9A6D22"
  light-on-secondary: "#FFFFFF"
  light-background: "#F7F4EC"
  light-surface: "#FFFDF8"
  light-on-surface: "#17201D"
  light-error: "#BA1A1A"
  light-outline: "#CBC8BE"
  light-outline-variant: "#E4E0D6"
  light-ink: "#073E34"
  light-ink-soft: "#1E6657"
  light-sand: "#F5EAD5"
  light-lavender: "#ECE8F6"
  light-gold: "#C49647"
  light-panel-soft: "#EFEEE8"
  light-line: "#DCD8CE"
  dark-primary: "#91D7C3"
  dark-on-primary: "#00382C"
  dark-primary-container: "#0C5847"
  dark-on-primary-container: "#C4F4E4"
  dark-secondary: "#E7C27D"
  dark-on-secondary: "#402D00"
  dark-background: "#071A16"
  dark-surface: "#10221D"
  dark-on-surface: "#F2F2EA"
  dark-error: "#FFB4AB"
  dark-outline: "#75847E"
  dark-outline-variant: "#34473F"
  dark-ink: "#0A2B24"
  dark-ink-soft: "#17483D"
  dark-sand: "#332C21"
  dark-lavender: "#292735"
  dark-gold: "#E2B665"
  dark-panel-soft: "#172A24"
  dark-line: "#30443D"
typography:
  display-small:
    fontFamily: serif
    fontSize: 36px
    fontWeight: 600
    lineHeight: 1.1
  headline-medium:
    fontFamily: serif
    fontSize: 28px
    fontWeight: 600
    lineHeight: 1.15
  title-large:
    fontSize: 22px
    fontWeight: 700
    lineHeight: 1.25
  title-medium:
    fontSize: 17px
    fontWeight: 700
  body-large:
    fontSize: 16px
    lineHeight: 1.5
  body-medium:
    fontSize: 14px
    lineHeight: 1.45
  label-large:
    fontSize: 14px
    fontWeight: 700
  eyebrow:
    fontWeight: 800
    letterSpacing: 1.6px
rounded:
  card: 22px
  control: 16px
  list-icon: 14px
  snackbar: 14px
  dialog: 24px
  sheet-top: 28px
spacing:
  page-inline: 16px
  page-top: 8px
  page-bottom: 24px
  card-inset: 16px
  field-inset: 16px
  list-inline: 4px
  icon-gap: 12px
  eyebrow-bottom: 5px
components:
  filled-button-light:
    backgroundColor: "{colors.light-primary}"
    textColor: "{colors.light-on-primary}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
  filled-button-dark:
    backgroundColor: "{colors.dark-primary}"
    textColor: "{colors.dark-on-primary}"
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
  outlined-button:
    typography: "{typography.label-large}"
    rounded: "{rounded.control}"
  card-light:
    backgroundColor: "{colors.light-surface}"
    rounded: "{rounded.card}"
    padding: "{spacing.card-inset}"
  card-dark:
    backgroundColor: "{colors.dark-surface}"
    rounded: "{rounded.card}"
    padding: "{spacing.card-inset}"
  field-light:
    backgroundColor: "{colors.light-surface}"
    rounded: "{rounded.control}"
    padding: "{spacing.field-inset}"
  field-dark:
    backgroundColor: "{colors.dark-surface}"
    rounded: "{rounded.control}"
    padding: "{spacing.field-inset}"
  navigation:
    height: 72px
  list-icon:
    rounded: "{rounded.list-icon}"
    size: 44px
---

# Design System: IQRO mobile

## Overview

IQRO's confirmed visual identity is emerald and gold. Warm neutral surfaces, deep green reading panels, and serif headings give the existing application a quiet, readable character. Rounded native controls and clear iconography support daily use.

This document records the incumbent Flutter system, rather than proposing another identity. The sources of truth are `lib/core/theme/iqro_theme.dart` and `lib/core/design_system/iqro_widgets.dart`. The implemented Home and More composition also follows `lib/features/home/home_dashboard_cards.dart`, `lib/features/home/home_screen.dart`, `lib/core/design_system/iqro_action_grid.dart`, and `lib/features/more/more_screen.dart`. Current native phone screenshots in `.impeccable/review/` cover Home and More in both themes, including larger text. The incumbent core theme remains unchanged. No separate creative metaphor has been confirmed. This is documentation of the current implementation; final visual acceptance remains pending and is not implied by the screenshot record.

**Key Characteristics:**
- Emerald and gold identity in both light and dark themes.
- Serif display and section headings paired with native Material text.
- Tonal surfaces, fine borders, and limited resting elevation.
- Native Flutter controls with directional layout and scalable text.

## Colors

The palette combines emerald, gold, warm neutrals, and supporting sand and lavender panels. Frontmatter names are documentation aliases for the actual `ColorScheme` and `IqroColors` fields; they are not new Dart tokens.

### Primary

- **Emerald / pale emerald:** `primary` serves interactive emphasis; its `onPrimary` pairing supplies content contrast. Dark mode uses a pale primary above deep green surfaces.
- **Soft emerald panel:** `primaryContainer` and `onPrimaryContainer` provide selected navigation and status surfaces.
- **Deep emerald ink:** `ink` and `inkSoft` support darker branded panels. `ink` also backgrounds snackbars; it is not the default body text color.

### Secondary

- **Gold:** `secondary` is the Material secondary role; the separate `gold` extension accents symbols and decorative details. Preserve the distinction.
- **Sand and lavender:** supporting panel colors distinguish tools. These are existing supporting colors, not replacements for the emerald/gold identity.

### Neutral

- **Cream / deep green background:** scaffold canvas; `surface` provides cards and controls.
- **On-surface:** normal readable content. Obtain secondary text through the theme's inherited Material roles where existing widgets do so.
- **Soft panel:** an alternate quiet container.
- **Line:** card borders and dividers. Material `outline` and `outlineVariant` remain separate roles.
- **Error:** retain the explicit light/dark Material error colors for error states.

**The Theme Pairing Rule.** Resolve colors from the active `ColorScheme` or `context.iqroColors`; keep each foreground paired with its intended surface.

## Typography

`displaySmall` and `headlineMedium` explicitly request the platform `serif` family. Other documented roles inherit the native Material family from `ThemeData`; no custom body font is registered in the app's pubspec. Do not promise one named typeface across devices or scripts.

The frontmatter records only explicit overrides. Inherited weight, line height, tracking, and unspecified Material roles remain Flutter defaults. Values written as `px` are portable documentation units corresponding to Flutter logical pixels; native text scaling still applies.

- **Display small:** the incumbent serif display role, retained in the shared theme; the compact Home reading card now uses `titleLarge`.
- **Headline medium:** section headings through `IqroSectionHeader`.
- **Title large / medium:** substantial UI labels and tool titles.
- **Body large / medium:** reading metadata and explanatory text.
- **Label large:** filled and outlined button labels.
- **Eyebrow:** `labelSmall` with bold, spaced uppercase styling and bottom separation; normal uses primary, light uses white at 78% opacity. It is a small contextual label, not a replacement for body text.

## Layout

The verified operating context is an Android phone; tablets use `iqroTabletShortestSide` (600) and capped content widths (`iqroLandscapeContentWidth` 640, `homeTabletContentWidth` 1100). `IqroPage` wraps content in `SafeArea(bottom: false)` and normally a vertical `SingleChildScrollView`; dragging dismisses the keyboard. Default directional insets are defined in frontmatter. Root tabs add 76 logical pixels to the bottom safe area while the mini-player is expanded, otherwise 4, through `iqroRootTabPadding`. Every modal bottom sheet opens through `showIqroSheet`, never `showModalBottomSheet` directly: the sheet's content ends above the system navigation bar (three buttons on many phones) while its colour runs under the bar, and with the keyboard open only the keyboard is padded for.

`IqroTopBar` has a height of 64, or 72 with a subtitle. Its title and subtitle each occupy one line with ellipsis. List rows have a minimum height of 64. Buttons have a minimum size of 48 × 52, not a fixed text-clipping height.

Reuse directional start/end padding and alignment for Russian, English, Arabic, and Turkish. Cards containing translated labels must grow with content. `IqroActionGrid`, shared by Home features and More tools, builds rows at their natural content height and stretches sibling cards to the tallest card in each row. Gaps are 12 logical pixels. It uses one column below 300 logical pixels of available width or when scaled 16-point text exceeds 22; otherwise it uses two columns, or three at 720 and above. These are component-local layout thresholds, not a global tablet or desktop policy. There is no fixed card aspect ratio.

Home prayer and reading summaries stack their text and actions when their inner available width is below 280, or when scaled 16-point text exceeds 20. Other Home card titles wrap naturally; secondary feature and utility descriptions intentionally use at most two lines with ellipsis. A minimum row height never prevents growth for translated labels.

## Elevation & Depth

The core system uses tonal separation and thin borders. Cards and navigation have zero configured elevation; top bars suppress scrolled-under elevation. Cards, dialogs, and bottom sheets suppress surface tint. No reusable custom box-shadow scale is defined in these core files. Native Material components retain their inherited interaction and modal behavior.

Do not introduce a global shadow or animation system from an isolated screen effect. Native press, focus, disabled, and feedback states continue to come from Material unless a component explicitly overrides them.

## Shapes

The card radius belongs to `CardTheme` and `IqroCard`. Controls, list icon tiles, snackbars, dialogs, and top corners of sheets use their own frontmatter tokens. Preserve this distinction: the existing card radius is not a global radius for every surface.

`IqroCard` clips with `Clip.antiAlias` and uses a one logical pixel border from `line`, unless overridden. Tool panels and branded panels can intentionally use transparent borders. The IQRO logo retains its established arch artwork. The compact Home reading card no longer uses the earlier decorative reading-panel arch.

## Components

### Buttons

Filled and outlined buttons are native Material controls with strong labels and the control radius. Both use the minimum size described in Layout. Outlined buttons use the theme extension's `line` border. Text buttons retain Material defaults; there is no distinct custom ghost-button spec. Press, focus, disabled colors, and state overlays are inherited rather than hand-authored in the theme.

### Cards / Containers

`IqroCard` is the reusable bordered surface with the default card inset. It accepts color, border color, padding, and an optional tap handler. `InkWell` supplies native interaction feedback. Keep information cards noninteractive when there is no action. The themed Flutter `Card` shares the shape but supplies no default content padding itself.

### Inputs / Fields

Fields use a filled surface, control radius, and the documented inset. Both general and enabled borders use `line`. Focused, error, and disabled treatments otherwise resolve through Material; no custom glow or focus animation is defined.

### Navigation

Five destinations remain Home, Quran, Plan, Audio, and More, with localized labels and outlined/selected icon pairs. The bar has no elevation and uses the primary container indicator. The application shell uses surface at 96% opacity and places the active mini-player directly above it. Labels inherit `labelSmall` with weight 700.

### Chips

The existing `Chip` for forthcoming content uses inherited Material styling. No custom chip radius, padding, or selection palette is declared in the core theme; do not invent a second chip system.

### Section headers and list rows

`IqroSectionHeader` aligns an optional action to the bottom of a flexible heading column, optionally preceded by an eyebrow. `IqroListTile` combines a primary-container icon tile, a native title/subtitle, and an optional trailing widget or chevron. Its small horizontal inset supports placement inside a padded parent card. Settings rows with a switch are `IqroListTile`s too, with `Switch.adaptive` as the trailing widget and the whole row toggling it, so every row in a card shares one title style (`titleSmall`) and icon tile; do not mix in `SwitchListTile`.

### Status and async feedback

`IqroStatusBanner` uses a borderless primary-container card with a leading icon, flexible text, and an optional text action. It is only as tall as its text: centered on an empty screen (no notes, no favorites) it stays a compact card. `IqroAsyncError` centers a cloud-off icon, explanatory content, and outlined retry action. `IqroLoading` exposes a localized live-region label around an adaptive progress indicator.

### Home dashboard

Approved on 06.11.2026 (variant C with the sky band). Every width keeps one order, as the site's home: the sky of prayers, the reading to continue with the day's plan, the section tiles, an optional guest banner. `AnnouncementBubbleLayer` still wraps the screen. The top bar's subtitle carries the Gregorian and Hijri date.

- **Sky of prayers:** `HomePrayerSkyCard` (`home_sky_card.dart`) fills a 22-radius card with a sky gradient that follows the minute of the day around the city's real sunrise and maghrib (night, dawn, day, sunset, dusk; the same keys as the site's `lib/sky-band.ts`). The sun follows its orbit (`SkyTimeline.orbitAngle`): the day half runs from sunrise to maghrib over a dashed arc, with a gold trail behind the sun; from fajr to sunrise it rises at the sunrise mark and from maghrib to isha it sets at the maghrib mark. By night (isha to fajr) the dashed arc is not drawn (`arcOpacity`) and a crescent moon stands still past the day's last stop (`SkyTimeline.moonPlace`, mirrored in Arabic): it never travels over the day's prayers, so the only pointers of time are the gold next prayer and the countdown (07.12.2026, after the moving moon read as "now between sunrise and dhuhr"). The moon and the arc cross-fade over ten minutes after isha and before fajr; stars show at night. The ground carries the five prayers and sunrise, the next one gold; close times keep their marks and spread their labels (`spreadSkyLabels`). Large text spaces the stops evenly and hides the sunrise label. Text is white under dark skies and deep ink under the day sky. Qibla and reminders are 44 × 44 round buttons; the whole card opens the prayer screen. Dark theme dims the sky by 14%. The prayer times screen shows the same widget as its banner in place of the former dark "next prayer" card: there the card itself is not a button (`onTap` is null, so the screen is not opened on top of itself), the bell opens reminders, and the Qibla button opens the compass sheet, or is hidden until a place is known (`onQibla` is null).
- **Opening animation:** on every launch and on return after a minute in the background (`HomeOpenReplay`), the orbit turns in 6 s (ease-in-out cubic) from 40 minutes before the last sunrise (by day) or maghrib (by night) to the present time, so the sun sets and the moon appears on screen (approved 07.11.2026). The card height does not change while the schedule loads. Tab switches do not replay. System "remove animations" shows the final frame.
- **Continue reading:** `HomeContinueReadingCard` as before; below its divider the day's plan.
- **Plan mark:** `HomePlanProgress` draws the goal bar with the rub al-hizb mark (۞, gold line on a surface fill, `_HizbMarkPainter`); 0.5 s after the sun it travels to today's share with a quarter turn, towards the palm (`PalmGrowthArt`) at the end. Mirrored in right-to-left.
- **Sections:** `HomeSectionTiles` — nine calm tiles (Mushaf, Dua, Courses, Memorization, Reading practice, Favorites, Qibla, Notes, All sections → More; since 01.12.2026 Reading practice opens the plain Arabic text with the recitation microphone at the reading position, and the Hijri calendar is in More only): surface with a 1 px `line` border, a 56 tile of `primaryContainer` at 45% and one thin `primary` line icon (`HomeSectionIcon`, `home-section-icons.json`, the same set on the site, generated by `tool/sync_dua_topic_icons.py`). Three a row on a phone, nine across a wide tablet, two wide rows with large text. Downloads moved to More's account list.

### Segmented choices and day rows

The theme choice (system, light, dark) keeps its icons only while every label fits beside its icon on one line; otherwise the icons go and the labels stay whole (the Russian «Системная» on a phone). Labels never wrap mid-word; `FittedBox` scales one down only as the last resort. A day of the monthly prayer calendar shows all six times across the card in equal columns (`PrayerCalendarDay`), each name and time scaled down rather than cut off; it never scrolls sideways. A salah lesson with nothing to practise (no picture, recitation, formula or counter in any step) has no «Learn / Practice» switch and always shows «Learn».

### More tools

The existing sand calendar/prayer cards, lavender memorization card, primary-container dua card, and soft-panel favorites card retain their colors and card radius. Their icon tiles are 48 square with a local radius of 15 and surface at 65% opacity. Natural-height action-grid rows accommodate the full translated tool title and forward arrow, replacing the earlier fixed-height overflow. Account rows and forthcoming-content chip retain their existing native components.

## Do's and Don'ts

### Do:
- Do preserve the IQRO emerald and gold identity in both themes.
- Do reuse the existing theme roles and native widgets before introducing local visual overrides.
- Do let translated labels wrap and containers grow with native text scaling.
- Do preserve directional layout, native feedback, and bottom clearance for the player and navigation.

### Don't:
- Don't apply the card radius globally to buttons, fields, sheets, or dialogs.
- Don't infer a custom body font or global shadow scale that the implementation does not define; use the existing tablet constants instead of new breakpoints.
- Don't encode one Home composition as a system-wide rule for every screen.
- Don't restore fixed-height action-grid rows that clip translated tool titles or large text.
