// The small printed marks of the scoresheet: the number of a diagram, the name of a field ("CAPTURA 1") and the
// little square that says who moves, as books print it next to a diagram.
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Width of the number cell at the start of a diagram's header.
const double numberCellWidth = 52;

/// The number of a diagram: a big serif numeral in the ballpoint ink. Read "Diagrama 2". [muted] writes it in the
/// secondary ink (the example of the first screen, which is not the user's).
class DiagramNumber extends StatelessWidget {
  const DiagramNumber(this.number, {super.key, this.muted = false});

  final int number;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Diagrama $number',
      container: true,
      excludeSemantics: true,
      // capped like a printed number: it never outgrows its cell
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: numberCellWidth),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text(
                '$number',
                maxLines: 1,
                softWrap: false,
                style: context.app.numeral.copyWith(
                  color: muted ? scheme.onSurfaceVariant : scheme.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name of a field in small tracked capitals ("CAPTURA 1"). [spoken] is what a screen reader says instead of
/// the capitals.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.spoken, this.color});

  final String text;
  final String? spoken;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: spoken ?? text,
      excludeSemantics: true,
      child: Text(
        text.toUpperCase(),
        style: context.app.eyebrow.copyWith(
          color: color ?? scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Who moves, as a book prints it beside a diagram: a hollow square for White, a filled one for Black. The colours
/// are the sides' own (not the text's), so the marker means the same on any segment or chip, selected or not.
class SideMarker extends StatelessWidget {
  const SideMarker({super.key, required this.black, this.size = 12});

  final bool black;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: black ? BoardMarks.pieceBlack : BoardMarks.pieceWhite,
          border: Border.all(
            color: black ? BoardMarks.pieceWhite : BoardMarks.pieceBlack,
            width: black ? 1 : 1.5,
          ),
        ),
      ),
    ),
  );
}
