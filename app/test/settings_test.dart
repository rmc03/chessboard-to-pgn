import 'package:chessboard_pgn/src/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults when nothing is stored', () async {
    final s = await AppSettings.load();
    expect(s.themeMode, ThemeMode.system);
    expect(s.inkId, 'azul');
    expect(s.boardStyle, BoardStyle.flat);
    expect(s.showCoordinates, isTrue);
    expect(s.pieceSetId, 'cburnett');
  });

  test('the ink list holds the five ids and the default is the first', () {
    expect(inkIds, ['azul', 'verde', 'sepia', 'rojo', 'grafito']);
    expect(defaultInkId, inkIds.first);
    expect(BoardStyle.values.map((v) => v.name), ['flat', 'hatched', 'printed']);
  });

  test('every setter saves, notifies, and survives a reload', () async {
    final s = await AppSettings.load();
    var notified = 0;
    s.addListener(() => notified++);

    await s.setThemeMode(ThemeMode.dark);
    await s.setInkId('grafito');
    await s.setBoardStyle(BoardStyle.printed);
    await s.setShowCoordinates(false);
    await s.setPieceSetId('merida');
    expect(notified, 5);

    final again = await AppSettings.load();
    expect(again.themeMode, ThemeMode.dark);
    expect(again.inkId, 'grafito');
    expect(again.boardStyle, BoardStyle.printed);
    expect(again.showCoordinates, isFalse);
    expect(again.pieceSetId, 'merida');
  });

  test('setting the same value does not notify', () async {
    final s = await AppSettings.load();
    var notified = 0;
    s.addListener(() => notified++);
    await s.setInkId('azul');
    await s.setThemeMode(ThemeMode.system);
    expect(notified, 0);
  });

  test('an unknown ink id is ignored', () async {
    final s = await AppSettings.load();
    var notified = 0;
    s.addListener(() => notified++);
    await s.setInkId('fucsia');
    expect(s.inkId, 'azul');
    expect(notified, 0);
  });

  test('corrupt or unknown stored values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'settings.themeMode': 'neon',
      'settings.stoneId': 'fucsia',
      'settings.boardStyle': 7, // wrong type
      'settings.showCoordinates': 'yes', // wrong type: the typed getter throws
      'settings.pieceSetId': '',
    });
    final s = await AppSettings.load();
    expect(s.themeMode, ThemeMode.system);
    expect(s.inkId, 'azul');
    expect(s.boardStyle, BoardStyle.flat);
    expect(s.showCoordinates, isTrue);
    expect(s.pieceSetId, 'cburnett');
  });

  test(
    'values stored by the previous design still work or fall back',
    () async {
      SharedPreferences.setMockInitialValues({
        'settings.inkId': 'granate', // the ink of 0.2: not read any more
        'settings.stoneId': 'ciruela', // not a stone
        'settings.boardStyle': 'flat', // an old style that still exists
      });
      final s = await AppSettings.load();
      expect(s.inkId, 'azul');
      expect(s.boardStyle, BoardStyle.flat);
      SharedPreferences.setMockInitialValues({
        'settings.boardStyle': 'printed',
      });
      expect((await AppSettings.load()).boardStyle, BoardStyle.printed);
    },
  );

  test('a stone or style saved by 0.3 keeps its colour and look', () async {
    for (final (old, now) in [
      ('serpentina', 'verde'),
      ('pizarra', 'azul'),
      ('alicante', 'rojo'),
      ('nogal', 'sepia'),
      ('granito', 'grafito'),
    ]) {
      SharedPreferences.setMockInitialValues({
        'settings.stoneId': old,
        'settings.boardStyle': 'stone',
      });
      final s = await AppSettings.load();
      expect(s.inkId, now, reason: old);
      expect(s.boardStyle, BoardStyle.flat, reason: 'the textured style is gone');
    }
  });

  test('valid stored values are read back', () async {
    SharedPreferences.setMockInitialValues({
      'settings.themeMode': 'light',
      'settings.stoneId': 'sepia',
      'settings.boardStyle': 'hatched',
      'settings.showCoordinates': false,
      'settings.pieceSetId': 'alpha',
    });
    final s = await AppSettings.load();
    expect(s.themeMode, ThemeMode.light);
    expect(s.inkId, 'sepia');
    expect(s.boardStyle, BoardStyle.hatched);
    expect(s.showCoordinates, isFalse);
    expect(s.pieceSetId, 'alpha');
  });

  test('ensurePieceSet replaces a set missing from the catalogue', () async {
    SharedPreferences.setMockInitialValues({'settings.pieceSetId': 'gone'});
    final s = await AppSettings.load();
    var notified = 0;
    s.addListener(() => notified++);

    s.ensurePieceSet(['cburnett', 'alpha'], fallback: 'cburnett');
    expect(s.pieceSetId, 'cburnett');
    expect(notified, 1);
    await Future<void>.delayed(Duration.zero);
    expect((await AppSettings.load()).pieceSetId, 'cburnett');

    s.ensurePieceSet(['cburnett', 'alpha'], fallback: 'alpha'); // already valid
    expect(s.pieceSetId, 'cburnett');
    expect(notified, 1);
  });

  test(
    'the plain constructor works without storage and sanitises the ink',
    () async {
      final s = AppSettings(inkId: 'nope', themeMode: ThemeMode.dark);
      expect(s.inkId, 'azul');
      expect(AppSettings(inkId: 'nogal').inkId, 'sepia', reason: 'old ids map');
      await s.setBoardStyle(BoardStyle.printed);
      expect(s.boardStyle, BoardStyle.printed);
    },
  );
}
