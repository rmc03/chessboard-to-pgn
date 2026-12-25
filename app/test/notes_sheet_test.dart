// "Jugadas y texto" from the diagram block: typing, the legality line, the summary row and the export.
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/home_harness.dart';

const pawnEnding = '8/2k5/p1P5/P1K5/8/8/8/8';

void main() {
  Future<Home> open(WidgetTester tester) async {
    final home = Home(
      sessionWith({
        1: () => [board(pawnEnding)],
      }),
    );
    await home.pump(tester, size: const Size(412, 1200));
    await home.addCapture(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('notes')));
    await tester.tap(find.byKey(const ValueKey('notes')));
    await tester.pumpAndSettle();
    return home;
  }

  Future<void> type(WidgetTester tester, String field, String value) async {
    await tester.enterText(find.byKey(ValueKey(field)), value);
    await tester.pump();
  }

  String status(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('notes-status'))).data!;

  testWidgets('typed moves are checked, summarised on the block and saved in the .pgn', (tester) async {
    final home = await open(tester);
    expect(find.text('Jugadas y texto del diagrama 1'), findsOneWidget);
    await type(tester, 'notes-title', 'Zugzwang');
    await type(tester, 'notes-text', 'Juegan las blancas.');
    await type(tester, 'notes-moves', '1. Rd5 Rc8 2. Rd4');
    expect(status(tester), '3 jugadas, todas legales.');
    await tester.ensureVisible(find.byKey(const ValueKey('notes-done')));
    await tester.tap(find.byKey(const ValueKey('notes-done')));
    await tester.pumpAndSettle();

    expect(find.text('Zugzwang'), findsOneWidget);
    expect(find.text('3 jugadas, todas legales.'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final pgn = utf8.decode(home.saved.single.$2);
    expect(pgn, contains('[ChapterName "Zugzwang"]'));
    expect(pgn, contains('{ Juegan las blancas. } 1. Kd5 Kc8 2. Kd4 *'));
  });

  testWidgets('an illegal move is named and counts as a warning', (tester) async {
    await open(tester);
    await type(tester, 'notes-moves', '1. Rd5 Rc8 2. Rc8');
    expect(status(tester), 'No es una jugada legal: 2. Rc8');
    await tester.ensureVisible(find.byKey(const ValueKey('notes-done')));
    await tester.tap(find.byKey(const ValueKey('notes-done')));
    await tester.pumpAndSettle();
    expect(find.text('No es una jugada legal: 2. Rc8'), findsOneWidget);
    expect(find.text('1 con aviso'), findsOneWidget);
  });
}
