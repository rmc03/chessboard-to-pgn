// Home / session screen (docs/ux-spec.md, 4.1): the first-run sheet, then the captures read so far as groups of
// diagram sheets, with "Añadir captura", the export bar and, at the end of the list, "Quitar todas las capturas".
// No overflow menus anywhere: every action is a visible button.
//
//   < 480 dp   one column, the sheets flush to the sides of the screen; wider, boxed sheets
//   < 600 dp   with the export bar, "Añadir captura" is a 48 dp button at the end of the bar (a floating button
//              would cover the sheets), without it the extended FAB floats
//   >= 600 dp  the extended FAB is docked at the end of the export bar
//   >= 840 dp  two columns           >= 1240 dp three columns        sheets never grow past [blockMaxWidth]
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../main.dart' show kAppVersion;
import '../diagram.dart';
import '../export.dart' as exporter;
import '../session.dart';
import 'board.dart';
import 'capture_thumb.dart';
import 'diagram_block.dart';
import 'equal_row.dart';
import 'export_bar.dart';
import 'home_actions.dart';
import 'icons.dart';
import 'marks.dart';
import 'scope.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'tokens.dart';

export 'home_actions.dart' show CropRegionFn, ImageSourceFn;

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.pickImage,
    this.cropRegion,
    this.saveFile,
    this.shareText,
    this.shareFile,
    this.openUri,
    this.canShare,
    this.now,
    this.platform,
  });

  /// The image picker (the gallery by default).
  final ImageSourceFn? pickImage;

  /// The manual crop screen ([showCropPage] by default).
  final CropRegionFn? cropRegion;

  final exporter.SaveFileFn? saveFile;
  final exporter.ShareTextFn? shareText;
  final exporter.ShareFileFn? shareFile;

  /// Opens a link outside the app (Lichess).
  final exporter.OpenUriFn? openUri;

  /// Whether to offer sharing; [exporter.canShare] (Android) by default.
  final bool? canShare;

  final DateTime Function()? now;

  /// The platform the wording follows ("Elige la imagen de tu galería" on Android); [defaultTargetPlatform] by
  /// default.
  final TargetPlatform? platform;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _headerKeys = {};
  final Map<Diagram, GlobalKey<DiagramBlockState>> _blockKeys = {};
  bool _peekToastQueued = false;
  HomeActions? _actions;

  HomeActions get actions => _actions!;
  Session get session => actions.session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_actions == null) {
      final scope = AppScope.of(context);
      _actions =
          HomeActions(
              session: scope.session,
              pickImage: widget.pickImage,
              cropRegion: widget.cropRegion,
              saveFile: widget.saveFile,
              shareText: widget.shareText,
              shareFile: widget.shareFile,
              openUri: widget.openUri,
              canShare: widget.canShare,
              now: widget.now,
            )
            ..onCaptureAdded = _reveal
            ..onRevealDiagram = _revealDiagram;
    }
  }

  @override
  void dispose() {
    _actions?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _headerKey(SourceImage s) =>
      _headerKeys.putIfAbsent(s.id, GlobalKey.new);

  GlobalKey<DiagramBlockState> _blockKey(Diagram d) =>
      _blockKeys.putIfAbsent(d, GlobalKey<DiagramBlockState>.new);

  /// Scrolls the list to the group of a capture that was just added.
  void _reveal(SourceImage source, {int attempt = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _headerKeys[source.id]?.currentContext;
      if (ctx != null) {
        unawaited(
          Scrollable.ensureVisible(
            ctx,
            alignment: 0,
            duration: Motion.of(context, Motion.slow),
            curve: Motion.emphasized,
          ),
        );
      } else if (attempt < 3 && _scroll.hasClients) {
        // The group is far below what is built: go to the end, where new captures are, and look again.
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
        _reveal(source, attempt: attempt + 1);
      }
    });
  }

  /// Scrolls to the block of [diagram], however far it is (the list is lazy: blocks off screen are not built, so
  /// it walks towards the block until it exists), and opens its review when asked.
  Future<void> _revealDiagram(Diagram diagram, {bool review = false}) async {
    final key = _blockKey(diagram);
    for (var attempt = 0; attempt < 60; attempt++) {
      if (!mounted) return;
      if (!_scroll.hasClients) return;
      final ctx = key.currentContext;
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0,
          duration: Motion.of(context, Motion.slow),
          curve: Motion.standard,
        );
        break;
      }
      final target = session.numberOf(diagram);
      final built = [
        for (final e in _blockKeys.entries)
          if (e.value.currentContext != null) session.numberOf(e.key),
      ];
      final forward = built.isEmpty || target > built.reduce(math.max);
      final position = _scroll.position;
      final step = position.viewportDimension * 0.7;
      final to = (position.pixels + (forward ? step : -step)).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (to == position.pixels) return;
      _scroll.jumpTo(to);
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
    if (review && mounted) await _blockKeys[diagram]?.currentState?.review();
  }

  /// The count of diagrams with warnings in the export bar: the first of them, with its review when it has
  /// doubtful squares.
  void _onWarnings(Diagram first) =>
      unawaited(_revealDiagram(first, review: first.hasDoubts));

  void _removeSource(SourceImage source) {
    final messenger = ScaffoldMessenger.of(context);
    final title = source.title;
    final removed = session.removeSource(source);
    if (removed == null) return;
    actions.toast(
      messenger,
      '$title quitada',
      action: removed.restorable ? 'Deshacer' : null,
      onAction: () => session.restoreSource(removed),
      duration: const Duration(seconds: 6),
    );
  }

  void _clearAll() {
    final messenger = ScaffoldMessenger.of(context);
    final cleared = session.clear();
    if (cleared == null) return;
    actions.toast(
      messenger,
      'Capturas quitadas',
      action: cleared.isEmpty ? null : 'Deshacer',
      onAction: () => session.restoreCleared(cleared),
      duration: const Duration(seconds: 6),
    );
  }

  /// On a window with several columns the hint "Mantén pulsado el tablero para ver el original." cannot live in
  /// a block (the boards of a row would stop lining up): the first time a diagram has an original it is said once
  /// in a snackbar instead.
  void _queuePeekToast() {
    if (_peekToastQueued) return;
    _peekToastQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _peekToastQueued = false;
      if (!mounted || !actions.peekHintVisible) return;
      actions.toast(
        ScaffoldMessenger.of(context),
        peekHint,
        duration: const Duration(seconds: 6),
      );
      actions.dismissPeekHint();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): () =>
            unawaited(actions.pick(context)),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          if (session.diagramCount > 0) unawaited(actions.saveAll(context));
        },
      },
      child: Focus(
        autofocus: true,
        child: ListenableBuilder(
          listenable: Listenable.merge([session, actions]),
          builder: (context, _) {
            final width = MediaQuery.sizeOf(context).width;
            final wide = width >= Breakpoint.expanded;
            final phone = width < Breakpoint.medium;
            final empty = session.isEmpty;
            final hasBar = session.diagramCount > 0;
            // Where "Añadir captura" lives: in the export bar (an icon button on a phone, the extended FAB from
            // 600 dp) while there is a bar, floating over the list only while there is none yet.
            final floating = !empty && !hasBar;
            if (wide &&
                actions.peekHintVisible &&
                session.diagrams.any((d) => d.originalCrop != null)) {
              _queuePeekToast();
            }
            return Scaffold(
              backgroundColor: scheme.surface,
              appBar: AppBar(
                title: const Text('Chess to PGN'),
                actions: [
                  IconButton(
                    icon: const AppIcon(AppIcons.settings),
                    tooltip: 'Ajustes',
                    onPressed: () => SettingsPage.open(
                      context,
                      appVersion: kAppVersion,
                      openUri: widget.openUri,
                    ),
                  ),
                ],
              ),
              body: empty
                  ? _EmptyState(
                      onPick: () => unawaited(actions.pick(context)),
                      android:
                          (widget.platform ?? defaultTargetPlatform) ==
                          TargetPlatform.android,
                    )
                  : _list(context, floatingFab: floating, inline: !wide),
              floatingActionButton: floating ? _fab() : null,
              bottomNavigationBar: hasBar
                  ? ExportBar(
                      actions: actions,
                      horizontalPadding: wide ? _sidePadding(width) : null,
                      trailing: phone ? _addButton() : _fab(),
                      trailingWidth: phone
                          ? minTarget
                          : ExportBar.extendedFabWidth(context),
                      onWarnings: _onWarnings,
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }

  void _add() => unawaited(actions.pick(context));

  /// "Añadir captura": the extended FAB (floating, or docked in the export bar).
  Widget _fab() => FloatingActionButton.extended(
    key: const ValueKey('add-capture'),
    heroTag: null,
    onPressed: _add,
    icon: const AppIcon(AppIcons.addCapture),
    label: const Text('Añadir captura'),
  );

  /// "Añadir captura" on a phone, at the end of the export bar: a filled 48 dp button, so nothing floats over the
  /// sheets.
  Widget _addButton() => IconButton.filled(
    key: const ValueKey('add-capture'),
    tooltip: 'Añadir captura',
    onPressed: _add,
    // spelled out: the app's icon theme would otherwise colour the glyph like any other icon
    style: IconButton.styleFrom(
      fixedSize: const Size.square(minTarget),
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
    ),
    icon: const AppIcon(AppIcons.addCapture),
  );

  // ---------------------------------------------------------------- the list

  static int _columnsFor(double width) => width >= Breakpoint.wide
      ? 3
      : width >= Breakpoint.expanded
      ? 2
      : 1;

  static const double _gap = Space.lg;

  /// Height of the extended FAB.
  static const double _fabHeight = 56;

  /// Below 600 dp the sheets run from edge to edge.
  static double _contentWidth(double width) {
    if (width < Breakpoint.flush) return width;
    final cols = _columnsFor(width);
    return math.min(
      width - 2 * Space.gutter(width),
      cols * blockMaxWidth + (cols - 1) * _gap,
    );
  }

  static double _sidePadding(double width) =>
      (width - _contentWidth(width)) / 2;

  Widget _list(
    BuildContext context, {
    required bool floatingFab,
    required bool inline,
  }) {
    final padding = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final cols = _columnsFor(width);
        final side = math.max(
          _sidePadding(width),
          math.max(padding.left, padding.right),
        );
        // The FAB floats over the end of the list only while there is no export bar (the first capture is still
        // being read): the padding is its height plus the margin the Scaffold leaves under it and the same
        // again above it. (The bar is not part of this: the Scaffold lays the list out above it.)
        final room = floatingFab
            ? _fabHeight + 2 * Space.lg + padding.bottom
            : Space.xl;
        final sources = session.sources;
        _blockKeys.removeWhere(
          (d, _) => !sources.any((s) => s.diagrams.contains(d)),
        );
        var before = 0;
        final groups = <Widget>[];
        for (final source in sources) {
          groups.add(
            _GroupHost(
              key: ValueKey('group-${source.id}'),
              source: source,
              first: identical(source, sources.first),
              before: before,
              columns: cols,
              inlineHint: inline,
              actions: actions,
              headerKey: _headerKey(source),
              blockKey: _blockKey,
              onRemove: _removeSource,
            ),
          );
          before += source.diagrams.length;
        }
        return ValueListenableBuilder<double>(
          // while the square editor is open the list can be scrolled past its end by the height of the sheet
          valueListenable: actions.sheetHeight,
          builder: (context, sheet, _) => CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, room + sheet),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    ...groups,
                    SliverToBoxAdapter(
                      child: Padding(
                        // flush sheets have no side margin: give the button one
                        padding: EdgeInsets.only(
                          top: Space.sm,
                          left: width < Breakpoint.flush ? Space.xs : 0,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _ClearAll(onPressed: _clearAll),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------------------------- clear everything

/// The one quiet way to empty the session, after the last group (it used to hide in a menu of the app bar).
class _ClearAll extends StatelessWidget {
  const _ClearAll({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const ValueKey('clear-all'),
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    onPressed: onPressed,
    icon: const AppIcon(AppIcons.deleteAll),
    label: const Text('Quitar todas las capturas'),
  );
}

// ------------------------------------------------------------------------------------------------- group

/// One capture: its header, its rows of blocks and skeletons, and its failure strip. It follows its own
/// [SourceImage]; a change of another capture (or of a diagram in another group) does not rebuild it, because the
/// same widget tree is handed back to the framework while the inputs are the same.
class _GroupHost extends StatefulWidget {
  const _GroupHost({
    super.key,
    required this.source,
    required this.first,
    required this.before,
    required this.columns,
    required this.inlineHint,
    required this.actions,
    required this.headerKey,
    required this.blockKey,
    required this.onRemove,
  });

  final SourceImage source;
  final bool first;

  /// Diagrams in the captures before this one (the numbers go on from there).
  final int before;
  final int columns;

  /// The hint about pressing and holding the board goes in the first block (a window with one column).
  final bool inlineHint;
  final HomeActions actions;
  final GlobalKey headerKey;
  final GlobalKey<DiagramBlockState> Function(Diagram) blockKey;
  final void Function(SourceImage) onRemove;

  @override
  State<_GroupHost> createState() => _GroupHostState();
}

class _GroupHostState extends State<_GroupHost> {
  Widget? _shell;

  static const double _gap = Space.lg;

  @override
  void didUpdateWidget(_GroupHost old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source ||
        old.first != widget.first ||
        old.before != widget.before ||
        old.columns != widget.columns ||
        old.inlineHint != widget.inlineHint ||
        old.actions != widget.actions) {
      _shell = null;
    }
  }

  @override
  Widget build(BuildContext context) => _shell ??= ListenableBuilder(
    listenable: Listenable.merge([widget.source, widget.actions]),
    builder: (context, _) => _group(),
  );

  Widget _group() {
    final source = widget.source;
    final cols = widget.columns;
    final diagrams = List<Diagram>.of(source.diagrams);
    final skeletons = source.status == SourceStatus.reading
        ? (source.found == null ? 1 : source.skeletons)
        : 0;
    final strip =
        source.status == SourceStatus.failed ||
        source.status == SourceStatus.noBoards;
    final count = diagrams.length + skeletons;
    final rows = (count / cols).ceil();
    // sheets stacked on a phone sit close; side by side they need air
    final below = cols == 1 ? Space.sm : _gap;

    Widget item(int i) {
      if (i < diagrams.length) {
        final d = diagrams[i];
        return DiagramBlock(
          key: widget.blockKey(d),
          diagram: d,
          number: widget.before + i + 1,
          actions: widget.actions,
          source: source,
          showPeekHint: widget.inlineHint && widget.first && i == 0,
        );
      }
      return DiagramSkeleton(
        key: ValueKey('skeleton-${source.id}-${i - diagrams.length}'),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: _CaptureHeader(
            key: widget.headerKey,
            source: source,
            first: widget.first,
            actions: widget.actions,
            onRemove: () => widget.onRemove(source),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, r) => Padding(
              padding: EdgeInsets.only(bottom: below),
              child: EqualHeightRow(
                columns: cols,
                gap: _gap,
                children: [
                  for (var j = 0; j < cols; j++)
                    if (r * cols + j < count) item(r * cols + j),
                ],
              ),
            ),
            childCount: rows,
          ),
        ),
        if (strip)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: below),
              child: _StatusStrip(
                key: ValueKey('strip-${source.id}'),
                source: source,
                actions: widget.actions,
                onRemove: () => widget.onRemove(source),
                wide: cols > 1,
              ),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------------------------------ group header

class _CaptureHeader extends StatelessWidget {
  const _CaptureHeader({
    super.key,
    required this.source,
    required this.first,
    required this.actions,
    required this.onRemove,
  });

  final SourceImage source;
  final bool first;
  final HomeActions actions;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final done = source.status == SourceStatus.done;
    final progress = source.progressText;
    final readingRegion = actions.isReadingRegion(source);
    final busy = source.isPending || readingRegion;
    final progressLine = readingRegion ? 'Leyendo el recorte…' : progress;

    // on a phone the sheets are flush, so the header keeps its own margin
    final flush = MediaQuery.sizeOf(context).width < Breakpoint.flush;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        flush ? Space.sm : 0,
        // the first one starts right under the app bar's rule: the row's own slack is margin enough
        first ? 0 : Space.md,
        flush ? Space.xs : 0,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minTarget),
            child: Row(
              children: [
                CaptureThumb(source: source),
                const SizedBox(width: Space.xs),
                Expanded(
                  // the name, then the count; at a narrow width or a large text the count goes under the name
                  child: Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        header: true,
                        label: source.title,
                        excludeSemantics: true,
                        child: Eyebrow(source.title, color: scheme.onSurface),
                      ),
                      if (done)
                        Text(
                          source.diagramCountText,
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('capture-crop'),
                  tooltip: 'Recortar otro tablero a mano',
                  onPressed: busy
                      ? null
                      : () => unawaited(actions.cropByHand(context, source)),
                  icon: const AppIcon(AppIcons.crop, size: 20),
                ),
                IconButton(
                  key: const ValueKey('capture-remove'),
                  tooltip: 'Quitar captura',
                  onPressed: onRemove,
                  icon: const AppIcon(AppIcons.delete, size: 20),
                ),
              ],
            ),
          ),
          if (progressLine != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                progressLine,
                style: text.bodyMedium?.tabular.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            if (source.status != SourceStatus.queued)
              LinearProgressIndicator(
                value: readingRegion ? null : source.progress,
                semanticsLabel: progressLine,
                borderRadius: BorderRadius.circular(2),
              ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------ failure strip

/// A capture that could not be read, inline in its group, with what happened and the way out. On a window with
/// several columns it is a band across the content column (message at the start, actions at the end) instead of
/// a block-sized box stuck in the first column.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    super.key,
    required this.source,
    required this.actions,
    required this.onRemove,
    required this.wide,
  });

  final SourceImage source;
  final HomeActions actions;
  final VoidCallback onRemove;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final failed = source.status == SourceStatus.failed;
    final bg = failed ? scheme.errorContainer : scheme.surfaceContainerHigh;
    final fg = failed ? scheme.onErrorContainer : scheme.onSurface;
    final message = failed
        ? source.errorMessage ??
              'No se pudo leer esta captura. Inténtalo de nuevo.'
        : 'No se encontró ningún tablero en esta captura. Si el diagrama es pequeño, recórtalo a mano.';
    final busy = actions.isReadingRegion(source);
    final lead = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(failed ? AppIcons.error : AppIcons.noBoard, color: fg),
        const SizedBox(width: Space.md),
        Expanded(
          child: Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(color: fg),
          ),
        ),
      ],
    );
    final buttons = Wrap(
      spacing: Space.sm,
      runSpacing: Space.xs,
      children: [
        if (failed)
          FilledButton.tonalIcon(
            onPressed: () => actions.session.retry(source),
            icon: const AppIcon(AppIcons.retry),
            label: const Text('Reintentar'),
          )
        else
          FilledButton.tonalIcon(
            onPressed: busy
                ? null
                : () => unawaited(actions.cropByHand(context, source)),
            icon: const AppIcon(AppIcons.crop),
            label: const Text('Recortar a mano'),
          ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: fg),
          onPressed: onRemove,
          child: const Text('Quitar captura'),
        ),
      ],
    );
    // the sheet of a capture with nothing in it: flush and ruled on a phone, boxed when wider
    final flush = MediaQuery.sizeOf(context).width < Breakpoint.flush;
    final line = BorderSide(
      color: failed ? scheme.error : scheme.outlineVariant,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        border: flush
            ? Border(top: line, bottom: line)
            : Border.fromBorderSide(line),
        borderRadius: flush ? null : BorderRadius.circular(Corner.container),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: lead),
                  const SizedBox(width: Space.lg),
                  buttons,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  lead,
                  const SizedBox(height: Space.sm),
                  buttons,
                ],
              ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------- empty state

/// First run: the name of the job, an example of what comes out (drawn with the current ink and pieces) and the
/// three steps; the one button stays at the bottom, in reach of the thumb. Two columns on wide windows.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onPick, required this.android});

  final VoidCallback onPick;
  final bool android;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final wide = width >= Breakpoint.expanded;
        final gutter = Space.gutter(width);
        final left = math.max(gutter, padding.left);
        final right = math.max(gutter, padding.right);
        final title = _Title(wide: wide);
        final steps = _Steps(android: android);
        final action = _Action(onPick: onPick);

        if (wide) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              left,
              Space.lg,
              right,
              Space.xl + padding.bottom,
            ),
            child: ConstrainedBox(
              // centred in the window when it is taller than the content
              constraints: BoxConstraints(
                minHeight: math.max(
                  0,
                  c.maxHeight - Space.lg - Space.xl - padding.bottom,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _Example(maxSide: 440, maxBoard: 416),
                        ),
                      ),
                      const SizedBox(width: Space.xxl),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                title,
                                const SizedBox(height: Space.lg),
                                steps,
                                const SizedBox(height: Space.xl),
                                action,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // On a phone the example board gives way to what is around it, so the title, the example and the three
        // steps fit above the pinned button where the screen allows (short phones and large text scroll).
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        final maxBoard = math.max(
          180.0,
          c.maxHeight - (340 + 150 * (scale - 1)),
        );
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(left, Space.md, right, Space.sm),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        title,
                        const SizedBox(height: Space.md),
                        _Example(maxSide: 440, maxBoard: maxBoard),
                        const SizedBox(height: Space.md),
                        steps,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                left,
                Space.sm,
                right,
                Space.sm + padding.bottom,
              ),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: action,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      child: Text(
        'Pasa tus diagramas a PGN',
        style: wide ? text.headlineMedium : text.headlineSmall,
      ),
    );
  }
}

/// A diagram sheet in miniature: the number, the doubtful squares the product points out and the board of the
/// current ink and pieces. It is labelled "Ejemplo" and its number is muted: it is not yours.
class _Example extends StatelessWidget {
  const _Example({required this.maxSide, required this.maxBoard});

  final double maxSide;

  /// The most the board may take (dp), whatever the width.
  final double maxBoard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final app = context.app;
    final line = BorderSide(color: scheme.outlineVariant);
    final rule = ColoredBox(
      color: scheme.outlineVariant,
      child: const SizedBox(width: 1),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxSide),
      child: Semantics(
        container: true,
        label: 'Ejemplo de diagrama leído, con dos casillas dudosas',
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              border: Border.fromBorderSide(line),
              borderRadius: BorderRadius.circular(Corner.container),
            ),
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const DiagramNumber(1, muted: true),
                        rule,
                        Expanded(
                          child: ColoredBox(
                            color: app.warningContainer,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Space.md,
                                ),
                                child: Row(
                                  children: [
                                    AppIcon(
                                      AppIcons.warning,
                                      size: 18,
                                      color: app.onWarningContainer,
                                    ),
                                    const SizedBox(width: Space.sm),
                                    Expanded(
                                      child: Text(
                                        '2 casillas dudosas',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              color: app.onWarningContainer,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        rule,
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.md,
                            ),
                            child: Text(
                              'Ejemplo',
                              key: const ValueKey('example-label'),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: scheme.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.all(Space.sm),
                    child: LayoutBuilder(
                      builder: (context, c) => Center(
                        child: BoardView.fromGrid(
                          grid: sampleGrid(),
                          doubtful: (sq) => sq == 21 || sq == 18,
                          size: math.min(c.maxWidth, maxBoard),
                          semanticLabel: 'Ejemplo de tablero',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The three steps as a ruled list.
class _Steps extends StatelessWidget {
  const _Steps({required this.android});

  final bool android;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = BorderSide(color: scheme.outlineVariant);
    final steps = [
      'Haz una captura de la página',
      android ? 'Elige la imagen de tu galería' : 'Elige la imagen',
      'Revisa y exporta',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: line,
                bottom: i == steps.length - 1 ? line : BorderSide.none,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Row(
                children: [
                  SizedBox(
                    width: numberCellWidth,
                    child: ExcludeSemantics(
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: context.app.masthead.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: Text(step, style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "Elegir captura" and the privacy line under it.
class _Action extends StatelessWidget {
  const _Action({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: onPick,
          icon: const AppIcon(AppIcons.addCapture),
          label: const Text('Elegir captura'),
        ),
        const SizedBox(height: Space.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(AppIcons.privacy, size: 14, color: scheme.onSurfaceVariant),
            const SizedBox(width: Space.xs + 2),
            Flexible(
              child: Text(
                'Todo se procesa en el dispositivo.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
