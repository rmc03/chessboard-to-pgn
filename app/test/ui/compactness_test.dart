// A diagram and all its actions fit on one phone screen (412 x 915 dp), above the export bar, with the board as
// wide as the screen allows. Guards the compactness the design asks for (docs/ux-spec.md, 4.2).
import 'package:chessboard_pgn/src/ui/diagram_block.dart';
import 'package:chessboard_pgn/src/ui/export_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'home_harness.dart';

void main() {
  setUpAll(loadRealFonts);

  // The tallest block there is short of a book text: a forced turn (one line of reason) and four castlings.
  for (final (name, placement, scale) in [
    ('a plain reading', endgame, 1.0),
    ('a plain reading at 1.3x text', endgame, 1.3),
    ('forced turn and castlings', castlingCheck, 1.0),
    ('forced turn and castlings at 1.3x text', castlingCheck, 1.3),
  ]) {
    testWidgets('$name: the first diagram and its actions fit on the screen', (
      tester,
    ) async {
      final home = Home(
        sessionWith({
          1: () => [board(placement, crop: true), board(placement, crop: true)],
        }),
      );
      await home.pump(
        tester,
        size: const Size(412, 915),
        textScale: scale,
      );
      await home.addCapture(tester);

      final list = tester.getRect(find.byType(CustomScrollView));
      final block = tester.getRect(find.byType(DiagramBlock).first);
      expect(block.bottom, lessThanOrEqualTo(list.bottom));
      // the board takes the width of the screen less a 12 dp margin each side
      expect(
        tester.getSize(find.byKey(const ValueKey('square-0')).first).width * 8,
        greaterThan(380),
      );
      // the row of actions is the bottom of the sheet, inside the screen and reachable
      final lichess = find.byKey(const ValueKey('lichess')).first;
      expect(lichess.hitTestable(), findsOneWidget);
      expect(tester.getRect(lichess).bottom, lessThanOrEqualTo(list.bottom));
      // chrome: app bar and export bar together stay under an eighth of the screen
      final chrome =
          tester.getSize(find.byType(AppBar)).height +
          tester.getSize(find.byType(ExportBar)).height;
      expect(chrome, lessThanOrEqualTo(915 / 8));
    });
  }
}
