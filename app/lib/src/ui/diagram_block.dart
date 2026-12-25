// The diagram block (docs/ux-spec.md, 4.2): one sheet per diagram, ruled like a scoresheet. Top to bottom: the
// header (the number, what has to be looked at, remove), the board, who moves, the possible castlings, the moves
// and text of the book when there are any, and one row of named actions: see the original, view from Black, adjust
// the crop, moves and text, PGN, Lichess (on a computer also the FEN). No overflow menu.
//
// The block rebuilds only itself: on its own [Diagram], on the changes of its capture and on the actions' state.
// The shell below is built once and reused while the parent rebuilds with the same number, diagram and actions,
// so a change somewhere else in the list never reaches it. [DiagramSkeleton] is the same sheet with the same
// metrics while a board is still being read, so nothing jumps when the reading arrives.
import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals, visibleForTesting;
import 'package:material_ui/material_ui.dart';

import '../diagram.dart';
import '../session.dart';
import 'board.dart';
import 'equal_row.dart';
import 'home_actions.dart';
import 'icons.dart';
import 'marks.dart';
import 'notes_sheet.dart';
import 'scope.dart';
import 'square_sheet.dart';
import 'theme.dart';
import 'tokens.dart';
import 'tool_row.dart';

/// Widest a block may grow: past this the board would become huge.
const double blockMaxWidth = 440;

/// Margin of the board (and of the controls under it) inside the sheet.
const double _pad = Space.md;

/// How many times the content of any block was built (tests check that unrelated changes do not rebuild it).
@visibleForTesting
int diagramBlockBuilds = 0;

class _Tick extends ChangeNotifier {
  void bump() => notifyListeners();
}

class DiagramBlock extends StatefulWidget {
  const DiagramBlock({
    super.key,
    required this.diagram,
    required this.number,
    required this.actions,
    this.source,
    this.showPeekHint = false,
  });

  final Diagram diagram;

  /// Position of the diagram in the session (1-based).
  final int number;

  final HomeActions actions;

  /// The capture the diagram belongs to; the block follows its changes (reading finished, region being read).
  final SourceImage? source;

  /// Whether this block carries the line "Mantén pulsado el tablero para ver el original." (until it is
  /// dismissed). Only the first block of the session does, and only in one column: in a row of blocks a line in
  /// one of them would push its board out of line with the others.
  final bool showPeekHint;

  @override
  State<DiagramBlock> createState() => DiagramBlockState();
}

class DiagramBlockState extends State<DiagramBlock> {
  final GlobalKey _boardKey = GlobalKey();
  final _Tick _tick = _Tick();
  Widget? _shell;
  bool _showOriginal = false;
  bool _peek = false;
  int? _selected;

  Diagram get _d => widget.diagram;
  HomeActions get _actions => widget.actions;
  Session get _session => _actions.session;
  SourceImage? get _source => widget.source ?? _session.sourceOf(_d);

  @override
  void didUpdateWidget(DiagramBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.diagram != widget.diagram ||
        oldWidget.number != widget.number ||
        oldWidget.actions != widget.actions ||
        oldWidget.showPeekHint != widget.showPeekHint ||
        oldWidget.source != widget.source) {
      _shell = null;
    }
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  /// Local state changes rebuild the content through the shell's listenable, not through [build].
  void _set(VoidCallback change) {
    change();
    if (mounted) _tick.bump();
  }

  // ------------------------------------------------------------------ editing

  void _scrollToBoard() {
    final ctx = _boardKey.currentContext;
    if (ctx == null) return;
    unawaited(
      Scrollable.ensureVisible(
        ctx,
        alignment: 0,
        duration: Motion.of(context, Motion.slow),
        curve: Motion.standard,
      ),
    );
  }

  /// The square editor. While it is open the list leaves room for it under its end ([HomeActions.sheetHeight]);
  /// with [review] the board is scrolled to the top of the list again once that room exists.
  Future<SquareSheetResult?> _sheet(
    int square, {
    bool review = false,
    ValueChanged<int>? onSquare,
  }) async {
    final actions = _actions;
    final result = await showSquareSheet(
      context,
      diagram: _d,
      square: square,
      review: review,
      onSquare: onSquare,
      onHeight: (h) {
        if (h == actions.sheetHeight.value) return;
        actions.sheetHeight.value = h;
        if (review && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _scrollToBoard();
          });
        }
      },
    );
    actions.sheetHeight.value = 0;
    return result;
  }

  Future<void> _edit(int square) async {
    _set(() => _selected = square);
    await _sheet(square);
    if (mounted) _set(() => _selected = null);
  }

  /// "Revisar dudosas": one sheet that walks through every doubtful square. Public so the export bar and the
  /// "Siguiente con dudas" action can open it.
  Future<void> review() async {
    final first = _d.doubtfulSquares;
    if (first.isEmpty || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    _set(() => _selected = first.first);
    _scrollToBoard();
    final result = await _sheet(
      first.first,
      review: true,
      onSquare: (sq) {
        if (mounted) _set(() => _selected = sq);
      },
    );
    if (mounted) _set(() => _selected = null);
    if (result == SquareSheetResult.reviewed) {
      final next = _session.nextWithDoubtsAfter(_d);
      _actions.toast(
        messenger,
        'Todas las casillas revisadas',
        action: next == null ? null : 'Siguiente con dudas',
        onAction: next == null
            ? null
            : () => unawaited(_actions.goToDiagram(next, review: true)),
        duration: next == null
            ? const Duration(seconds: 4)
            : const Duration(seconds: 6),
      );
    }
  }

  void _delete() {
    final messenger = ScaffoldMessenger.of(context);
    final number = widget.number;
    final removed = _session.removeDiagram(_d);
    if (removed == null) return;
    _actions.toast(
      messenger,
      'Diagrama $number quitado',
      action: 'Deshacer',
      onAction: () => _session.restore(removed),
      duration: const Duration(seconds: 6),
    );
  }

  void _adjust() {
    final source = _source;
    if (source != null) {
      unawaited(_actions.cropByHand(context, source, replacing: _d));
    }
  }

  // -------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) => _shell ??= ListenableBuilder(
    listenable: Listenable.merge([_d, _actions, _tick, ?widget.source]),
    builder: (context, _) => _frame(context),
  );

  Widget _frame(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Diagrama ${widget.number}',
    child: _Sheet(child: _content(context)),
  );

  Widget _content(BuildContext context) {
    diagramBlockBuilds++;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final scope = AppScope.maybeOf(context);
    final coordinates = scope?.settings.showCoordinates ?? true;
    final status = _d.status;
    final source = _source;
    final canAdjust =
        source != null &&
        !source.isPending &&
        !_actions.isReadingRegion(source);
    const gutter = EdgeInsets.symmetric(horizontal: _pad);

    return LayoutBuilder(
      builder: (context, c) {
        final side = c.maxWidth - 2 * _pad;
        // In a row of blocks the sheet is stretched to the tallest one: the actions sit at the bottom so they
        // line up across the row; what is optional above them (a forced-turn line, castling chips) only moves
        // the slack.
        final stretched = c.hasBoundedHeight;
        return Column(
          mainAxisSize: stretched ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, status),
            if (_d.fallback && !_d.manual)
              _fallbackNote(context, canAdjust),
            const SizedBox(height: Space.sm),
            Padding(
              padding: gutter,
              child: _board(context, side, coordinates),
            ),
            if (widget.showPeekHint &&
                _d.originalCrop != null &&
                _actions.peekHintVisible)
              Padding(
                padding: const EdgeInsets.fromLTRB(_pad, Space.xs, _pad, 0),
                child: Text(
                  peekHint,
                  key: const ValueKey('peek-hint'),
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_pad, Space.sm, _pad, 0),
              child: _turn(context),
            ),
            _castling(context),
            _notes(context),
            const SizedBox(height: Space.sm),
            if (stretched) const Spacer(),
            _toolRow(context, canAdjust),
          ],
        );
      },
    );
  }

  // ------------------------------------------------------------------- header

  /// One ruled line: the number, what has to be looked at, and remove. In a row of blocks the header is as tall
  /// as the tallest one, so the boards line up.
  Widget _header(BuildContext context, DiagramStatus status) {
    final scheme = Theme.of(context).colorScheme;
    final rule = ColoredBox(
      color: scheme.outlineVariant,
      child: const SizedBox(width: 1),
    );
    return RowHeaderSlot(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(child: DiagramNumber(widget.number)),
              rule,
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: minTarget),
                  child: _status(context, status),
                ),
              ),
              rule,
              SizedBox(
                width: minTarget + Space.xs,
                child: Center(
                  child: IconButton(
                    key: const ValueKey('remove-diagram'),
                    tooltip: 'Quitar diagrama',
                    onPressed: _delete,
                    color: scheme.onSurfaceVariant,
                    icon: const AppIcon(AppIcons.delete, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What is wrong, with what to do:
  ///  * impossible: the first reason, "Y N más" (the full text is the tooltip) and "Cambiar turno" when
  ///    switching the side to move fixes it;
  ///  * doubtful: the highlighted "N casillas dudosas · Revisar" button, ALSO when the position is impossible;
  ///  * "Nada por revisar" when the reading is fine.
  Widget _status(BuildContext context, DiagramStatus status) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    const inset = EdgeInsets.symmetric(horizontal: _pad, vertical: Space.xs);

    if (!status.hasProblems) {
      if (_d.hasDoubts) return _reviewRow(context, status);
      return Padding(
        padding: inset,
        child: Row(
          children: [
            AppIcon(AppIcons.check, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                'Nada por revisar',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    final rest = status.problems.length - 1;
    final reason =
        '${status.problems.first}${rest > 0 ? ' Y $rest más.' : ''}';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: inset,
          child: Tooltip(
            message: status.problemText!,
            child: Semantics(
              label: status.problemText,
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: AppIcon(
                      AppIcons.error,
                      size: 18,
                      color: scheme.error,
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Posición imposible',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelLarge?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                        Text(
                          reason,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_d.switchingTurnFixesCheck)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: Space.sm),
              child: TextButton(
                key: const ValueKey('switch-turn'),
                onPressed: () => _d.turn = _d.turn == 'w' ? 'b' : 'w',
                child: const Text('Cambiar turno'),
              ),
            ),
          ),
        if (_d.hasDoubts) _reviewRow(context, status),
      ],
    );
  }

  /// A highlighter stroke across the header: the one thing that asks to be done.
  Widget _reviewRow(BuildContext context, DiagramStatus status) {
    final text = Theme.of(context).textTheme;
    final app = context.app;
    final on = app.onWarningContainer;
    return Semantics(
      button: true,
      label: '${status.doubtfulText}. Revisar dudosas',
      excludeSemantics: true,
      child: Material(
        color: app.warningContainer,
        child: InkWell(
          key: const ValueKey('review-doubtful'),
          onTap: () => unawaited(review()),
          focusColor: on.withValues(alpha: 0.2),
          hoverColor: on.withValues(alpha: 0.08),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _pad,
                vertical: Space.xs,
              ),
              child: Row(
                children: [
                  AppIcon(AppIcons.warning, size: 20, color: on),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      status.doubtfulText!,
                      style: text.titleSmall?.copyWith(color: on),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Text(
                    'Revisar',
                    style: text.labelLarge?.copyWith(
                      color: on,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AppIcon(AppIcons.go, size: 18, color: on),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The reader found no frame and used the whole image.
  Widget _fallbackNote(BuildContext context, bool canAdjust) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_pad, Space.sm, _pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcon(
                  AppIcons.info,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  'No se encontró el marco del tablero; se leyó la imagen entera.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          TextButton.icon(
            key: const ValueKey('fallback-crop'),
            onPressed: canAdjust ? _adjust : null,
            icon: const AppIcon(AppIcons.crop),
            label: const Text('Recortar a mano'),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- board

  Widget _board(BuildContext context, double side, bool coordinates) {
    final layout = BoardLayout(side, coordinates: coordinates);
    final crop = _d.originalCrop;
    final original = _showOriginal || _peek;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final doubts = [
      for (var i = 0; i < 64; i++)
        _d.isDoubtful(_d.seenFromBlack ? flipSquare(i) : i),
    ];
    return RepaintBoundary(
      child: GestureDetector(
        // Press and hold shows the original while held; the squares' own taps lose the arena to it, so a hold
        // never edits a square.
        onLongPressStart: crop == null ? null : (_) => _set(() => _peek = true),
        onLongPressEnd: crop == null
            ? null
            : (_) {
                _set(() => _peek = false);
                _actions.dismissPeekHint();
              },
        onLongPressCancel: crop == null
            ? null
            : () => _set(() => _peek = false),
        child: SizedBox.square(
          key: _boardKey,
          dimension: side,
          child: Stack(
            children: [
              BoardView(
                diagram: _d,
                size: side,
                blackAtBottom: _d.seenFromBlack,
                selected: _selected,
                onTap: _edit,
              ),
              if (crop != null)
                Positioned.fromRect(
                  rect: layout.boardRect,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      key: const ValueKey('original-overlay'),
                      opacity: original ? 1 : 0,
                      duration: Motion.of(context, Motion.fast),
                      curve: Motion.standard,
                      child: Semantics(
                        image: true,
                        label: 'Original de la captura',
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              crop,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                              filterQuality: FilterQuality.medium,
                              excludeFromSemantics: true,
                            ),
                            CustomPaint(
                              key: const ValueKey('original-doubts'),
                              painter: _DoubtMarks(
                                doubts,
                                dark ? BoardMarks.doubtLamp : BoardMarks.doubt,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------- turn

  Widget _turn(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final forced = _d.forcedTurn;
    final reason = _d.forcedTurnReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<String>(
          showSelectedIcon: false,
          // The segment the position rules out stays non-interactive but readable: full-strength secondary text.
          style: SegmentedButton.styleFrom(
            disabledForegroundColor: scheme.onSurfaceVariant,
          ),
          segments: [
            ButtonSegment(
              value: 'w',
              label: const Text('Mueven blancas'),
              icon: const SideMarker(black: false),
              enabled: forced == null || forced == 'w',
            ),
            ButtonSegment(
              value: 'b',
              label: const Text('Mueven negras'),
              icon: const SideMarker(black: true),
              enabled: forced == null || forced == 'b',
            ),
          ],
          selected: {_d.turn},
          onSelectionChanged: (s) => _d.turn = s.first,
        ),
        if (reason != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: AppIcon(
                    AppIcons.lock,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    reason,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ----------------------------------------------------------------- castling

  /// The castlings the position allows, as toggles in one line. The marker says whose (as in the turn control);
  /// a screen reader hears "Blancas O-O".
  Widget _castling(BuildContext context) {
    final possible = _d.possibleCastling;
    if (possible.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_pad, Space.xs, _pad, 0),
      child: Wrap(
        spacing: Space.xs + 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Enroques',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          for (final right in CastlingRight.values)
            if (possible.contains(right))
              FilterChip(
                key: ValueKey('castling-${right.symbol}'),
                showCheckmark: false,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                label: Semantics(
                  label: right.label,
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SideMarker(
                        black: right.symbol == right.symbol.toLowerCase(),
                        size: 10,
                      ),
                      const SizedBox(width: Space.xs + 1),
                      Text(right.label.split(' ').last),
                    ],
                  ),
                ),
                selected: _d.isCastlingEnabled(right),
                onSelected: (on) => _d.setCastlingEnabled(right, on),
              ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- notes

  void _openNotes() => unawaited(
    showNotesSheet(context, diagram: _d, number: widget.number),
  );

  /// What the book says about the diagram, when there is something: one ruled line, and the first illegal move if
  /// any. With nothing to show the row is not there (the "Jugadas" action adds it).
  Widget _notes(BuildContext context) {
    if (!_d.hasNotes) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final error = _d.movesError;
    final title = [_d.title, _d.text, _d.moves].firstWhere((s) => s.isNotEmpty);
    final count = _d.moves.isEmpty ? 0 : _d.parsedMoves.moveCount;
    final detail = error ?? (count > 0 ? legalMovesText(count) : null);
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: InkWell(
          key: const ValueKey('notes-summary'),
          onTap: _openNotes,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _pad,
                vertical: Space.xs,
              ),
              child: Row(
                children: [
                  AppIcon(
                    error == null ? AppIcons.notes : AppIcons.error,
                    size: 18,
                    color: error == null ? scheme.primary : scheme.error,
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.replaceAll('\n', ' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (detail != null)
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: error == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  AppIcon(
                    AppIcons.go,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ actions

  void _toggleOriginal() {
    final show = !_showOriginal;
    _set(() => _showOriginal = show);
    if (show) _actions.dismissPeekHint();
  }

  /// One row of named actions under the board. Lichess is the main one; "Quitar diagrama" is in the header, away
  /// from them.
  Widget _toolRow(BuildContext context, bool canAdjust) {
    final black = _d.seenFromBlack;
    final canShare = _actions.canShare;
    return ToolRow(
      tools: [
        if (_d.originalCrop != null)
          Tool(
            id: 'compare',
            icon: AppIcons.original,
            label: 'Original',
            tooltip: 'Ver el original de la captura',
            toggled: _showOriginal,
            onTap: _toggleOriginal,
          ),
        Tool(
          id: 'flip',
          icon: AppIcons.flip,
          label: 'Voltear',
          tooltip: black ? 'Ver desde las blancas' : 'Ver desde las negras',
          toggled: black,
          onTap: _d.rotate180,
        ),
        Tool(
          id: 'adjust-crop',
          icon: AppIcons.crop,
          label: 'Recorte',
          tooltip: 'Ajustar recorte',
          onTap: canAdjust ? _adjust : null,
        ),
        Tool(
          id: 'notes',
          icon: AppIcons.notes,
          label: 'Jugadas',
          tooltip: _d.hasNotes
              ? 'Editar jugadas y texto'
              : 'Añadir jugadas y texto',
          onTap: _openNotes,
        ),
        if (canShare)
          Tool(
            id: 'share-pgn',
            icon: AppIcons.share,
            label: 'PGN',
            tooltip: 'Compartir o copiar PGN',
            onTap: () => unawaited(
              _actions.sharePgn(context, _session.pgnOf(_d), fen: _d.fen),
            ),
          )
        else ...[
          Tool(
            id: 'copy-pgn',
            icon: AppIcons.copy,
            label: 'PGN',
            tooltip: 'Copiar PGN',
            onTap: () => unawaited(
              _actions.copy(context, _session.pgnOf(_d), 'PGN copiado'),
            ),
          ),
          Tool(
            id: 'copy-fen',
            icon: AppIcons.copy,
            label: 'FEN',
            tooltip: 'Copiar FEN',
            onTap: () => unawaited(
              _actions.copy(context, _d.fen, 'FEN copiado'),
            ),
          ),
        ],
        Tool(
          id: 'lichess',
          icon: AppIcons.openExternal,
          label: 'Lichess',
          tooltip: 'Analizar en Lichess',
          primary: true,
          onTap: () => unawaited(_actions.openLichess(context, _d)),
        ),
      ],
    );
  }
}

/// The sheet of a diagram: flush to the sides with a rule above and below on a phone, boxed when wider.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = BorderSide(color: scheme.outlineVariant);
    final flat = MediaQuery.sizeOf(context).width < Breakpoint.flush;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: flat
          ? Border(top: line, bottom: line)
          : RoundedRectangleBorder(
              side: line,
              borderRadius: BorderRadius.circular(Corner.container),
            ),
      clipBehavior: flat ? Clip.none : Clip.antiAlias,
      child: child,
    );
  }
}

/// The doubtful corner marks over the "Original" picture: the same amber rule and corner triangle the board
/// draws, so the squares the reader doubted can be looked at in the book's own picture. [doubts] are by screen
/// position (row-major from the top-left).
class _DoubtMarks extends CustomPainter {
  const _DoubtMarks(this.doubts, this.color);

  final List<bool> doubts;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    final thin = cell < 24;
    final rule = thin ? 1.0 : 2.0;
    final t = (cell * 0.36).clamp(7.0, 22.0);
    for (var i = 0; i < 64; i++) {
      if (!doubts[i]) continue;
      final rect = Rect.fromLTWH((i % 8) * cell, (i ~/ 8) * cell, cell, cell);
      canvas.drawRect(
        rect.deflate(rule / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rule
          ..color = color,
      );
      canvas.drawRect(
        rect.deflate(rule + 0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = BoardMarks.doubtEdge,
      );
      final tri = Path()
        ..moveTo(rect.right - t, rect.top + rule)
        ..lineTo(rect.right - rule, rect.top + rule)
        ..lineTo(rect.right - rule, rect.top + t)
        ..close();
      canvas.drawPath(tri, Paint()..color = color);
      canvas.drawPath(
        tri,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round
          ..color = BoardMarks.doubtEdge,
      );
    }
  }

  @override
  bool shouldRepaint(_DoubtMarks old) =>
      color != old.color || !listEquals(doubts, old.doubts);
}

// ------------------------------------------------------------------------------------------------ skeleton

/// A block-shaped placeholder for a board that is located but not read yet: the same sheet and metrics, the empty
/// board of the chosen ink where the reading will appear, bars where the text will be. It pulses softly, except
/// when the system asks to remove animations.
class DiagramSkeleton extends StatefulWidget {
  const DiagramSkeleton({super.key});

  @override
  State<DiagramSkeleton> createState() => _DiagramSkeletonState();
}

class _DiagramSkeletonState extends State<DiagramSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.5,
    end: 1,
  ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      unawaited(_pulse.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(BuildContext context, double height, {double? width}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(Corner.control),
        ),
        child: SizedBox(height: height, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Leyendo un diagrama',
      container: true,
      child: ExcludeSemantics(
        child: _Sheet(
          child: LayoutBuilder(
            builder: (context, c) => FadeTransition(
              opacity: _opacity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RowHeaderSlot(
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      child: SizedBox(
                        height: minTarget,
                        child: Row(
                          children: [
                            SizedBox(
                              width: numberCellWidth,
                              child: Center(
                                child: _bar(context, 26, width: 18),
                              ),
                            ),
                            const SizedBox(width: _pad),
                            _bar(context, 16, width: 140),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _pad),
                    child: BoardView.preview(
                      grid: List<int>.filled(64, 0),
                      size: c.maxWidth - 2 * _pad,
                      showCoordinates: true,
                      semanticLabel: 'Tablero vacío',
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _pad),
                    child: _bar(context, minTarget),
                  ),
                  const SizedBox(height: Space.sm),
                  _bar(context, toolHeight),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
