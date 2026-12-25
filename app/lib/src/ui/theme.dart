// Theme of the app, the "Planilla" world: a chess scoresheet. One [ColorScheme] per brightness built by hand from
// the palette of docs/ux-spec.md (section 2): cool paper, ballpoint blue, a highlighter for what has to be
// checked. The type scale (Literata, Schibsted Grotesk, Sofia Sans Condensed, JetBrains Mono), component themes
// with squared shapes (4 dp controls, 8 dp containers, no capsules, no shadows) and the [AppTheme] extension for
// what Material lacks (warning roles, the ink rule, board colours of the chosen ink, the named text styles).
//
// Screens get everything through the theme:
//   Theme.of(context).colorScheme          Material roles (primary, surfaceContainerLow, outline, error...)
//   Theme.of(context).textTheme            the type scale
//   context.app.warning / .masthead ...    [AppTheme], see below
import 'dart:ui' as ui show FontFeature;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'tokens.dart';

/// Tabular (equal width) figures, for numerals and counters.
const List<ui.FontFeature> tabularFigures = [ui.FontFeature.tabularFigures()];

/// What Material has no role for.
@immutable
class AppTheme extends ThemeExtension<AppTheme> {
  const AppTheme({
    required this.ink,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.warningMark,
    required this.lampGlow,
    required this.rule,
    required this.stage,
    required this.boardLight,
    required this.boardDark,
    required this.boardHatch,
    required this.boardPaper,
    required this.masthead,
    required this.numeral,
    required this.tool,
    required this.eyebrow,
    required this.mono,
    required this.systemOverlay,
  });

  /// The ink of the board this theme was built for.
  final BoardInk ink;

  /// Doubtful squares and other "look again" states (highlighter amber). [warning] is the AA text and icon colour
  /// on a surface (dark amber in light, bright in dark); [warningContainer] a highlighter band behind text
  /// coloured [onWarningContainer]; [onWarning] is for text on a [warning] fill.
  final Color warning, onWarning, warningContainer, onWarningContainer;

  /// The amber of the doubtful marker on the board (ring and corner triangle). A mark, not a text colour.
  final Color warningMark;

  /// Whether the doubtful mark gets a faint halo (the dark theme).
  final bool lampGlow;

  /// The heavy rule of the scoresheet: under the app bar, over the export bar.
  final Color rule;

  /// Dark desk behind a picture that is being worked on (the crop screen): dark in both themes, so a white page
  /// of a book sits on it like paper on a table.
  final Color stage;

  /// Squares of the chosen ink (the same in light and dark: the diagram is the constant).
  final Color boardLight, boardDark;

  /// Colour of the hatching of the printed style (black, like a book).
  final Color boardHatch;

  /// Light squares of the hatched and printed styles.
  final Color boardPaper;

  /// Literata 700 for the app bar title.
  final TextStyle masthead;

  /// Literata 700 with tabular figures, for the big diagram number. No colour.
  final TextStyle numeral;

  /// Sofia Sans Condensed 600 for the labels of the tool row (they have to fit six in a phone's width). No colour.
  final TextStyle tool;

  /// Sofia Sans Condensed 700, small and tracked, for field names ("CAPTURA 1"). Write it in capitals. No colour.
  final TextStyle eyebrow;

  /// JetBrains Mono for FEN and PGN (data). No colour.
  final TextStyle mono;

  /// Style of the system bars (edge to edge, icon brightness that matches the page).
  final SystemUiOverlayStyle systemOverlay;

  /// The extension of the nearest theme; the default ink in light mode when there is none (tests, previews
  /// outside the app).
  static AppTheme of(BuildContext context) =>
      Theme.of(context).extension<AppTheme>() ?? fallback;

  /// [AppTheme] of the default ink, light.
  static final AppTheme fallback = buildTheme(
    defaultBoardInk,
    Brightness.light,
  ).extension<AppTheme>()!;

  @override
  AppTheme copyWith({
    BoardInk? ink,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? warningMark,
    bool? lampGlow,
    Color? rule,
    Color? stage,
    Color? boardLight,
    Color? boardDark,
    Color? boardHatch,
    Color? boardPaper,
    TextStyle? masthead,
    TextStyle? numeral,
    TextStyle? tool,
    TextStyle? eyebrow,
    TextStyle? mono,
    SystemUiOverlayStyle? systemOverlay,
  }) => AppTheme(
    ink: ink ?? this.ink,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    warningContainer: warningContainer ?? this.warningContainer,
    onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    warningMark: warningMark ?? this.warningMark,
    lampGlow: lampGlow ?? this.lampGlow,
    rule: rule ?? this.rule,
    stage: stage ?? this.stage,
    boardLight: boardLight ?? this.boardLight,
    boardDark: boardDark ?? this.boardDark,
    boardHatch: boardHatch ?? this.boardHatch,
    boardPaper: boardPaper ?? this.boardPaper,
    masthead: masthead ?? this.masthead,
    numeral: numeral ?? this.numeral,
    tool: tool ?? this.tool,
    eyebrow: eyebrow ?? this.eyebrow,
    mono: mono ?? this.mono,
    systemOverlay: systemOverlay ?? this.systemOverlay,
  );

  @override
  AppTheme lerp(ThemeExtension<AppTheme>? other, double t) {
    if (other is! AppTheme) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    TextStyle mixText(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTheme(
      ink: t < 0.5 ? ink : other.ink,
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      warningContainer: mix(warningContainer, other.warningContainer),
      onWarningContainer: mix(onWarningContainer, other.onWarningContainer),
      warningMark: mix(warningMark, other.warningMark),
      lampGlow: t < 0.5 ? lampGlow : other.lampGlow,
      rule: mix(rule, other.rule),
      stage: mix(stage, other.stage),
      boardLight: mix(boardLight, other.boardLight),
      boardDark: mix(boardDark, other.boardDark),
      boardHatch: mix(boardHatch, other.boardHatch),
      boardPaper: mix(boardPaper, other.boardPaper),
      masthead: mixText(masthead, other.masthead),
      numeral: mixText(numeral, other.numeral),
      tool: mixText(tool, other.tool),
      eyebrow: mixText(eyebrow, other.eyebrow),
      mono: mixText(mono, other.mono),
      systemOverlay: t < 0.5 ? systemOverlay : other.systemOverlay,
    );
  }
}

/// Shorthand: `context.app.warning`.
extension AppThemeContext on BuildContext {
  AppTheme get app => AppTheme.of(this);
}

/// `style.tabular` adds tabular figures to any text style.
extension TabularStyle on TextStyle {
  TextStyle get tabular => copyWith(fontFeatures: tabularFigures);
}

// ------------------------------------------------------------------------------------------ type scale

const String _serif = 'Literata';
const String _ui = 'SchibstedGrotesk';
const String _condensed = 'SofiaSansCondensed';
const String _monoFamily = 'JetBrainsMono';

/// Literata (made for reading on a phone) for the headings, Schibsted Grotesk for everything that is read or
/// pressed. Button labels are Schibsted 600 in sentence case.
TextTheme _textTheme() => const TextTheme(
  displayLarge: TextStyle(
    fontFamily: _serif,
    fontSize: 52,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  ),
  displayMedium: TextStyle(
    fontFamily: _serif,
    fontSize: 42,
    height: 1.12,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  ),
  displaySmall: TextStyle(
    fontFamily: _serif,
    fontSize: 36,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  ),
  headlineLarge: TextStyle(
    fontFamily: _serif,
    fontSize: 30,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  ),
  headlineMedium: TextStyle(
    fontFamily: _serif,
    fontSize: 26,
    height: 1.22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  ),
  headlineSmall: TextStyle(
    fontFamily: _serif,
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  ),
  titleLarge: TextStyle(
    fontFamily: _serif,
    fontSize: 19,
    height: 1.28,
    fontWeight: FontWeight.w700,
  ),
  titleMedium: TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w700,
  ),
  titleSmall: TextStyle(
    fontFamily: _ui,
    fontSize: 14.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
  ),
  bodyLarge: TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w400,
  ),
  bodyMedium: TextStyle(
    fontFamily: _ui,
    fontSize: 14.5,
    height: 1.4,
    fontWeight: FontWeight.w400,
  ),
  bodySmall: TextStyle(
    fontFamily: _ui,
    fontSize: 12.5,
    height: 1.35,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.1,
  ),
  labelLarge: TextStyle(
    fontFamily: _ui,
    fontSize: 14.5,
    height: 1.25,
    fontWeight: FontWeight.w600,
  ),
  labelMedium: TextStyle(
    fontFamily: _ui,
    fontSize: 12.5,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  ),
  labelSmall: TextStyle(
    fontFamily: _ui,
    fontSize: 11.5,
    height: 1.25,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  ),
);

const TextStyle _mastheadStyle = TextStyle(
  fontFamily: _serif,
  fontSize: 20,
  height: 1.2,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.1,
);

const TextStyle _numeralStyle = TextStyle(
  fontFamily: _serif,
  fontSize: 26,
  height: 1.0,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.5,
  fontFeatures: tabularFigures,
);

const TextStyle _toolStyle = TextStyle(
  fontFamily: _condensed,
  fontSize: 13,
  height: 1.1,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.2,
);

const TextStyle _eyebrowStyle = TextStyle(
  fontFamily: _condensed,
  fontSize: 12.5,
  height: 1.2,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.1,
  fontFeatures: tabularFigures,
);

const TextStyle _monoStyle = TextStyle(
  fontFamily: _monoFamily,
  fontSize: 13,
  height: 1.5,
  fontWeight: FontWeight.w400,
  letterSpacing: 0,
);

// ---------------------------------------------------------------------------------------------- palette

/// The palette of docs/ux-spec.md section 2, built into a full scheme by hand (no seed): primary = ballpoint
/// blue, surfaces = cool paper (light) or a navy desk (dark).
const ColorScheme _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF2440B3),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFCFD9FB),
  onPrimaryContainer: Color(0xFF0F1F66),
  secondary: Color(0xFF4A5578),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFD9E0FA),
  onSecondaryContainer: Color(0xFF101C5A),
  tertiary: Color(0xFF4E5878),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFE3E6F0),
  onTertiaryContainer: Color(0xFF1C2340),
  error: Color(0xFFB3261E),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFBE1DE),
  onErrorContainer: Color(0xFF5C1109),
  surface: Color(0xFFF4F6FB),
  onSurface: Color(0xFF141A30),
  surfaceDim: Color(0xFFE2E6F0),
  surfaceBright: Color(0xFFFFFFFF),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFFFFFF),
  surfaceContainer: Color(0xFFEDF0F8),
  surfaceContainerHigh: Color(0xFFE6EAF5),
  surfaceContainerHighest: Color(0xFFDDE2F0),
  onSurfaceVariant: Color(0xFF4A5373),
  outline: Color(0xFF6C7595),
  outlineVariant: Color(0xFFC9CFE2),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFF1C2340),
  onInverseSurface: Color(0xFFF1F3FA),
  inversePrimary: Color(0xFFB3C0FF),
  surfaceTint: Color(0xFF2440B3),
);

const ColorScheme _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFAEBBFF),
  onPrimary: Color(0xFF0C1642),
  primaryContainer: Color(0xFF2B3A7A),
  onPrimaryContainer: Color(0xFFE0E5FF),
  secondary: Color(0xFFBFC6E4),
  onSecondary: Color(0xFF202842),
  secondaryContainer: Color(0xFF26336B),
  onSecondaryContainer: Color(0xFFE6EAFF),
  tertiary: Color(0xFFBFC6E4),
  onTertiary: Color(0xFF202842),
  tertiaryContainer: Color(0xFF2E3652),
  onTertiaryContainer: Color(0xFFDEE3F8),
  error: Color(0xFFFF9D93),
  onError: Color(0xFF450A05),
  errorContainer: Color(0xFF5C1A14),
  onErrorContainer: Color(0xFFFFDAD5),
  surface: Color(0xFF0E1220),
  onSurface: Color(0xFFE8EBF7),
  surfaceDim: Color(0xFF0B0E1A),
  surfaceBright: Color(0xFF333B58),
  surfaceContainerLowest: Color(0xFF0B0E1A),
  surfaceContainerLow: Color(0xFF161B2E),
  surfaceContainer: Color(0xFF1A2035),
  surfaceContainerHigh: Color(0xFF212842),
  surfaceContainerHighest: Color(0xFF2A3250),
  onSurfaceVariant: Color(0xFFACB4D0),
  outline: Color(0xFF7882A6),
  outlineVariant: Color(0xFF2F3857),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFFE8EBF7),
  onInverseSurface: Color(0xFF141A30),
  inversePrimary: Color(0xFF2440B3),
  surfaceTint: Color(0xFFAEBBFF),
);

/// Non-Material roles of the palette, per brightness.
class _Extra {
  const _Extra({
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.warningMark,
    required this.rule,
    required this.stage,
  });

  final Color warning,
      onWarning,
      warningContainer,
      onWarningContainer,
      warningMark;
  final Color rule, stage;
}

const _Extra _lightExtra = _Extra(
  warning: Color(0xFF7A5000), // dark amber: AA text and icon on paper
  onWarning: Color(0xFFFFFFFF),
  warningContainer: Color(0xFFFFE27A), // the highlighter
  onWarningContainer: Color(0xFF2B2000),
  warningMark: BoardMarks.doubt,
  rule: Color(0xFF141A30),
  stage: Color(0xFF0E1220), // the navy desk, as the dark page
);

const _Extra _darkExtra = _Extra(
  warning: Color(0xFFFFCB47),
  onWarning: Color(0xFF241A00),
  warningContainer: Color(0xFF4D3D07),
  onWarningContainer: Color(0xFFFFE9A3),
  warningMark: BoardMarks.doubtLamp,
  rule: Color(0xFF7882A6),
  stage: Color(0xFF0B0E1A),
);

// ----------------------------------------------------------------------------------------------- theme

/// The theme of [ink] in [brightness].
ThemeData buildTheme(BoardInk ink, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = dark ? _darkScheme : _lightScheme;
  final extra = dark ? _darkExtra : _lightExtra;
  final text = _textTheme();
  final overlay = _overlayStyle(scheme.surface);

  final app = AppTheme(
    ink: ink,
    warning: extra.warning,
    onWarning: extra.onWarning,
    warningContainer: extra.warningContainer,
    onWarningContainer: extra.onWarningContainer,
    warningMark: extra.warningMark,
    lampGlow: dark,
    rule: extra.rule,
    stage: extra.stage,
    boardLight: ink.lightSquare,
    boardDark: ink.darkSquare,
    boardHatch: BoardMarks.pieceBlack,
    boardPaper: BoardMarks.paper,
    masthead: _mastheadStyle,
    numeral: _numeralStyle,
    tool: _toolStyle,
    eyebrow: _eyebrowStyle,
    mono: _monoStyle,
    systemOverlay: overlay,
  );

  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Corner.control),
  );
  final focusSide = BorderSide(color: scheme.onSurface, width: 2);
  // Keyboard focus must be visible (Windows): a 2 dp ring in the text colour on top of Material's state layer.
  WidgetStateProperty<BorderSide?> ring([BorderSide? base]) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused) ? focusSide : base,
      );
  const minButton = WidgetStatePropertyAll(Size(64, minTarget));

  ButtonStyle buttonStyle({BorderSide? base, double horizontal = 14}) =>
      ButtonStyle(
        minimumSize: minButton,
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: horizontal),
        ),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        side: ring(base),
        iconSize: const WidgetStatePropertyAll(20),
        elevation: const WidgetStatePropertyAll(0),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    textTheme: text,
    iconTheme: IconThemeData(size: 22, color: scheme.onSurface),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    focusColor: scheme.onSurface.withValues(alpha: 0.16),
    hoverColor: scheme.onSurface.withValues(alpha: 0.07),
    dividerColor: scheme.outlineVariant,
    extensions: [app],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 52,
      // The heavy rule of the scoresheet under the title.
      shape: Border(bottom: BorderSide(color: extra.rule, width: 2)),
      titleTextStyle: _mastheadStyle.copyWith(color: scheme.onSurface),
      systemOverlayStyle: overlay,
      actionsPadding: const EdgeInsets.only(right: Space.xs),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const AppIcon(AppIcons.back),
      closeButtonIconBuilder: (_) => const AppIcon(AppIcons.close),
    ),
    filledButtonTheme: FilledButtonThemeData(style: buttonStyle()),
    elevatedButtonTheme: ElevatedButtonThemeData(style: buttonStyle()),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonStyle(
        base: BorderSide(color: scheme.outline, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: buttonStyle(horizontal: 12)),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(minTarget, minTarget)),
        shape: WidgetStatePropertyAll(controlShape),
        side: ring(),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      focusColor: scheme.onPrimary.withValues(alpha: 0.24),
      hoverColor: scheme.onPrimary.withValues(alpha: 0.12),
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: controlShape,
      extendedTextStyle: text.labelLarge,
      extendedPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      extendedIconLabelSpacing: Space.sm + Space.xs,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      // The selected segment is tinted blue (light theme) or lit (dark): light enough for the black and white
      // side markers inside to read in either state; screens pass `showSelectedIcon: false`. If one forgets, the check is the
      // app's own (AppIcon), never Material's.
      selectedIcon: const AppIcon(AppIcons.check, size: 18),
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, minTarget)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Space.xs),
        ),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelLarge?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? selectedFill(scheme)
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? selectedInk(scheme)
              : states.contains(WidgetState.disabled)
              ? scheme.onSurface.withValues(alpha: 0.38)
              : scheme.onSurface,
        ),
        side: ring(BorderSide(color: scheme.outline, width: 1.5)),
        elevation: const WidgetStatePropertyAll(0),
      ),
    ),
    chipTheme: chipTheme(scheme, text, controlShape),
    switchTheme: SwitchThemeData(
      // No thumb icon: Material only takes an `Icon` (IconData) there and the app draws its icons with
      // Hugeicons. The thumb's position and size carry the state, the track is filled when on.
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : scheme.outline,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      modalBackgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: scheme.onSurfaceVariant,
      dragHandleSize: const Size(32, 4),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Corner.container),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      elevation: 0,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      actionTextColor: scheme.inversePrimary,
      disabledActionTextColor: scheme.onInverseSurface.withValues(alpha: 0.5),
      shape: controlShape,
      insetPadding: const EdgeInsets.all(Space.md),
      showCloseIcon: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.container),
      ),
      titleTextStyle: text.headlineSmall?.copyWith(color: scheme.onSurface),
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.container),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.md + 2,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      textColor: scheme.onSurface,
      titleTextStyle: text.bodyLarge?.copyWith(color: scheme.onSurface),
      subtitleTextStyle: text.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      minTileHeight: 52,
      minVerticalPadding: Space.xs + 2,
      shape: controlShape,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHighest,
      circularTrackColor: scheme.surfaceContainerHighest,
      linearMinHeight: 4,
      borderRadius: BorderRadius.circular(2),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      // Tonal, no shadow: a 1 dp rule in the neutral edges the menu instead.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.control),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      elevation: 0,
      textStyle: text.bodyLarge?.copyWith(color: scheme.onSurface),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Corner.control),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(Corner.control),
      ),
      textStyle: text.bodySmall?.copyWith(color: scheme.onInverseSurface),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(
        scheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
      radius: const Radius.circular(3),
      thickness: const WidgetStatePropertyAll(6),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.28),
      selectionHandleColor: scheme.primary,
    ),
  );
}

/// Fill of a chosen segment or chip: tinted blue on paper, lit blue on the dark desk. Light enough for the black
/// and white side markers to read on it.
Color selectedFill(ColorScheme scheme) => scheme.brightness == Brightness.light
    ? scheme.primaryContainer
    : scheme.primary;

/// Text and icons on [selectedFill].
Color selectedInk(ColorScheme scheme) => scheme.brightness == Brightness.light
    ? scheme.onPrimaryContainer
    : scheme.onPrimary;

/// Filter chips: selected = [selectedFill] with a blue rule, like the selected segment; unselected = no fill (the
/// surface behind it) with `onSurface` text and an `outline` rule; squared corners. Spelled out because the
/// Material default colours are lost as soon as a theme sets `labelStyle` without a colour.
@visibleForTesting
ChipThemeData chipTheme(
  ColorScheme scheme,
  TextTheme text,
  OutlinedBorder shape,
) => ChipThemeData(
  shape: shape,
  // The chip resolves the label colour itself: it has to be a WidgetStateColor inside the style.
  labelStyle: text.labelLarge!.copyWith(
    color: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? selectedInk(scheme)
          : states.contains(WidgetState.disabled)
          ? scheme.onSurface.withValues(alpha: 0.38)
          : scheme.onSurface,
    ),
  ),
  color: WidgetStateProperty.resolveWith(
    (states) =>
        states.contains(WidgetState.selected) ? selectedFill(scheme) : null,
  ),
  side: WidgetStateBorderSide.resolveWith(
    (states) => BorderSide(
      color: states.contains(WidgetState.selected)
          ? scheme.primary
          : scheme.outline,
      width: 1.5,
    ),
  ),
  elevation: 0,
  pressElevation: 0,
  checkmarkColor: selectedInk(scheme),
  iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 18),
  padding: const EdgeInsets.symmetric(horizontal: 2),
);

SystemUiOverlayStyle _overlayStyle(Color page) {
  final icons =
      ThemeData.estimateBrightnessForColor(page) == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: icons == Brightness.light
        ? Brightness.dark
        : Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
    systemNavigationBarContrastEnforced: false,
  );
}
