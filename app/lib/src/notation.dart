// Moves and notes the user copies from the book: checked move by move against the diagram (with dartchess, the
// rules library of Lichess) and written as PGN that a Lichess study imports cleanly.
//
// Accepted input: Spanish (R D T A C), English (K Q R B N) or figurine notation; move numbers ("3." / "3...");
// "0-0" or "O-O"; annotations (! ? +- -+ = ...); variations in ( ); comments in { }.
//
// PGN written: moves in English SAN; comments on one line with plain quotes and "...", never between a move and
// the "(" of its variation.
import 'package:dartchess/dartchess.dart';

/// What the parser made of the typed moves.
class ParsedMoves {
  ParsedMoves._(this._root, this.moveCount, this.error, this.declaredTurn, this.firstNumber, this.result);

  final _Node _root;

  /// Moves accepted, variations included.
  final int moveCount;

  /// Why parsing stopped, as a Spanish sentence; null when every move is legal.
  final String? error;

  /// 'w' or 'b' when the numbering says who moves first ("1." / "1..."), else null.
  final String? declaredTurn;

  /// Move number the book gives the first move (1 when it gives none).
  final int firstNumber;

  /// "1-0", "0-1", "1/2-1/2" or "*".
  final String result;

  bool get isValid => error == null;

  /// The movetext, without the result. Holds only legal moves: after an [error] it ends where parsing stopped.
  /// [startsWithBlack] is the side to move of the diagram's FEN.
  String movetext({required bool startsWithBlack}) {
    final out = <String>[];
    _writeLine(out, _root, (firstNumber - 1) * 2 + (startsWithBlack ? 1 : 0), true);
    return out.join(' ').replaceAll('( ', '(').replaceAll(' )', ')');
  }
}

/// [text] made safe for a PGN comment: one line, straight quotes, "..." and no braces inside.
String cleanComment(String text) => text
    .replaceAll(RegExp('[“”„«»]'), '"')
    .replaceAll(RegExp('[‘’‚]'), "'")
    .replaceAll('…', '...')
    .replaceAll('{', '(')
    .replaceAll('}', ')')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// 'w' or 'b' when the numbering of [text] says who moves first ("1." / "1..."), else null.
String? declaredTurn(String text) => _declaredTurn(_tokenize(text));

/// Parses [text] from the position [fen]. When the numbering says the other side starts, that is an error.
ParsedMoves parseMoves(String text, {required String fen}) {
  final tokens = _tokenize(text);
  final declared = _declaredTurn(tokens);
  final side = fen.split(' ')[1];
  final number = tokens.where((t) => t.kind == _Kind.number).firstOrNull?.number ?? 1;
  ParsedMoves refuse(String? error) => ParsedMoves._(_Node.root(null), 0, error, declared, number, '*');
  String colour(String s) => s == 'w' ? 'blancas' : 'negras';

  if (declared != null && declared != side) {
    return refuse('Las jugadas empiezan con ${colour(declared)}, pero en el diagrama mueven ${colour(side)}.');
  }
  Position start;
  try {
    start = Chess.fromSetup(Setup.parseFen(fen));
  } catch (_) {
    return refuse(tokens.isEmpty ? null : 'La posición del diagrama no es legal: corrígela antes.');
  }

  // The same letters mean different pieces ("R" is the Spanish king and the English rook): the language in which
  // every move is legal wins; Spanish first unless a letter only English has appears.
  final english = tokens.any((t) => t.kind == _Kind.move && RegExp('^[KQN]|=[KQN]').hasMatch(t.text));
  final order = english ? const [false, true] : const [true, false];
  final first = _build(tokens, start, spanish: order.first);
  if (first.error == null) return first.result(declared, number);
  final second = _build(tokens, start, spanish: order.last);
  final best = second.error == null || second.count > first.count ? second : first;
  return best.result(declared, number);
}

// ------------------------------------------------------------------------------------------------- tokens

enum _Kind { comment, open, close, number, dots, move, nag, result, unknown }

class _Token {
  _Token(this.kind, this.text, {this.number = 0, this.black = false});
  final _Kind kind;
  final String text;
  final int number;
  final bool black;
}

const _figurines = {
  '♔': 'K', '♕': 'Q', '♖': 'R', '♗': 'B', '♘': 'N', '♙': '', //
  '♚': 'K', '♛': 'Q', '♜': 'R', '♝': 'B', '♞': 'N', '♟': '',
};

const _evaluations = {
  '!': r'$1',
  '?': r'$2',
  '!!': r'$3',
  '??': r'$4',
  '!?': r'$5',
  '?!': r'$6',
  '=': r'$10',
  '∞': r'$13',
  '⩲': r'$14',
  '+=': r'$14',
  '⩱': r'$15',
  '=+': r'$15',
  '±': r'$16',
  '∓': r'$17',
  '+-': r'$18',
  '-+': r'$19',
};

final _patterns = <(_Kind, RegExp)>[
  (_Kind.result, RegExp(r'(1-0|0-1|1/2-1/2|½-½|\*)')),
  // castling, then check marks
  (_Kind.move, RegExp(r'[0O]-[0O](-[0O])?(\+(?![-=])|#|†|‡)*')),
  (_Kind.number, RegExp(r'(\d+)\s*(\.{3}|\.)')),
  (
    _Kind.move,
    RegExp(
      r'[KQRBNDTAC♔♕♖♗♘♙♚♛♜♝♞♟]?[a-h]?[1-8]?[x:×]?[a-h][1-8]'
      r'(=[QRBNDTAC♕♖♗♘]|\([QRBNDTAC♕♖♗♘]\)|[QRBNDTAC♕♖♗♘](?![a-h1-8]))?'
      r'(\+(?![-=/])|#|†|‡)*',
    ),
  ),
  (_Kind.dots, RegExp(r'\.{3}')),
  (_Kind.nag, RegExp(r'!!|\?\?|!\?|\?!|!|\?|\+\s?-|-\s?\+|\+=|=\+|=|±|∓|⩲|⩱|∞|\$\d+')),
];

final _skip = RegExp(r'[\s,;.:]+|etc\b|etcétera|e\.\s?p\.', caseSensitive: false);

List<_Token> _tokenize(String source) {
  final text = source.replaceAll('…', '...').replaceAll(RegExp('[–—−‑]'), '-');
  final out = <_Token>[];
  var at = 0;
  while (at < text.length) {
    final ch = text[at];
    if (ch == '{') {
      var depth = 1, end = at + 1;
      while (end < text.length && depth > 0) {
        if (text[end] == '{') depth++;
        if (text[end] == '}') depth--;
        end++;
      }
      final inner = text.substring(at + 1, depth == 0 ? end - 1 : end);
      out.add(_Token(_Kind.comment, cleanComment(inner)));
      at = end;
      continue;
    }
    if (ch == '(' || ch == '[') {
      out.add(_Token(_Kind.open, ch));
      at++;
      continue;
    }
    if (ch == ')' || ch == ']') {
      out.add(_Token(_Kind.close, ch));
      at++;
      continue;
    }
    _Token? token;
    var length = 0;
    for (final (kind, pattern) in _patterns) {
      final m = pattern.matchAsPrefix(text, at);
      if (m == null) continue;
      token = kind == _Kind.number
          ? _Token(kind, m[0]!, number: int.parse(m[1]!), black: m[2] == '...')
          : _Token(kind, m[0]!);
      length = m[0]!.length;
      break;
    }
    if (token == null) {
      final skipped = _skip.matchAsPrefix(text, at);
      if (skipped != null) {
        at = skipped.end;
        continue;
      }
      final word = RegExp(r'[^\s(){}]+').matchAsPrefix(text, at)!;
      token = _Token(_Kind.unknown, word[0]!);
      length = word[0]!.length;
    }
    out.add(token);
    at += length;
  }
  return out;
}

String? _declaredTurn(List<_Token> tokens) {
  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    if (t.kind == _Kind.move) return null;
    if (t.kind == _Kind.dots) return 'b';
    if (t.kind == _Kind.number) {
      final dotsFollow = i + 1 < tokens.length && tokens[i + 1].kind == _Kind.dots;
      return t.black || dotsFollow ? 'b' : 'w';
    }
  }
  return null;
}

// --------------------------------------------------------------------------------------------------- tree

class _Node {
  _Node(this.parent, this.san, this.position);
  _Node.root(this.position) : parent = null, san = '';

  final _Node? parent;
  final String san;
  final Position? position;
  final List<String> nags = [];
  final List<String> comments = [];
  final List<_Node> children = [];
}

class _Build {
  _Build(this.root, this.count, this.error, this.gameResult);
  final _Node root;
  final int count;
  final String? error;
  final String gameResult;

  ParsedMoves result(String? declared, int number) =>
      ParsedMoves._(root, count, error, declared, number, gameResult);
}

/// The move token as English SAN.
String _toSan(String token, {required bool spanish}) {
  var s = token.replaceAll(RegExp('[:×]'), 'x').replaceAll(RegExp('[†‡]'), '+');
  if (RegExp('^[0O]-').hasMatch(s)) return s.replaceAll('0', 'O');
  const fromSpanish = {'R': 'K', 'D': 'Q', 'T': 'R', 'A': 'B', 'C': 'N'};
  String letter(String c) => _figurines[c] ?? (spanish ? fromSpanish[c] ?? c : c);
  // promotion written "e8D", "e8(D)" or "e8=D"
  s = s.replaceFirstMapped(
    RegExp(r'([18])[=(]?([QRBNDTAC♕♖♗♘])\)?'),
    (m) => '${m[1]}=${letter(m[2]!)}',
  );
  if (!RegExp('^[a-h]').hasMatch(s)) s = letter(s[0]) + s.substring(1);
  return s;
}

_Build _build(List<_Token> tokens, Position start, {required bool spanish}) {
  final root = _Node.root(start);
  var cur = root;
  final stack = <_Node>[];
  final pending = <String>[]; // comments typed before the first move of a variation
  var count = 0;
  var gameResult = '*';
  var freshLine = false;

  _Build stop(String error) => _Build(root, count, error, gameResult);

  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    switch (t.kind) {
      case _Kind.number || _Kind.dots:
        break;
      case _Kind.result:
        if (stack.isEmpty) gameResult = t.text == '½-½' ? '1/2-1/2' : t.text;
      case _Kind.comment:
        if (t.text.isEmpty) break;
        freshLine ? pending.add(t.text) : cur.comments.add(t.text);
      case _Kind.open:
        if (cur == root || freshLine) return stop('Un paréntesis va después de la jugada de la que es alternativa.');
        stack.add(cur);
        cur = cur.parent!;
        freshLine = true;
      case _Kind.close:
        if (stack.isEmpty) return stop('Sobra un paréntesis de cierre.');
        if (freshLine) return stop('Hay una variante sin jugadas: el texto va entre llaves { }.');
        cur = stack.removeLast();
      case _Kind.nag:
        final nag = t.text.startsWith(r'$') ? t.text : _evaluations[t.text.replaceAll(' ', '')];
        if (nag != null && cur != root && !freshLine) cur.nags.add(nag);
      case _Kind.unknown:
        return stop('No entiendo "${t.text}". El texto va entre llaves { }.');
      case _Kind.move:
        final position = cur.position!;
        final move = position.parseSan(_toSan(t.text, spanish: spanish));
        if (move == null) {
          final n = position.fullmoves;
          final dots = position.turn == Side.white ? '.' : '...';
          return stop('No es una jugada legal: $n$dots ${t.text}');
        }
        final (next, san) = position.makeSan(move);
        final node = _Node(cur, san, next);
        if (freshLine) {
          node.comments.addAll(pending);
          pending.clear();
          freshLine = false;
        }
        cur.children.add(node);
        cur = node;
        count++;
    }
  }
  if (stack.isNotEmpty) return stop('Falta cerrar un paréntesis.');
  return _Build(root, count, null, gameResult);
}

// ------------------------------------------------------------------------------------------------- writer

/// Writes the moves after [parent]. [ply] counts half moves from move 1 (even = White). [needNumber]: a black
/// move needs "n..." after a comment or a variation, and at the start.
void _writeLine(List<String> out, _Node parent, int ply, bool needNumber) {
  if (parent.children.isEmpty) return;
  final main = parent.children.first;
  final alternatives = parent.children.skip(1).toList();
  void move(_Node node, bool number) {
    final n = ply ~/ 2 + 1;
    if (ply.isEven) {
      out.add('$n. ${node.san}');
    } else {
      out.add(number ? '$n... ${node.san}' : node.san);
    }
    out.addAll(node.nags);
  }

  void comment(_Node node) {
    if (node.comments.isNotEmpty) out.add('{ ${node.comments.join(' ')} }');
  }

  move(main, needNumber);
  for (final alt in alternatives) {
    out.add('(');
    move(alt, true);
    comment(alt);
    _writeLine(out, alt, ply + 1, alt.comments.isNotEmpty);
    out.add(')');
  }
  comment(main); // after the variations: never between a move and "("
  _writeLine(out, main, ply + 1, alternatives.isNotEmpty || main.comments.isNotEmpty);
}
