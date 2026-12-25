// Design tokens of the "Planilla" world (docs/ux-spec.md, section 2): the five inks a board can be printed in,
// the fixed colours of the board's marks, spacing, radii, breakpoints and motion. The palette of the Material
// colour scheme lives in theme.dart; together they are the ONLY files with colour literals (the other UI code
// takes colours from the colour scheme or from [AppTheme]).
import 'package:material_ui/material_ui.dart';

import '../settings.dart' show defaultInkId;

/// The ink a board is printed in (the setting "Tinta"). It changes the board only: the rest of the app is always
/// paper and ballpoint blue.
@immutable
class BoardInk {
  const BoardInk({
    required this.id,
    required this.name,
    required this.lightSquare,
    required this.darkSquare,
  });

  /// One of `inkIds` in settings.dart.
  final String id;

  /// Spanish name shown in Ajustes.
  final String name;

  /// Light square: the paper, faintly tinted.
  final Color lightSquare;

  /// Dark square: a mid tone (L* 55-65) that keeps a white piece body at 3:1 or more.
  final Color darkSquare;

  @override
  bool operator ==(Object other) => other is BoardInk && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The inks in the order they are offered; ids match `inkIds` in settings.dart.
const List<BoardInk> boardInks = [
  BoardInk(
    id: 'azul',
    name: 'Azul',
    lightSquare: Color(0xFFF2F4FC),
    darkSquare: Color(0xFF7D8DC0),
  ),
  BoardInk(
    id: 'verde',
    name: 'Verde',
    lightSquare: Color(0xFFF4F7EE),
    darkSquare: Color(0xFF749A74),
  ),
  BoardInk(
    id: 'sepia',
    name: 'Sepia',
    lightSquare: Color(0xFFF9F3E6),
    darkSquare: Color(0xFFA8855B),
  ),
  BoardInk(
    id: 'rojo',
    name: 'Rojo',
    lightSquare: Color(0xFFFBF1EF),
    darkSquare: Color(0xFFB97872),
  ),
  BoardInk(
    id: 'grafito',
    name: 'Grafito',
    lightSquare: Color(0xFFF1F2F4),
    darkSquare: Color(0xFF878C96),
  ),
];

/// The ink with this id; the default ink for an unknown id.
BoardInk boardInkById(String id) => boardInks.firstWhere(
  (i) => i.id == id,
  orElse: () => boardInks.firstWhere((i) => i.id == defaultInkId),
);

/// The ink every screen uses until the user picks another.
BoardInk get defaultBoardInk => boardInkById(defaultInkId);

/// Fixed colours of the board and its marks. The board is the constant of the design: it does not change with
/// the theme brightness (only the glow of the doubtful mark does).
abstract final class BoardMarks {
  /// Doubtful square, light theme: highlighter amber (corner triangle and 2 dp rule).
  static const Color doubt = Color(0xFFD98E00);

  /// Doubtful square, dark theme: the same highlighter, lit.
  static const Color doubtLamp = Color(0xFFFFB93D);

  /// Thin dark edge that makes the amber readable on light and mid-tone squares alike.
  static const Color doubtEdge = Color(0xFF241A00);

  /// Light squares of the printed style (the paper).
  static const Color paper = Color(0xFFFFFFFF);

  /// Outline and body colours of the typographic piece set; black of the printed hatching.
  static const Color pieceBlack = Color(0xFF000000);
  static const Color pieceWhite = Color(0xFFFFFFFF);

  /// Frame around the squares and ink of the coordinates written on them.
  static const Color ink = Color(0xFF141A30);

  /// Ballpoint blue the selection ring is derived from (darkened per ink until it keeps 3:1).
  static const Color selection = Color(0xFF2440B3);
}

/// Spacing on the 4 dp grid.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side margin of a screen: 16 dp, 24 dp from 600 dp wide.
  static double gutter(double width) => width >= 600 ? xl : lg;
}

/// Corner radii.
abstract final class Corner {
  /// Containers: boxed diagram blocks, bottom sheets (top corners), dialogs.
  static const double container = 8;

  /// Controls: buttons, segmented buttons, chips, fields, snackbar, tooltip, menus. Never a capsule.
  static const double control = 4;
}

/// Window width classes (dp).
abstract final class Breakpoint {
  static const double medium = 600;

  /// Below this width a phone's sheets run from edge to edge; from it they are boxed and centred, never wider
  /// than a block.
  static const double flush = 480;
  static const double expanded = 840;
  static const double wide = 1240;
}

/// Motion durations (150-250 ms, state changes only).
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 250);

  static const Curve standard = Easing.standard;
  static const Curve emphasized = Easing.emphasizedDecelerate;

  /// [base] unless the system asks to remove animations.
  static Duration of(BuildContext context, Duration base) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : base;
}

/// Minimum touch target (dp).
const double minTarget = 48;
