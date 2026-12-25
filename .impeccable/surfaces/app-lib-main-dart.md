---
version: 1
slug: "app-lib-main-dart"
primary_target: "app/lib/main.dart"
related_targets: []
---

# Surface brief: app shell and session (app/lib/main.dart)

Scope: the whole Flutter app (home/session, diagram sheet, square editor, crop screen, settings).
Visitor mode: Operate. Audience and jobs: see PRODUCT.md. Full build spec: docs/ux-spec.md; visual system: DESIGN.md.

## Direction contract

THESIS: Each diagram is a ruled sheet of a chess scoresheet, compact enough that the board and every action of it fit
on a phone screen. It refuses cards on shadows, capsules, overflow menus and the chess-site grey shell around a flat
green board.

OWN-WORLD: A scoresheet. Cool paper (a navy desk at night), ballpoint blue, a yellow highlighter for the doubtful,
printed boards (flat, hatched or black-and-white), the hollow and filled squares of who moves. Literata for headings
and numbers, Schibsted Grotesk for the interface, Sofia Sans Condensed for field names and tool labels, JetBrains Mono
for FEN/PGN. 4 dp controls, 8 dp containers, no shadows.

STORY: The reader sees each diagram on its own sheet, compares it with the original, fixes a doubtful square in one tap
and sends the position to Lichess, a .pgn file or a share target.

FIRST VIEWPORT: "Chess to PGN" with settings over a heavy rule; the capture row "CAPTURA 1 · 3 diagramas"; the first
sheet: number, highlighter "2 casillas dudosas · Revisar", remove; the board edge to edge; "Mueven blancas / negras";
the row Original, Voltear, Recorte, Jugadas, PGN, Lichess. Export bar with count, warnings, save, share and add.

FORM: Planilla (chosen over "Informador" and "Nocturno"; replaces "Plaza" at the owner's request, 2026-12-25).

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and
every shipping raster carrying its provenance

## Signature interaction and motion grammar

The ruled header with the number and the highlighter; press-and-hold on the board to see the original (150 ms
cross-fade); the ink and style change the board live (200 ms). No other decorative motion.

## Unresolved

History between sessions (undecided product fact). Windows drag-and-drop of images.
