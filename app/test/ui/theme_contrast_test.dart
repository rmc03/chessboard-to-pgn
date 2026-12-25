// Contrast is verified in code for both brightnesses (WCAG 2.x), the board squares are checked against the pieces
// drawn on them, and the shapes of the component themes are checked against the spec (4 dp, no capsules).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:chessboard_pgn/src/settings.dart';
import 'package:chessboard_pgn/src/ui/board.dart';
import 'package:chessboard_pgn/src/ui/color_math.dart';
import 'package:chessboard_pgn/src/ui/theme.dart';
import 'package:chessboard_pgn/src/ui/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the bundled fonts have tabular figures: 1111 and 8888 are equally wide only with them', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (family, file) in [
      ('SchibstedGrotesk', 'assets/fonts/SchibstedGrotesk-Regular.ttf'),
      ('Literata', 'assets/fonts/Literata-Bold.ttf'),
    ]) {
      await (FontLoader(family)..addFont(
            Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
          ))
          .load();
      double width(String s, List<ui.FontFeature> f) => (TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(fontFamily: family, fontSize: 20, fontFeatures: f),
        ),
        textDirection: TextDirection.ltr,
      )..layout()).width;
      expect(
        width('1111', const []),
        isNot(closeTo(width('8888', const []), 1)),
        reason: family,
      );
      expect(
        width('1111', tabularFigures),
        closeTo(width('8888', tabularFigures), 0.01),
        reason: family,
      );
    }
  });

  test('numerals and field names request tabular figures', () {
    final t = buildTheme(boardInks.first, Brightness.light);
    final app = t.extension<AppTheme>()!;
    expect(app.numeral.fontFeatures, tabularFigures);
    expect(app.eyebrow.fontFeatures, tabularFigures);
    // counters ask for it themselves; sentences and labels do not (the period of "Guardar .pgn" would widen)
    expect(t.textTheme.bodyMedium!.tabular.fontFeatures, tabularFigures);
    expect(t.textTheme.labelLarge!.fontFeatures, isNull);
  });

  test('type: Literata for headings and numbers, Schibsted Grotesk to read and press, condensed for tools', () {
    final t = buildTheme(boardInks.first, Brightness.light);
    final app = t.extension<AppTheme>()!;
    final text = t.textTheme;
    for (final s in [
      text.displayLarge, text.displayMedium, text.displaySmall, //
      text.headlineLarge, text.headlineMedium, text.headlineSmall,
      text.titleLarge,
    ]) {
      expect(s!.fontFamily, 'Literata');
    }
    for (final s in [
      text.titleMedium, text.titleSmall, //
      text.bodyLarge, text.bodyMedium, text.bodySmall,
      text.labelLarge, text.labelMedium, text.labelSmall,
    ]) {
      expect(s!.fontFamily, 'SchibstedGrotesk');
    }
    expect(
      text.labelLarge!.fontWeight,
      FontWeight.w600,
      reason: 'button labels',
    );
    for (final s in [app.masthead, app.numeral]) {
      expect(s.fontFamily, 'Literata');
    }
    for (final s in [app.tool, app.eyebrow]) {
      expect(s.fontFamily, 'SofiaSansCondensed');
    }
    expect(app.mono.fontFamily, 'JetBrainsMono');
    expect(t.appBarTheme.titleTextStyle!.fontFamily, 'Literata');
  });

  test('the ink table matches the ids of the settings and the spec', () {
    expect([for (final i in boardInks) i.id], inkIds);
    expect(boardInkById('nope').id, defaultInkId);
    expect(boardInks.first.id, 'azul');
    expect(boardInks.map((i) => i.name), [
      'Azul',
      'Verde',
      'Sepia',
      'Rojo',
      'Grafito',
    ]);
    // spec values (docs/ux-spec.md)
    expect(boardInkById('azul').darkSquare, const Color(0xFF7D8DC0));
    expect(boardInkById('verde').darkSquare, const Color(0xFF749A74));
    expect(boardInkById('sepia').darkSquare, const Color(0xFFA8855B));
    expect(boardInkById('rojo').darkSquare, const Color(0xFFB97872));
    expect(boardInkById('grafito').darkSquare, const Color(0xFF878C96));
  });

  for (final brightness in Brightness.values) {
    final label = brightness.name;
    group(label, () {
      final theme = buildTheme(boardInks.first, brightness);
      final s = theme.colorScheme;
      final app = theme.extension<AppTheme>()!;
      void atLeast(String what, Color fg, Color bg, double min) {
        expect(
          contrastRatio(fg, bg),
          greaterThanOrEqualTo(min),
          reason: '$label: $what ${contrastRatio(fg, bg).toStringAsFixed(2)}',
        );
      }

      test('the scheme is the palette of the spec', () {
        if (brightness == Brightness.light) {
          expect(s.primary, const Color(0xFF2440B3)); // ballpoint blue
          expect(s.onPrimary, const Color(0xFFFFFFFF));
          expect(s.surface, const Color(0xFFF4F6FB)); // cool paper
          expect(s.surfaceContainerLow, const Color(0xFFFFFFFF)); // sheets
          expect(s.onSurface, const Color(0xFF141A30));
          expect(s.error, const Color(0xFFB3261E));
          expect(app.warningMark, const Color(0xFFD98E00));
          expect(app.warningContainer, const Color(0xFFFFE27A)); // highlighter
          expect(app.rule, const Color(0xFF141A30));
        } else {
          expect(s.primary, const Color(0xFFAEBBFF));
          expect(s.surface, const Color(0xFF0E1220)); // navy desk
          expect(s.surfaceContainerLow, const Color(0xFF161B2E));
          expect(s.onSurface, const Color(0xFFE8EBF7));
          expect(s.onSurfaceVariant, const Color(0xFFACB4D0));
          expect(s.error, const Color(0xFFFF9D93));
          expect(app.warningMark, const Color(0xFFFFB93D));
          expect(app.rule, const Color(0xFF7882A6));
        }
        expect(app.lampGlow, brightness == Brightness.dark);
      });

      test('text pairs reach 4.5:1', () {
        atLeast('onPrimary/primary', s.onPrimary, s.primary, 4.5);
        atLeast(
          'onPrimaryContainer/primaryContainer',
          s.onPrimaryContainer,
          s.primaryContainer,
          4.5,
        );
        atLeast(
          'onSecondaryContainer/secondaryContainer',
          s.onSecondaryContainer,
          s.secondaryContainer,
          4.5,
        );
        atLeast(
          'onTertiaryContainer/tertiaryContainer',
          s.onTertiaryContainer,
          s.tertiaryContainer,
          4.5,
        );
        atLeast('onError/error', s.onError, s.error, 4.5);
        atLeast(
          'onErrorContainer/errorContainer',
          s.onErrorContainer,
          s.errorContainer,
          4.5,
        );
        atLeast('onSurface/surface', s.onSurface, s.surface, 4.5);
        atLeast('onSurfaceVariant/surface', s.onSurfaceVariant, s.surface, 4.5);
        for (final (name, bg) in [
          ('surfaceContainerLow', s.surfaceContainerLow),
          ('surfaceContainer', s.surfaceContainer),
          ('surfaceContainerHigh', s.surfaceContainerHigh),
          ('surfaceContainerHighest', s.surfaceContainerHighest),
        ]) {
          atLeast('onSurface/$name', s.onSurface, bg, 4.5);
          atLeast('onSurfaceVariant/$name', s.onSurfaceVariant, bg, 4.5);
          atLeast('primary/$name', s.primary, bg, 4.5);
        }
        atLeast('primary/surface', s.primary, s.surface, 4.5);
        atLeast('error/surface', s.error, s.surface, 4.5);
        atLeast(
          'error/surfaceContainerLow (status of a block)',
          s.error,
          s.surfaceContainerLow,
          4.5,
        );
        atLeast(
          'onSurface/surfaceContainerHigh (no-boards strip)',
          s.onSurface,
          s.surfaceContainerHigh,
          4.5,
        );
        atLeast(
          'onInverseSurface/inverseSurface',
          s.onInverseSurface,
          s.inverseSurface,
          4.5,
        );
        atLeast(
          'inversePrimary/inverseSurface (snackbar action)',
          s.inversePrimary,
          s.inverseSurface,
          4.5,
        );
      });

      test('warning pairs reach 4.5:1', () {
        atLeast('onWarning/warning', app.onWarning, app.warning, 4.5);
        atLeast(
          'onWarningContainer/warningContainer',
          app.onWarningContainer,
          app.warningContainer,
          4.5,
        );
        atLeast('warning/surface', app.warning, s.surface, 4.5);
        atLeast(
          'warning/surfaceContainerLow',
          app.warning,
          s.surfaceContainerLow,
          4.5,
        );
        atLeast(
          'warning/surfaceContainer',
          app.warning,
          s.surfaceContainer,
          4.5,
        );
      });

      test('the main actions: white on blue, and the FAB is one of them', () {
        atLeast('onPrimary/primary', s.onPrimary, s.primary, 4.5);
        // the filled blue stands out from the page and from a sheet
        atLeast('primary/surface', s.primary, s.surface, 4.5);
        atLeast(
          'primary/surfaceContainerLow',
          s.primary,
          s.surfaceContainerLow,
          4.5,
        );
        final fab = theme.floatingActionButtonTheme;
        expect(fab.backgroundColor, s.primary);
        expect(fab.foregroundColor, s.onPrimary);
      });

      test('the selected state is readable, segment and chip', () {
        atLeast(
          'selected ink/fill',
          selectedInk(s),
          selectedFill(s),
          4.5,
        );
      });

      test('app bar pairs reach 4.5:1 and a rule closes it', () {
        final bar = theme.appBarTheme;
        atLeast(
          'appbar fg/bg',
          bar.foregroundColor!,
          bar.backgroundColor!,
          4.5,
        );
        expect(bar.backgroundColor, s.surface);
        final shape = bar.shape! as Border;
        expect(shape.bottom.color, app.rule);
        expect(shape.bottom.width, 2);
        atLeast('rule/surface', app.rule, s.surface, 3);
      });

      test('chip labels, check marks and tonal button labels reach 4.5:1', () {
        final chip = theme.chipTheme;
        const selected = {WidgetState.selected};
        const plain = <WidgetState>{};
        Color labelOf(Set<WidgetState> st) =>
            WidgetStateProperty.resolveAs<Color?>(chip.labelStyle!.color, st)!;
        final selectedFill = chip.color!.resolve(selected)!;
        atLeast(
          'selected chip label/fill',
          labelOf(selected),
          selectedFill,
          4.5,
        );
        atLeast(
          'selected chip check/fill',
          chip.checkmarkColor!,
          selectedFill,
          4.5,
        );
        // an unselected chip has no fill: it sits on whatever surface holds it
        expect(chip.color!.resolve(plain), isNull);
        for (final (name, bg) in [
          ('surface', s.surface),
          ('surfaceContainerLow', s.surfaceContainerLow),
          ('surfaceContainer', s.surfaceContainer),
        ]) {
          atLeast('unselected chip label/$name', labelOf(plain), bg, 4.5);
        }
        atLeast(
          'chip rule/surfaceContainerLow',
          WidgetStateProperty.resolveAs<BorderSide?>(chip.side, plain)!.color,
          s.surfaceContainerLow,
          3,
        );
        // FilledButton.tonal: onSecondaryContainer on secondaryContainer
        atLeast(
          'tonal label/fill',
          s.onSecondaryContainer,
          s.secondaryContainer,
          7,
        );
      });

      test('graphic elements reach 3:1', () {
        atLeast('outline/surface', s.outline, s.surface, 3);
        atLeast(
          'outline/surfaceContainerLow',
          s.outline,
          s.surfaceContainerLow,
          3,
        );
        atLeast('amber text colour/surface', app.warning, s.surface, 4.5);
      });

      test('the doubtful marker reads through its dark hairline', () {
        atLeast('hairline/mark', BoardMarks.doubtEdge, app.warningMark, 3);
      });

      test('shapes: 4 dp controls, 8 dp containers, no capsule anywhere', () {
        RoundedRectangleBorder rr(OutlinedBorder? b) {
          expect(b, isA<RoundedRectangleBorder>());
          return b! as RoundedRectangleBorder;
        }

        double radius(ShapeBorder? b) =>
            ((b! as RoundedRectangleBorder).borderRadius as BorderRadius)
                .topLeft
                .x;
        ShapeBorder? styleShape(ButtonStyle? st) =>
            st?.shape?.resolve(const {});
        for (final st in [
          theme.filledButtonTheme.style,
          theme.elevatedButtonTheme.style,
          theme.outlinedButtonTheme.style,
          theme.textButtonTheme.style,
          theme.iconButtonTheme.style,
          theme.segmentedButtonTheme.style,
        ]) {
          expect(radius(rr(styleShape(st) as OutlinedBorder?)), Corner.control);
        }
        expect(radius(theme.chipTheme.shape), Corner.control);
        expect(radius(theme.snackBarTheme.shape), Corner.control);
        expect(radius(theme.popupMenuTheme.shape), Corner.control);
        expect(
          ((theme.tooltipTheme.decoration! as BoxDecoration).borderRadius!
                  as BorderRadius)
              .topLeft
              .x,
          Corner.control,
        );
        expect(radius(theme.dialogTheme.shape), Corner.container);
        final sheet = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
        expect(
          (sheet.borderRadius as BorderRadius).topLeft.x,
          Corner.container,
        );
        expect((sheet.borderRadius as BorderRadius).bottomLeft.x, 0);
        final input = theme.inputDecorationTheme.border! as OutlineInputBorder;
        expect(input.borderRadius.topLeft.x, Corner.control);
        expect(radius(theme.floatingActionButtonTheme.shape), Corner.control);
        expect(Corner.control, 4);
        expect(Corner.container, 8);
        // elevation 0 everywhere
        expect(theme.floatingActionButtonTheme.elevation, 0);
        expect(theme.appBarTheme.elevation, 0);
        expect(theme.popupMenuTheme.elevation, 0);
      });

      test('the selected segment is tinted blue with strong text', () {
        final st = theme.segmentedButtonTheme.style!;
        const on = {WidgetState.selected};
        expect(st.backgroundColor!.resolve(on), selectedFill(s));
        expect(st.foregroundColor!.resolve(on), selectedInk(s));
        expect(st.textStyle!.resolve(on)!.fontWeight, FontWeight.w700);
        expect(st.side!.resolve(const {})!.width, 1.5);
        expect(st.side!.resolve(const {})!.color, s.outline);
      });
    });
  }

  for (final stone in boardInks) {
    group('${stone.id} board', () {
      test('the dark square is a mid tone', () {
        final l = lightnessOf(stone.darkSquare);
        expect(l, inInclusiveRange(55, 65));
        expect(lightnessOf(stone.lightSquare), greaterThan(85));
      });

      test('pieces keep 3:1 against the squares', () {
        const white = BoardMarks.pieceWhite, black = BoardMarks.pieceBlack;
        // A white piece has a white body (3:1 against the dark square) and a black outline (3:1 against both).
        expect(
          contrastRatio(white, stone.darkSquare),
          greaterThanOrEqualTo(3.0),
          reason: 'white body on dark',
        );
        expect(
          contrastRatio(black, stone.darkSquare),
          greaterThanOrEqualTo(3.0),
          reason: 'black on dark',
        );
        expect(
          contrastRatio(black, stone.lightSquare),
          greaterThanOrEqualTo(3.0),
          reason: 'black on light',
        );
        // The white body cannot reach 3:1 on a light square (it would not be light): its black outline does.
        expect(contrastRatio(white, stone.lightSquare), lessThan(3.0));
        // the two squares tell apart
        expect(
          contrastRatio(stone.lightSquare, stone.darkSquare),
          greaterThanOrEqualTo(2.2),
        );
      });

      test('printed: black on white paper; hatched: the ink on white paper', () {
        final app = buildTheme(stone, Brightness.light).extension<AppTheme>()!;
        expect(app.boardHatch, BoardMarks.pieceBlack);
        expect(app.boardPaper, BoardMarks.paper);
        expect(
          contrastRatio(app.boardDark, BoardMarks.paper),
          greaterThanOrEqualTo(3),
          reason: 'the coloured hatch reads on the paper',
        );
      });

      test('the selection ring keeps 3:1 against both squares', () {
        final tone = selectionTone(stone);
        expect(contrastRatio(tone, stone.lightSquare), greaterThanOrEqualTo(3));
        expect(contrastRatio(tone, stone.darkSquare), greaterThanOrEqualTo(3));
      });

      test('the doubtful hairline reads on both squares, in both themes', () {
        expect(
          contrastRatio(BoardMarks.doubtEdge, stone.lightSquare),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrastRatio(BoardMarks.doubtEdge, stone.darkSquare),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }

  // What really gets painted, not only what the theme says.
  for (final brightness in Brightness.values) {
    testWidgets(
      'rendered chips and tonal button are legible (${brightness.name})',
      (tester) async {
        final theme = buildTheme(defaultBoardInk, brightness);
        final s = theme.colorScheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  FilterChip(
                    label: const Text('Sí'),
                    selected: true,
                    onSelected: (_) {},
                  ),
                  FilterChip(
                    label: const Text('No'),
                    selected: false,
                    onSelected: (_) {},
                  ),
                  FilledButton.tonal(
                    onPressed: () {},
                    child: const Text('Tonal'),
                  ),
                ],
              ),
            ),
          ),
        );
        // the label is painted with the ambient text style of its widget
        Color colorOf(String text) =>
            DefaultTextStyle.of(tester.element(find.text(text))).style.color!;
        expect(
          contrastRatio(colorOf('Sí'), selectedFill(s)),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(colorOf('No'), s.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(colorOf('Tonal'), s.secondaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        // none of them is a capsule: 4 dp corners
        final tonal = tester.widget<Material>(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(Material),
          ),
        );
        expect(
          (tonal.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(Corner.control),
        );
      },
    );
  }
}
