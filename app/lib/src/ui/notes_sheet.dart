// "Jugadas y texto" of one diagram: the chapter name, what the book says about the position and the solution
// moves, typed as printed. Everything is kept as it is typed (closing the sheet loses nothing), and the moves are
// checked against the diagram while typing.
import 'package:material_ui/material_ui.dart';

import '../diagram.dart';
import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

Future<void> showNotesSheet(
  BuildContext context, {
  required Diagram diagram,
  required int number,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => NotesSheet(diagram: diagram, number: number),
);

/// "1 jugada, legal." / "6 jugadas, todas legales."
String legalMovesText(int n) =>
    n == 1 ? '1 jugada, legal.' : '$n jugadas, todas legales.';

class NotesSheet extends StatefulWidget {
  const NotesSheet({super.key, required this.diagram, required this.number});

  final Diagram diagram;
  final int number;

  @override
  State<NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<NotesSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.diagram.title,
  );
  late final TextEditingController _text = TextEditingController(
    text: widget.diagram.text,
  );
  late final TextEditingController _moves = TextEditingController(
    text: widget.diagram.moves,
  );

  Diagram get _d => widget.diagram;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    _moves.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final gutter = Space.gutter(MediaQuery.sizeOf(context).width);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter, 0, gutter, Space.lg + keyboard),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Jugadas y texto del diagrama ${widget.number}',
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: Space.md),
            TextField(
              key: const ValueKey('notes-title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nombre del capítulo',
                hintText: 'Diagrama ${widget.number}',
              ),
              onChanged: (v) => _d.setNotes(title: v),
            ),
            const SizedBox(height: Space.md),
            TextField(
              key: const ValueKey('notes-text'),
              controller: _text,
              minLines: 2,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Texto del libro',
                hintText: 'Blancas juegan y ganan.',
                alignLabelWithHint: true,
              ),
              onChanged: (v) => _d.setNotes(text: v),
            ),
            const SizedBox(height: Space.md),
            TextField(
              key: const ValueKey('notes-moves'),
              controller: _moves,
              minLines: 3,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              style: context.app.mono,
              decoration: const InputDecoration(
                labelText: 'Jugadas',
                hintText: '1. Rd5 Re8 (1... Rf8 2. c5) 2. Rd6 {Ganan}',
                alignLabelWithHint: true,
              ),
              onChanged: (v) => setState(() => _d.setNotes(moves: v)),
            ),
            const SizedBox(height: Space.sm),
            _status(context),
            const SizedBox(height: Space.md),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                key: const ValueKey('notes-done'),
                onPressed: () => Navigator.pop(context),
                child: const Text('Listo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// How to type the moves; then how many are legal, or the first one that is not.
  Widget _status(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    if (_d.moves.isEmpty) {
      return Text(
        'Como en el libro (R D T A C) o en inglés (K Q R B N). Variantes entre ( ) y texto entre { }.',
        style: small?.copyWith(color: scheme.onSurfaceVariant),
      );
    }
    final error = _d.movesError;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            error == null ? AppIcons.check : AppIcons.error,
            size: 20,
            color: error == null ? scheme.primary : scheme.error,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              key: const ValueKey('notes-status'),
              error ?? legalMovesText(_d.parsedMoves.moveCount),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: error == null ? scheme.onSurfaceVariant : scheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
