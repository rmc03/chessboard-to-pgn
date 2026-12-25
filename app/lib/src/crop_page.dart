// Full-screen manual crop ("Recortar a mano"): the user frames one board on the screenshot and gets its
// rectangle back in IMAGE PIXELS. A rough frame is enough: the pipeline snaps to the 8x8 grid inside it.
//
// Pieces: ui/crop_geometry.dart (pure maths), ui/crop_controller.dart (state), ui/crop_canvas.dart (the single
// gesture layer, painter and loupe). This file is the page around them: app bar, bottom bar, zoom buttons,
// keyboard focus, semantics.
//
// The picture lies on a navy desk (the same dark stage in both themes, like a page on a table), the frame and its
// handles are ballpoint blue with a white casing (visible on white paper and on dark print), and "Leer este
// tablero" is the one filled button of the screen.
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'locate.dart';
import 'ui/crop_canvas.dart';
import 'ui/crop_controller.dart';
import 'ui/icons.dart';
import 'ui/theme.dart';
import 'ui/tokens.dart';

/// Opens the crop page; the chosen rectangle in image pixels, or null when the user cancels.
Future<Box?> showCropPage(
  BuildContext context,
  Uint8List imageBytes, {
  Box? initial,
}) => Navigator.of(context).push<Box>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => CropPage(imageBytes: imageBytes, initial: initial),
  ),
);

class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.imageBytes, this.initial});

  final Uint8List imageBytes;

  /// Starting rectangle in image pixels (the view starts zoomed on it); default = a centred square of 70 % of
  /// the shorter side (40 % of the width on a tall screenshot) with the whole image visible.
  final Box? initial;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage>
    with SingleTickerProviderStateMixin {
  CropController? _c;
  Object? _error;
  final FocusNode _focus = FocusNode(debugLabel: 'crop canvas');

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refocus);
    FocusManager.instance.addHighlightModeListener(_highlight);
    _load();
  }

  void _refocus() => setState(() {});
  void _highlight(FocusHighlightMode _) {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      // Decoded once. Screenshots carry no EXIF rotation, so the decoded size is the displayed size.
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      final i = widget.initial;
      setState(() {
        _c = CropController(
          image: frame.image,
          vsync: this,
          initial: i == null ? null : Rect.fromLTRB(i.x0, i.y0, i.x1, i.y1),
        );
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlight);
    _focus
      ..removeListener(_refocus)
      ..dispose();
    final c = _c;
    c?.dispose();
    c?.image.dispose();
    super.dispose();
  }

  void _accept() {
    final c = _c;
    if (c == null) return;
    final r = c.rect;
    Navigator.of(context).pop(Box(r.left, r.top, r.right, r.bottom));
  }

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final app = AppTheme.of(context);
    final c = _c;
    c?.animationDuration = Motion.of(context, Motion.medium);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const AppIcon(AppIcons.close),
            tooltip: 'Cerrar',
            onPressed: _close,
          ),
          title: const Text('Recortar tablero'),
        ),
        body: Column(
          children: [
            Expanded(
              child: ColoredBox(
                color: app.stage,
                child: _error != null
                    ? const _Message(
                        'No se pudo leer la imagen. Elige otra captura.',
                      )
                    : c == null
                    ? Center(
                        child: CircularProgressIndicator(
                          color: BoardMarks.paper,
                        ),
                      )
                    : _Stage(
                        controller: c,
                        focusNode: _focus,
                        onAccept: _accept,
                        palette: CropPalette(
                          canvas: app.stage,
                          scrim: Theme.of(context).colorScheme.scrim
                              .withValues(alpha: 0.5),
                          accent: BoardMarks.doubtLamp,
                          light: BoardMarks.paper,
                          dark: BoardMarks.selection,
                        ),
                        showFocusRing:
                            _focus.hasFocus &&
                            FocusManager.instance.highlightMode ==
                                FocusHighlightMode.traditional,
                      ),
              ),
            ),
            _BottomBar(onReset: c?.reset, onAccept: c == null ? null : _accept),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.xl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: BoardMarks.paper),
      ),
    ),
  );
}

/// The canvas with its semantics and the zoom buttons.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.controller,
    required this.focusNode,
    required this.onAccept,
    required this.palette,
    required this.showFocusRing,
  });

  final CropController controller;
  final FocusNode focusNode;
  final VoidCallback onAccept;
  final CropPalette palette;
  final bool showFocusRing;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ListenableBuilder(
            listenable: controller,
            // The canvas repaints itself from the controller; only the semantics value is rebuilt per change.
            child: CropCanvas(
              key: const ValueKey('crop-canvas'),
              controller: controller,
              palette: palette,
              focusNode: focusNode,
              onAccept: onAccept,
              showFocusRing: showFocusRing,
            ),
            builder: (context, canvas) {
              final (w, h) = controller.percent;
              return Semantics(
                container: true,
                label:
                    'Recortar tablero. Arrastra las esquinas o los bordes para encerrar el tablero; '
                    'pellizca para ampliar.',
                value: 'Recorte: $w % del ancho, $h % del alto',
                customSemanticsActions: {
                  const CustomSemanticsAction(label: 'Acercar'):
                      controller.zoomIn,
                  const CustomSemanticsAction(label: 'Alejar'):
                      controller.zoomOut,
                },
                child: canvas,
              );
            },
          ),
        ),
        _ZoomButtons(controller: controller),
      ],
    );
  }
}

/// Acercar, alejar and "ver toda la imagen", stacked at the bottom right (phones included). When the
/// rectangle comes near that corner they move to the bottom left so they never sit on its handles; the side
/// only changes when the current one collides and the other is free (no flicker). If the rectangle is so large
/// that both sides collide (zoomed in), the buttons stay where they are: the view can be panned or zoomed out
/// to reach the handle.
class _ZoomButtons extends StatefulWidget {
  const _ZoomButtons({required this.controller});

  final CropController controller;

  @override
  State<_ZoomButtons> createState() => _ZoomButtonsState();
}

class _ZoomButtonsState extends State<_ZoomButtons> {
  static const double _width = 48;
  static const double _height = 3 * 48 + 2 * Space.sm;
  static const double _margin = Space.lg;
  bool _left = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final size = box.biggest;
          Rect column(bool left) => Rect.fromLTWH(
            left ? _margin : size.width - _margin - _width,
            size.height - _margin - _height,
            _width,
            _height,
          );
          // 24 dp: the reach of a handle around the rectangle's edge
          final sel = controller.frame == null
              ? Rect.zero
              : controller.screenRect.inflate(24);
          bool hits(bool left) => sel.overlaps(column(left));
          if (hits(_left) && !hits(!_left)) _left = !_left;
          // A disabled button keeps the surface fill and only dims its icon, so the three always read as a group
          // on the dark stage (the default disabled fill is nearly transparent).
          final scheme = Theme.of(context).colorScheme;
          final style = IconButton.styleFrom(
            backgroundColor: scheme.surfaceContainer,
            foregroundColor: scheme.onSurface,
            disabledBackgroundColor: scheme.surfaceContainer,
            disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.4),
          );
          return Align(
            alignment: _left ? Alignment.bottomLeft : Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.all(_margin),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton.filledTonal(
                    style: style,
                    key: const ValueKey('zoom-in'),
                    icon: const AppIcon(AppIcons.zoomIn),
                    tooltip: 'Acercar',
                    onPressed: controller.canZoomIn ? controller.zoomIn : null,
                  ),
                  const SizedBox(height: Space.sm),
                  IconButton.filledTonal(
                    style: style,
                    key: const ValueKey('zoom-out'),
                    icon: const AppIcon(AppIcons.zoomOut),
                    tooltip: 'Alejar',
                    onPressed: controller.canZoomOut
                        ? controller.zoomOut
                        : null,
                  ),
                  const SizedBox(height: Space.sm),
                  IconButton.filledTonal(
                    style: style,
                    key: const ValueKey('zoom-fit'),
                    icon: const AppIcon(AppIcons.fitAll),
                    tooltip: 'Ver toda la imagen',
                    onPressed: controller.canZoomOut
                        ? controller.fitView
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onReset, required this.onAccept});

  final VoidCallback? onReset, onAccept;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoint.medium;
    // Mouse (or a wide window): wheel and buttons; touch: pinch and double tap.
    final mouse =
        wide || RendererBinding.instance.mouseTracker.mouseIsConnected;
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final hint = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          mouse
              ? 'Usa la rueda o los botones para ampliar.'
              : 'Pellizca o toca dos veces para ampliar.',
          style: hintStyle,
        ),
        Text(
          'Arrastra las esquinas para encerrar el tablero.',
          style: hintStyle,
        ),
      ],
    );
    final reset = TextButton(
      key: const ValueKey('crop-reset'),
      onPressed: onReset,
      child: const Text('Restablecer'),
    );
    final accept = FilledButton(
      key: const ValueKey('crop-accept'),
      onPressed: onAccept,
      child: const Text('Leer este tablero'),
    );
    final gutter = Space.gutter(MediaQuery.sizeOf(context).width);

    return Material(
      color: scheme.surfaceContainerLow,
      shape: Border(top: BorderSide(color: context.app.rule, width: 2)),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Space.sm),
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, Space.sm, gutter, 0),
          child: wide
              ? Row(
                  children: [
                    Expanded(child: hint),
                    const SizedBox(width: Space.lg),
                    reset,
                    const SizedBox(width: Space.sm),
                    accept,
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hint,
                    const SizedBox(height: Space.sm),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Space.sm,
                      runSpacing: Space.sm,
                      children: [reset, accept],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
