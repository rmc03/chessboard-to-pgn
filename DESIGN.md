---
name: Chess to PGN
description: A chess scoresheet on a phone. Cool paper, ballpoint blue, a highlighter for what has to be checked, ruled sheets instead of cards.
colors:
  ballpoint: "#2440b3"
  ballpoint-night: "#aebbff"
  on-ballpoint: "#ffffff"
  on-ballpoint-night: "#0c1642"
  ballpoint-wash: "#cfd9fb"
  ballpoint-wash-night: "#2b3a7a"
  ballpoint-ink: "#0f1f66"
  ballpoint-ink-night: "#e0e5ff"
  paper: "#f4f6fb"
  desk-night: "#0e1220"
  sheet: "#ffffff"
  sheet-night: "#161b2e"
  surface-container: "#edf0f8"
  surface-container-night: "#1a2035"
  surface-container-high: "#e6eaf5"
  surface-container-high-night: "#212842"
  surface-container-highest: "#dde2f0"
  surface-container-highest-night: "#2a3250"
  ink: "#141a30"
  ink-night: "#e8ebf7"
  ink-soft: "#4a5373"
  ink-soft-night: "#acb4d0"
  outline: "#6c7595"
  outline-night: "#7882a6"
  rule-faint: "#c9cfe2"
  rule-faint-night: "#2f3857"
  rule-heavy: "#141a30"
  rule-heavy-night: "#7882a6"
  highlighter: "#ffe27a"
  highlighter-night: "#4d3d07"
  on-highlighter: "#2b2000"
  on-highlighter-night: "#ffe9a3"
  amber-text: "#7a5000"
  amber-text-night: "#ffcb47"
  doubt-mark: "#d98e00"
  doubt-mark-night: "#ffb93d"
  doubt-edge: "#241a00"
  red: "#b3261e"
  red-night: "#ff9d93"
  red-wash: "#fbe1de"
  red-wash-night: "#5c1a14"
  stage: "#0e1220"
  ink-azul-light: "#f2f4fc"
  ink-azul-dark: "#7d8dc0"
  ink-verde-light: "#f4f7ee"
  ink-verde-dark: "#749a74"
  ink-sepia-light: "#f9f3e6"
  ink-sepia-dark: "#a8855b"
  ink-rojo-light: "#fbf1ef"
  ink-rojo-dark: "#b97872"
  ink-grafito-light: "#f1f2f4"
  ink-grafito-dark: "#878c96"
  printed-paper: "#ffffff"
  printed-black: "#000000"
typography:
  masthead:
    fontFamily: "Literata, serif"
    fontSize: "20px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.1px"
  numeral:
    fontFamily: "Literata, serif"
    fontSize: "26px"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "-0.5px"
    fontFeature: "tnum"
  headline:
    fontFamily: "Literata, serif"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.25
  title-large:
    fontFamily: "Literata, serif"
    fontSize: "19px"
    fontWeight: 700
    lineHeight: 1.28
  title:
    fontFamily: "Schibsted Grotesk, sans-serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "Schibsted Grotesk, sans-serif"
    fontSize: "14.5px"
    fontWeight: 400
    lineHeight: 1.4
  body-small:
    fontFamily: "Schibsted Grotesk, sans-serif"
    fontSize: "12.5px"
    fontWeight: 400
    lineHeight: 1.35
    letterSpacing: "0.1px"
  label:
    fontFamily: "Schibsted Grotesk, sans-serif"
    fontSize: "14.5px"
    fontWeight: 600
    lineHeight: 1.25
  tool:
    fontFamily: "Sofia Sans Condensed, sans-serif"
    fontSize: "13px"
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: "0.2px"
  eyebrow:
    fontFamily: "Sofia Sans Condensed, sans-serif"
    fontSize: "12.5px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "1.1px"
    fontFeature: "tnum"
  data:
    fontFamily: "JetBrains Mono, monospace"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.5
rounded:
  control: "4px"
  container: "8px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  xxl: "32px"
components:
  app-bar:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.masthead}"
    height: "52px"
    ruleBottom: "2px {colors.rule-heavy}"
  export-bar:
    backgroundColor: "{colors.sheet}"
    textColor: "{colors.ink}"
    ruleTop: "2px {colors.rule-heavy}"
  diagram-sheet:
    backgroundColor: "{colors.sheet}"
    textColor: "{colors.ink}"
    border: "1px {colors.rule-faint}"
    rounded: "{rounded.container}"
    padding: "12px"
  number-cell:
    textColor: "{colors.ballpoint}"
    typography: "{typography.numeral}"
    width: "52px"
  status-highlighter:
    backgroundColor: "{colors.highlighter}"
    textColor: "{colors.on-highlighter}"
    typography: "{typography.label}"
    height: "48px"
  tool-cell:
    textColor: "{colors.ink}"
    typography: "{typography.tool}"
    height: "56px"
    ruleBetween: "1px {colors.rule-faint}"
  tool-cell-primary:
    backgroundColor: "{colors.ballpoint}"
    textColor: "{colors.on-ballpoint}"
    typography: "{typography.tool}"
    height: "56px"
  tool-cell-on:
    backgroundColor: "{colors.ballpoint-wash}"
    textColor: "{colors.ballpoint-ink}"
    typography: "{typography.tool}"
  button-primary:
    backgroundColor: "{colors.ballpoint}"
    textColor: "{colors.on-ballpoint}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    height: "48px"
  button-outlined:
    textColor: "{colors.ballpoint}"
    border: "1.5px {colors.outline}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    height: "48px"
  segmented-selected:
    backgroundColor: "{colors.ballpoint-wash}"
    textColor: "{colors.ballpoint-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    height: "48px"
  chip-selected:
    backgroundColor: "{colors.ballpoint-wash}"
    textColor: "{colors.ballpoint-ink}"
    border: "1.5px {colors.ballpoint}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
  bottom-sheet:
    backgroundColor: "{colors.sheet}"
    rounded: "{rounded.container}"
  field:
    textColor: "{colors.ink}"
    border: "1px {colors.outline}"
    rounded: "{rounded.control}"
  fen-line:
    textColor: "{colors.ink-soft}"
    typography: "{typography.data}"
---

# Design System: Chess to PGN

## Overview

**Creative North Star: "Planilla", the chess scoresheet.**

A reader of chess books keeps a scoresheet: cool paper, ruled cells, a ballpoint, a highlighter for the line that needs
another look. Each diagram in the session is one of those sheets. It has a header with its number and what to check,
the board printed the way a book prints it, who moves (the hollow or filled square that books put beside a diagram),
and a row of named cells to act on it. Nothing is decoration: the rules separate, the ink marks what can be pressed,
and the highlighter marks what the reading is not sure of.

This replaces the previous identity ("Plaza": green enamel plates, granite-framed stone boards, Barlow) at the owner's
request (25-12-2026). Two other directions were explored and discarded: "Informador" (black, white and vermilion,
hatched diagrams, heavy condensed capitals: aggressive, and hatching hurts legibility at phone size) and "Nocturno"
(plum and brass, serif, rounded: looks like other chess apps, and brass competes with the doubtful amber).

**Key characteristics:**
- Cool paper by day, a navy desk by night; one blue (the ballpoint) for headings' numbers, controls and the main action.
- Ruled sheets, squared controls (4 dp), 8 dp containers. No cards floating on shadows, no capsules.
- The board is the constant: the same ink in both themes, printed flat, hatched or in black hatching.
- Highlighter means "doubtful", red means "error". Neither is ever decoration.
- Literata for headings and diagram numbers, Schibsted Grotesk for everything read or pressed, Sofia Sans Condensed for
  field names and the six tool labels, JetBrains Mono for FEN and PGN only.

**Compactness is a requirement.** On a 412 × 915 dp phone the first diagram with all its actions fits on screen above
the export bar (`test/ui/compactness_test.dart`); the board takes the width of the screen less 12 dp a side.

## Colors

The blue is the only brand colour; everything else is paper, ink and two signals.

### Primary
- **Ballpoint** (`ballpoint`, night `ballpoint-night`): Material `primary`: the diagram number, the filled button, the
  primary tool cell (Lichess), selected rules and focus of fields. **Ballpoint wash** (`ballpoint-wash`) with
  `ballpoint-ink` is a selected segment, a selected chip or an "on" tool cell.

### Signals
- **Highlighter** (`highlighter`): the band behind "N casillas dudosas · Revisar", with `on-highlighter` text. On a
  surface, doubt is written in **amber text** (`amber-text`). On the board, the **doubt mark** (`doubt-mark`, lit at
  night) with its thin `doubt-edge` is a 2 dp rule and a corner triangle: a shape, so it never depends on colour.
- **Red** (`red`, wash `red-wash`): errors and impossible positions only.

### Neutral
- **Paper** (`paper` / `desk-night`) is the page and the app bar; **Sheet** (`sheet`) the diagram sheet, export bar and
  bottom sheets; the three `surface-container` tones for dialogs, menus, skeleton bars and tracks.
- **Ink** (`ink`, night `ink-night`) text; **Soft ink** (`ink-soft`) secondary text.
- **Outline** for control borders; **faint rule** between cells and around sheets; **heavy rule** (2 dp) under the app
  bar and over the export bar only.
- **Stage** (`stage`): the dark desk behind the picture being cropped, in both themes.

### The board (fixed, theme-independent)
- **Inks** (setting "Tinta"): Azul (default), Verde, Sepia, Rojo, Grafito. Each is a faintly tinted light square and a
  mid-tone dark square (L* 55–65) so a white piece keeps 3:1. Only the board changes; the app stays paper and blue.
- **Styles** (setting "Estilo"): **Liso** (default) flat squares; **Rayado** paper with the dark squares hatched in the
  ink; **Impreso** black hatching on white, like a printed book.
- A 1–2 dp ink rule frames the squares. Coordinates sit inside the edge squares, so there is no gutter.
- The selection ring is the ballpoint darkened until it holds 3.2:1 on both squares of the ink.
- Settings saved by 0.3 map over: stones `serpentina` → verde, `pizarra` → azul, `alicante` → rojo, `nogal` → sepia,
  `granito` → grafito; style `stone` → liso.

## Typography

- **Literata** (600, 700; variable source with `opsz` 24): masthead, screen and dialog titles, section titles of Ajustes
  and the diagram number (26, tabular).
- **Schibsted Grotesk** (400, 500, 600, 700): all interface text. Buttons are sentence case at 14.5/600.
- **Sofia Sans Condensed** (600, 700): the labels under the tool icons (13, six have to fit in a phone's width) and the
  "CAPTURA 1" field names (12.5, tracked capitals, `Eyebrow`).
- **JetBrains Mono** (400, 500): FEN and PGN.

All four are bundled under the SIL OFL 1.1 (`app/assets/fonts/OFL-*.txt`), subset to Latin and Latin Extended-A, and
rebuilt with `app/tool/make_fonts.py`.

**The Tabular Rule.** Numerals and counters use tabular figures (`style.tabular`). Schibsted's tabular feature also
widens punctuation, so it is never on in running labels.

## Layout

A single scrolling column of diagram sheets on a 4 dp grid.

- **Below 480 dp** the sheets run edge to edge with a rule above and below (`Breakpoint.flush`): the board gets every
  pixel a phone has. From 480 dp they are boxed (8 dp corners), centred and never wider than 440 dp.
- **Below 600 dp** "Añadir captura" is a 48 dp filled button at the end of the export bar; from 600 dp it is the
  extended FAB docked there. It floats over the list only while there is no export bar yet.
- **From 840 dp** two columns, **from 1240 dp** three. In a row, headers are as tall as the tallest one and tool rows
  line up at the bottom.
- App bar 52 dp. A capture header is one row: thumbnail, "CAPTURA n", diagram count, adjust crop, remove.
- Touch targets ≥ 48 dp. Everything survives 1.3× text: headers wrap, the tool row becomes two rows when its labels do
  not fit, and the export bar turns its labels into icons.

## Elevation & shape

Flat. No shadows anywhere: separation is paper against sheet, rules and, in dialogs and menus, tone. Controls have 4 dp
corners, containers 8 dp, never a capsule. Keyboard focus is a 2 dp ring in the text colour (Windows). Icons are
Hugeicons stroke-rounded at one stroke width, one meaning per icon (`docs/icons.md`).

## Components

### Diagram sheet
Top to bottom: **header** (ruled cells: number, status, remove); **board** (12 dp margin); **who moves**
(segmented, each side with its square marker; when a check forces the turn, one locked line says why); **castlings**
(one line of chips, only the possible ones); **moves and text** of the book (one ruled row, only when there is something);
**tool row**. No overflow menu.

The header status is one of: the highlighter band "N casillas dudosas · Revisar" (a button), "Posición imposible" with
the first reason in red (with "Cambiar turno" when that fixes it) above the band if there are also doubtful squares, or
a quiet "Nada por revisar".

### Tool row
Cells of a form, an icon over its name, separated by rules: **Original** (compare with the crop), **Voltear** (view
from Black), **Recorte**, **Jugadas**, **PGN** (share or copy; on Windows also **FEN**) and **Lichess**, filled: it is
the block's main action. On-off cells fill with the wash while on. Each cell is one semantics node with the whole
action as its name. FEN is inside the share sheet on Android.

### Buttons, segments, chips
Filled = the one primary action of a screen ("Elegir captura", "Leer este tablero"). Outlined = the export bar's save.
Text = quiet actions. A selected segment or chip is filled with the wash, bolder, with a blue rule on chips.

### Sheets, fields, menus
Bottom sheets: `sheet`, 8 dp top corners, a drag handle, at most 640 wide. Fields 4 dp with a 2 dp ballpoint focus.
Square editor: what was read next to the square cut from the original, two rows of six pieces, "Vacía" and "Está bien".

### Launcher icon
A paper knight on ballpoint blue (`app/tool/make_icons.py`).

## Do's and Don'ts

### Do
- **Do** keep the board the same ink in light and dark; change it only through "Tinta" and "Estilo".
- **Do** mark doubt with rule + corner triangle + words, so it never relies on colour.
- **Do** read all colour from the theme (`ColorScheme`, `AppTheme`); literals live only in `tokens.dart` and `theme.dart`.
- **Do** keep the board as wide as the screen allows and count the height of every new row.
- **Do** keep motion to state changes of 150–250 ms and drop it when the system asks to remove animations.

### Don't
- **Don't** use shadows, gradients, glow (except the lit doubt mark at night) or capsules.
- **Don't** use the highlighter or amber for anything but doubt, or red for anything but errors.
- **Don't** set sentences in Sofia Sans Condensed or JetBrains Mono.
- **Don't** hide an action in an overflow menu, or show an icon without a name where its meaning is not universal.
- **Don't** use Material `Icons.*` or glyph icons; use `AppIcon(AppIcons.*)`.
