// Ajustes (docs/ux-spec.md, 4.4): theme, ink, board style, coordinates, piece set and "Acerca de".
//
// A live preview board is fixed at the top (compact width) or in its own column (>= 840 dp wide, where the
// controls sit to its right in a constrained column, not a stretched phone). Every change goes straight to
// the [AppSettings] of the `AppScope`, which applies it live and persists it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../export.dart' as exporter;
import '../settings.dart';
import '../update.dart';
import 'board.dart';
import 'icons.dart';
import 'pieces.dart';
import 'scope.dart';
import 'theme.dart';
import 'tokens.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.appVersion,
    this.fetchRelease,
    this.openUri,
  });

  /// Shown in "Acerca de" (from the pubspec; the app passes it in).
  final String appVersion;

  /// Replace the update check and the browser in tests.
  final FetchReleaseFn? fetchRelease;
  final exporter.OpenUriFn? openUri;

  /// Pushes the page on the nearest navigator.
  static Future<void> open(
    BuildContext context, {
    required String appVersion,
    exporter.OpenUriFn? openUri,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsPage(appVersion: appVersion, openUri: openUri),
      settings: const RouteSettings(name: '/ajustes'),
    ),
  );

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The piece-set tiles show every set: parse them all once, now.
    final scope = AppScope.maybeOf(context);
    if (scope != null) unawaited(scope.catalog.ensureAllLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= Breakpoint.expanded;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: SafeArea(
        top: false,
        child: wide
            ? _WideLayout(scope: scope, page: widget)
            : _CompactLayout(scope: scope, page: widget),
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------- layouts

class _CompactLayout extends StatelessWidget {
  const _CompactLayout({required this.scope, required this.page});

  final AppScope scope;
  final SettingsPage page;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final gutter = Space.gutter(size.width);
    final side = (size.width * 0.48)
        .clamp(150.0, 200.0)
        .clamp(0.0, size.height * 0.28);
    return Column(
      children: [
        // The preview stays put while the controls scroll under it.
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: ColoredBox(
            color: scheme.surfaceContainerLow,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                child: Center(
                  child: _Preview(settings: scope.settings, side: side),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _Controls(
                scope: scope,
                page: page,
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, Space.xl),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.scope, required this.page});

  final AppScope scope;
  final SettingsPage page;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final settings = scope.settings;
    final ink = boardInkById(settings.inkId);
    final set = scope.catalog.resolve(settings.pieceSetId);
    final summary = [
      ink.name,
      _styleNames[settings.boardStyle]!,
      set.name,
    ].join(' · ');
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 392,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(Corner.container),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(Space.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Preview(settings: settings, side: 344),
                        const SizedBox(height: Space.lg),
                        Text(
                          summary,
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Space.xxl),
              Expanded(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: _Controls(
                      scope: scope,
                      page: page,
                      padding: const EdgeInsets.only(bottom: Space.xl),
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
}

/// The live preview: a real position in the current ink, style, piece set and coordinates.
class _Preview extends StatelessWidget {
  const _Preview({required this.settings, required this.side});

  final AppSettings settings;
  final double side;

  @override
  Widget build(BuildContext context) => BoardView.preview(
    size: side,
    showCoordinates: settings.showCoordinates,
    semanticLabel: 'Vista previa del tablero',
  );
}

// ---------------------------------------------------------------------------------------------- controls

class _Controls extends StatelessWidget {
  const _Controls({
    required this.scope,
    required this.page,
    required this.padding,
  });

  final AppScope scope;
  final SettingsPage page;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final settings = scope.settings;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: padding,
      children: [
        const _Section('Apariencia'),
        const _Label('Tema'),
        SegmentedButton<ThemeMode>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
            ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
          ],
          selected: {settings.themeMode},
          onSelectionChanged: (s) => unawaited(settings.setThemeMode(s.first)),
        ),
        const SizedBox(height: Space.md),
        const _Label('Tinta del tablero'),
        _InkPicker(
          selectedId: settings.inkId,
          onSelected: (id) => unawaited(settings.setInkId(id)),
        ),
        const _Section('Tablero'),
        const _Label('Estilo'),
        SegmentedButton<BoardStyle>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: BoardStyle.flat, label: Text('Liso')),
            ButtonSegment(value: BoardStyle.hatched, label: Text('Rayado')),
            ButtonSegment(value: BoardStyle.printed, label: Text('Impreso')),
          ],
          selected: {settings.boardStyle},
          onSelectionChanged: (s) => unawaited(settings.setBoardStyle(s.first)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Coordenadas'),
          subtitle: const Text('Letras y números en las casillas'),
          value: settings.showCoordinates,
          onChanged: (v) => unawaited(settings.setShowCoordinates(v)),
        ),
        const SizedBox(height: Space.xs),
        const _Label('Piezas'),
        _PieceGrid(
          catalog: scope.catalog,
          selectedId: scope.catalog.resolve(settings.pieceSetId).id,
          boardStyle: settings.boardStyle,
          onSelected: (id) => unawaited(settings.setPieceSetId(id)),
        ),
        const _Section('Acerca de'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          leading: const AppIcon(AppIcons.info),
          title: const Text('Versión'),
          trailing: Text(
            page.appVersion,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        _UpdateCheck(
          appVersion: page.appVersion,
          fetch: page.fetchRelease ?? fetchLatestRelease,
          openUri: page.openUri,
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: AppIcon(AppIcons.privacy),
          title: Text('Todo se procesa en el dispositivo.'),
          subtitle: Text('Las capturas no salen del móvil ni del ordenador.'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(AppIcons.licenses),
          title: const Text('Licencias'),
          subtitle: const Text('Piezas, fuentes y paquetes'),
          trailing: const AppIcon(AppIcons.go),
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'Chess to PGN',
            applicationVersion: page.appVersion,
          ),
        ),
      ],
    );
  }
}

/// "Buscar actualizaciones": asks GitHub for the newest release only when pressed, and says what it found.
class _UpdateCheck extends StatefulWidget {
  const _UpdateCheck({
    required this.appVersion,
    required this.fetch,
    this.openUri,
  });

  final String appVersion;
  final FetchReleaseFn fetch;
  final exporter.OpenUriFn? openUri;

  @override
  State<_UpdateCheck> createState() => _UpdateCheckState();
}

class _UpdateCheckState extends State<_UpdateCheck> {
  bool _busy = false;

  /// The release to download, when there is a newer one.
  Release? _newer;
  String _status = 'La app solo se conecta a internet al pulsar este botón.';

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _status = 'Buscando…';
    });
    Release? newer;
    String status;
    try {
      final latest = await widget.fetch();
      if (isNewerVersion(latest.version, widget.appVersion)) {
        newer = latest;
        status = 'Hay una versión nueva: ${latest.version}.';
      } else {
        status = 'Tienes la última versión.';
      }
    } catch (_) {
      status =
          'No se pudo comprobar. Revisa la conexión y vuelve a intentarlo.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _newer = newer;
      _status = status;
    });
  }

  Future<void> _download(Release release) async {
    final open = widget.openUri ?? exporter.launchExternally;
    var opened = false;
    try {
      opened = await open(release.page);
    } catch (_) {
      // told below
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: release.page.toString()));
    if (!mounted) return;
    setState(() => _status = 'No se pudo abrir el navegador. Enlace copiado.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final newer = _newer;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (newer != null)
            FilledButton.icon(
              onPressed: () => unawaited(_download(newer)),
              icon: const AppIcon(AppIcons.openExternal),
              label: Text('Descargar la versión ${newer.version}'),
            )
          else
            OutlinedButton.icon(
              onPressed: _busy ? null : () => unawaited(_check()),
              icon: const AppIcon(AppIcons.update),
              label: const Text('Buscar actualizaciones'),
            ),
          const SizedBox(height: Space.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              _status,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section heading: more space above than below.
class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: Space.xs),
            SizedBox(
              height: 2,
              width: double.infinity,
              child: ColoredBox(color: context.app.rule),
            ),
          ],
        ),
      ),
    );
  }
}

/// Name of a control, above it.
class _Label extends StatelessWidget {
  const _Label(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------------------------- inks

const Map<BoardStyle, String> _styleNames = {
  BoardStyle.flat: 'Liso',
  BoardStyle.hatched: 'Rayado',
  BoardStyle.printed: 'Impreso',
};

/// The five inks in one row.
class _InkPicker extends StatelessWidget {
  const _InkPicker({required this.selectedId, required this.onSelected});

  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final ink in boardInks)
        Expanded(
          child: _InkSwatch(
            ink: ink,
            selected: ink.id == selectedId,
            onTap: () => onSelected(ink.id),
          ),
        ),
    ],
  );
}

/// A piece of the board in an ink (2 x 2 squares) and its name. The chosen one has a ring, a check and a bold
/// name (never colour alone).
class _InkSwatch extends StatelessWidget {
  const _InkSwatch({
    required this.ink,
    required this.selected,
    required this.onTap,
  });

  final BoardInk ink;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const ring = 2.0, gap = 3.0, sample = 40.0;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: ink.name,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(Corner.control),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: Motion.of(context, Motion.fast),
                      padding: const EdgeInsets.all(gap),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Corner.control),
                        border: Border.all(
                          color: selected
                              ? scheme.onSurface
                              : Colors.transparent,
                          width: ring,
                        ),
                      ),
                      child: InkSample(ink: ink, size: sample),
                    ),
                    if (selected)
                      Positioned(
                        right: -5,
                        top: -5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(Corner.control),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(1),
                            child: AppIcon(
                              AppIcons.check,
                              size: 14,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  ink.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------- pieces

class _PieceGrid extends StatelessWidget {
  const _PieceGrid({
    required this.catalog,
    required this.selectedId,
    required this.boardStyle,
    required this.onSelected,
  });

  final PieceSetCatalog catalog;
  final String selectedId;
  final BoardStyle boardStyle;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = Space.sm;
        final columns = constraints.maxWidth >= 330 ? 3 : 2;
        final cell = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final set in catalog.sets)
              SizedBox(
                width: cell,
                child: _PieceSetTile(
                  set: set,
                  selected: set.id == selectedId,
                  boardStyle: boardStyle,
                  onTap: () => onSelected(set.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PieceSetTile extends StatelessWidget {
  const _PieceSetTile({
    required this.set,
    required this.selected,
    required this.boardStyle,
    required this.onTap,
  });

  final PieceSet set;
  final bool selected;
  final BoardStyle boardStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurface;
    final fgVariant = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${set.name}, de ${set.author}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected
            ? scheme.secondaryContainer
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.control),
          side: selected
              ? BorderSide(color: scheme.primary, width: 2)
              : BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SetPreview(setId: set.id, size: 72, style: boardStyle),
                    if (selected)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(Corner.control),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(1),
                            child: AppIcon(
                              AppIcons.check,
                              color: scheme.onPrimary,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.xs),
                Text(
                  set.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(color: fg),
                ),
                Text(
                  set.author,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: fgVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
