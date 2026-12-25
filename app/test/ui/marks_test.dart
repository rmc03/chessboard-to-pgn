// The printed marks of the scoresheet (the number of a diagram, a field name, the side-to-move square), the row of
// actions under a diagram, and the squared shapes of the buttons the theme gives.
import 'dart:ui' show Tristate;

import 'package:chessboard_pgn/src/ui/icons.dart';
import 'package:chessboard_pgn/src/ui/marks.dart';
import 'package:chessboard_pgn/src/ui/theme.dart';
import 'package:chessboard_pgn/src/ui/tokens.dart';
import 'package:chessboard_pgn/src/ui/tool_row.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'home_harness.dart' show loadRealFonts;

Widget _host(
  Widget child, {
  Brightness b = Brightness.light,
  double width = 412,
  double textScale = 1,
}) => MaterialApp(
  theme: buildTheme(defaultBoardInk, b),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: c!,
  ),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: width, child: Center(child: child)),
    ),
  ),
);

List<Tool> _tools(List<String> log) => [
  for (final (id, label, tooltip) in [
    ('compare', 'Original', 'Ver el original de la captura'),
    ('flip', 'Voltear', 'Ver desde las negras'),
    ('adjust-crop', 'Recorte', 'Ajustar recorte'),
    ('notes', 'Jugadas', 'Añadir jugadas y texto'),
    ('share-pgn', 'PGN', 'Compartir o copiar PGN'),
    ('lichess', 'Lichess', 'Analizar en Lichess'),
  ])
    Tool(
      id: id,
      icon: AppIcons.copy,
      label: label,
      tooltip: tooltip,
      toggled: id == 'flip' ? true : (id == 'compare' ? false : null),
      primary: id == 'lichess',
      onTap: id == 'adjust-crop' ? null : () => log.add(id),
    ),
];

void main() {
  setUpAll(loadRealFonts);

  group('DiagramNumber', () {
    testWidgets('reads "Diagrama 2", big Literata in the ink, never overflows', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const DiagramNumber(2)));
      expect(find.bySemanticsLabel('Diagrama 2'), findsOneWidget);
      final text = tester.widget<Text>(find.text('2'));
      final scheme = Theme.of(tester.element(find.text('2'))).colorScheme;
      expect(text.style!.fontFamily, 'Literata');
      expect(text.style!.color, scheme.primary);
      expect(text.style!.fontFeatures, tabularFigures);
      expect(
        tester.getSize(find.byType(DiagramNumber)).width,
        greaterThanOrEqualTo(numberCellWidth),
      );
      await tester.pumpWidget(_host(const DiagramNumber(128), textScale: 3));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Diagrama 128'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('muted, for the example of the first screen', (tester) async {
      await tester.pumpWidget(_host(const DiagramNumber(1, muted: true)));
      final scheme = Theme.of(tester.element(find.text('1'))).colorScheme;
      expect(
        tester.widget<Text>(find.text('1')).style!.color,
        scheme.onSurfaceVariant,
      );
    });
  });

  testWidgets('Eyebrow writes capitals and reads the sentence case', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const Eyebrow('Captura 1')));
    expect(find.text('CAPTURA 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Captura 1'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('CAPTURA 1')).style!.fontFamily,
      'SofiaSansCondensed',
    );
    await tester.pumpWidget(
      _host(const Eyebrow('Captura 1', spoken: 'Primera captura')),
    );
    expect(find.bySemanticsLabel('Primera captura'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('SideMarker is hollow for White and filled for Black', (
    tester,
  ) async {
    for (final (black, fill, edge) in [
      (false, BoardMarks.pieceWhite, BoardMarks.pieceBlack),
      (true, BoardMarks.pieceBlack, BoardMarks.pieceWhite),
    ]) {
      await tester.pumpWidget(_host(SideMarker(black: black)));
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(SideMarker),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, fill, reason: 'black: $black');
      expect((decoration.border! as Border).top.color, edge);
      expect(tester.getSize(find.byType(SideMarker)), const Size(12, 12));
    }
  });

  group('ToolRow', () {
    testWidgets(
      'six named cells in one row on a phone: 48 dp wide or more, 56 dp high, keys, tooltips and taps',
      (tester) async {
        final log = <String>[];
        await tester.pumpWidget(_host(ToolRow(tools: _tools(log))));
        final centres = <double>{};
        for (final id in [
          'compare',
          'flip',
          'adjust-crop',
          'notes',
          'share-pgn',
          'lichess',
        ]) {
          final cell = find.byKey(ValueKey(id));
          final size = tester.getSize(cell);
          expect(size.width, greaterThanOrEqualTo(48), reason: id);
          expect(size.height, greaterThanOrEqualTo(toolHeight), reason: id);
          centres.add(tester.getCenter(cell).dy.roundToDouble());
        }
        expect(centres, hasLength(1), reason: 'one row');
        expect(find.byTooltip('Analizar en Lichess'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('lichess')));
        await tester.tap(find.byKey(const ValueKey('adjust-crop')));
        expect(log, ['lichess'], reason: 'the disabled cell does nothing');
      },
    );

    testWidgets('semantics: button, toggled, enabled and the tooltip as name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(ToolRow(tools: _tools([]))));
      SemanticsData data(String id) =>
          tester.getSemantics(find.byKey(ValueKey(id))).getSemanticsData();
      expect(data('flip').tooltip, 'Ver desde las negras');
      expect(data('flip').flagsCollection.isButton, isTrue);
      expect(data('flip').flagsCollection.isToggled, Tristate.isTrue);
      expect(data('compare').flagsCollection.isToggled, Tristate.isFalse);
      expect(data('lichess').flagsCollection.isToggled, Tristate.none);
      expect(data('adjust-crop').flagsCollection.isEnabled, Tristate.isFalse);
      expect(data('notes').hasAction(SemanticsAction.tap), isTrue);
      expect(data('notes').flagsCollection.isFocused, isNot(Tristate.none));
      handle.dispose();
    });

    testWidgets('Lichess is filled blue, a cell that is on tinted, else bare', (
      tester,
    ) async {
      await tester.pumpWidget(_host(ToolRow(tools: _tools([]))));
      final scheme = Theme.of(tester.element(find.byType(ToolRow)))
          .colorScheme;
      Color? fill(String id) => (tester
              .widget<Ink>(
                find
                    .ancestor(
                      of: find.byKey(ValueKey(id)),
                      matching: find.byType(Ink),
                    )
                    .first,
              )
              .decoration as BoxDecoration?)
          ?.color;
      expect(fill('lichess'), scheme.primary);
      expect(fill('flip'), scheme.primaryContainer);
      expect(fill('compare'), isNull);
      expect(fill('notes'), isNull);
    });

    testWidgets('two rows when the names no longer fit, nothing cut', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(ToolRow(tools: _tools([])), width: 320, textScale: 1.6),
      );
      final rows = <double>{};
      for (final label in [
        'Original',
        'Voltear',
        'Recorte',
        'Jugadas',
        'PGN',
        'Lichess',
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(
          paragraph.size.width + 0.5,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicWidth(double.infinity),
          ),
          reason: '$label is cut',
        );
        rows.add(tester.getCenter(find.text(label)).dy.roundToDouble());
      }
      expect(rows, hasLength(2));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('buttons and the FAB are squared and flat, in the blue ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(defaultBoardInk, Brightness.light),
        home: Scaffold(
          body: FilledButton(onPressed: () {}, child: const Text('Elegir')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            label: const Text('Añadir captura'),
            icon: const SizedBox(width: 24, height: 24),
          ),
        ),
      ),
    );
    final radius = BorderRadius.circular(Corner.control);
    expect(Corner.control, lessThanOrEqualTo(4));
    Material material(Type type) => tester.widget<Material>(
      find
          .descendant(of: find.byType(type), matching: find.byType(Material))
          .first,
    );
    final scheme = Theme.of(tester.element(find.byType(FilledButton)))
        .colorScheme;
    for (final type in [FilledButton, FloatingActionButton]) {
      final m = material(type);
      expect((m.shape! as RoundedRectangleBorder).borderRadius, radius);
      expect(m.color, scheme.primary, reason: '$type');
      expect(m.elevation, 0, reason: '$type');
      expect(
        tester.getSize(find.byType(type)).height,
        greaterThanOrEqualTo(48),
        reason: '$type',
      );
    }
  });
}
