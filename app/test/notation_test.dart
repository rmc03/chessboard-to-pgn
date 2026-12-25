// Moves and text typed from a book: parsed against the diagram and written as PGN (lib/src/notation.dart).
import 'dart:typed_data';

import 'package:chessboard_pgn/src/diagram.dart';
import 'package:chessboard_pgn/src/imaging.dart';
import 'package:chessboard_pgn/src/locate.dart';
import 'package:chessboard_pgn/src/notation.dart';
import 'package:chessboard_pgn/src/pipeline.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

const pawnEnding = '8/2k5/p1P5/P1K5/8/8/8/8';
const white = '$pawnEnding w - - 0 1';

String moves(String text, {String fen = white}) {
  final parsed = parseMoves(text, fen: fen);
  expect(parsed.error, isNull, reason: text);
  return parsed.movetext(startsWithBlack: fen.split(' ')[1] == 'b');
}

/// Every move of the game, variations included, is legal for Lichess's own rules library.
int legalPlies(String pgn) {
  final game = PgnGame.parsePgn(pgn);
  var plies = 0;
  void walk(PgnNode<PgnNodeData> node, Position position) {
    for (final child in node.children) {
      final move = position.parseSan(child.data.san);
      expect(move, isNotNull, reason: child.data.san);
      plies++;
      walk(child, position.play(move!));
    }
  }

  walk(game.moves, PgnGame.startingPosition(game.headers));
  return plies;
}

void main() {
  group('accepted notation', () {
    test('Spanish, English and figurines give the same English moves', () {
      const expected = '1. Kd5 Kc8 2. Kd4';
      expect(moves('1. Rd5 Rc8 2. Rd4'), expected);
      expect(moves('1.Kd5 Kc8 2.Kd4'), expected);
      expect(moves('1. ♔d5 ♚c8 2. ♔d4'), expected);
      expect(moves('Rd5 Rc8 Rd4'), expected, reason: 'numbers are optional');
    });

    test('R is the Spanish king or the English rook, whichever makes the line legal', () {
      const fen = '4k3/8/8/8/8/8/8/R3K3 w - - 0 1';
      expect(moves('1. Ta7', fen: fen), '1. Ra7');
      expect(moves('1. Ra7', fen: fen), '1. Ra7');
      expect(moves('1. Rd2', fen: fen), '1. Kd2');
    });

    test('castling, promotion, captures and checks', () {
      expect(
        moves('1. 0-0 0-0-0', fen: 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1'),
        '1. O-O O-O-O',
      );
      const promotion = '8/4P2k/8/8/8/8/8/4K3 w - - 0 1';
      for (final typed in ['e8D', 'e8=D', 'e8(D)', 'e8=Q']) {
        expect(moves('1. $typed', fen: promotion), '1. e8=Q', reason: typed);
      }
    });

    test('annotations become NAGs', () {
      expect(moves('1. Rd5! +-'), r'1. Kd5 $1 $18');
    });

    test('the move numbers of the book and its result are kept', () {
      final parsed = parseMoves('34. Rd5 Rc8 1-0', fen: white);
      expect(parsed.firstNumber, 34);
      expect(parsed.result, '1-0');
      expect(parsed.movetext(startsWithBlack: false), '34. Kd5 Kc8');
    });

    test('Black to move', () {
      const fen = '$pawnEnding b - - 0 1';
      expect(moves('1... Rc8 2. Rd5', fen: fen), '1... Kc8 2. Kd5');
      expect(parseMoves('1... Rc8', fen: fen).declaredTurn, 'b');
    });
  });

  group('variations and comments', () {
    test('a comment is never written between a move and the parenthesis', () {
      expect(
        moves('1. Rd5 {buena} (1. Rb4 Rc8) 1... Rc8'),
        '1. Kd5 (1. Kb4 Kc8) { buena } 1... Kc8',
      );
    });

    test('a comment before the first move of a variation goes after it', () {
      expect(
        moves('1. Rd5 ({mejor es} 1. Rb4)'),
        '1. Kd5 (1. Kb4 { mejor es })',
      );
    });

    test('nested variations stay playable', () {
      final parsed = parseMoves(
        '1. Rd5 (1. Rb4 Rc8 (1... Rb8 2. c7+ Rxc7) 2. Rc4) 1... Rc8',
        fen: white,
      );
      expect(parsed.error, isNull);
      expect(parsed.moveCount, 8);
    });

    test('comments are one line with plain characters', () {
      expect(
        cleanComment('  “Blancas”\n ganan… {ya}  «así» ‘no’ '),
        '"Blancas" ganan... (ya) "así" \'no\'',
      );
    });
  });

  group('refused', () {
    test('an illegal move, keeping only what came before', () {
      final parsed = parseMoves('1. Rd5 Rc8 2. Rc8', fen: white);
      expect(parsed.error, 'No es una jugada legal: 2. Rc8');
      expect(parsed.movetext(startsWithBlack: false), '1. Kd5 Kc8');
    });

    test('loose text outside braces', () {
      expect(
        parseMoves('1. Rd5 gana', fen: white).error,
        'No entiendo "gana". El texto va entre llaves { }.',
      );
    });

    test('numbering that contradicts the side to move', () {
      expect(
        parseMoves('1... Rc8', fen: white).error,
        'Las jugadas empiezan con negras, pero en el diagrama mueven blancas.',
      );
    });

    test('unbalanced parentheses', () {
      expect(parseMoves('(1. Rd5)', fen: white).error, isNotNull);
      expect(parseMoves('1. Rd5 (1. Rb4', fen: white).error, 'Falta cerrar un paréntesis.');
      expect(parseMoves('1. Rd5)', fen: white).error, 'Sobra un paréntesis de cierre.');
    });
  });

  group('diagram', () {
    test('PGN with chapter name, text, moves and variations is legal from end to end', () {
      final d = Diagram.fromPlacement(pawnEnding)
        ..setNotes(
          title: 'Final de "peones"',
          text: 'Juegan las blancas…\ny ganan.',
          moves: '12. Rd5 (12. Rb4 Rc8) 12... Rc8 13. Rd4',
        );
      final pgn = d.pgn(1);
      expect(pgn, contains('[Event "Final de \'peones\'"]'));
      expect(pgn, contains('[ChapterName "Final de \'peones\'"]'));
      expect(pgn, contains('[FEN "$pawnEnding w - - 0 12"]'));
      expect(pgn, contains('[SetUp "1"]'));
      expect(
        pgn.trimRight().split('\n').last,
        '{ Juegan las blancas... y ganan. } 12. Kd5 (12. Kb4 Kc8) 12... Kc8 13. Kd4 *',
      );
      expect(legalPlies(pgn), 5);
    });

    test('"1..." sets the side to move', () {
      final d = Diagram.fromPlacement(pawnEnding)..setNotes(moves: '1... Rc8');
      expect(d.turn, 'b');
      expect(d.movesError, isNull);
      d.setNotes(moves: '1. Rd5');
      expect(d.turn, 'w');
    });

    test('a later correction of the board rechecks the moves and flags them', () {
      final d = Diagram.fromPlacement(pawnEnding)..setNotes(moves: '1. Rd5');
      expect(d.hasWarnings, isFalse);
      d.setSquare(3 * 8 + 3, 4); // a white rook lands on d5
      expect(d.movesError, 'No es una jugada legal: 1. Rd5');
      expect(d.hasWarnings, isTrue);
      expect(d.pgn(1).trimRight().split('\n').last, '*');
    });

    test('without notes the PGN is the position only, as before', () {
      final pgn = Diagram.fromPlacement(pawnEnding).pgn(3);
      expect(pgn, contains('[Event "Diagrama 3"]'));
      expect(pgn, isNot(contains('ChapterName')));
      expect(pgn.trimRight().split('\n').last, '*');
    });
  });

  group('covered squares', () {
    // a board of 80x80 pixels with light and dark grey squares
    Rgb greyBoard() {
      final data = Uint8List(80 * 80 * 3);
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 80; x++) {
          final v = ((x ~/ 10) + (y ~/ 10)).isEven ? 230 : 150;
          data.fillRange((y * 80 + x) * 3, (y * 80 + x) * 3 + 3, v);
        }
      }
      return Rgb(80, 80, data);
    }

    void paint(Rgb rgb, int x0, int y0, int x1, int y1, List<int> colour) {
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          rgb.data.setRange((y * 80 + x) * 3, (y * 80 + x) * 3 + 3, colour);
        }
      }
    }

    test('a coloured button over a printed board is found', () {
      final rgb = greyBoard();
      paint(rgb, 50, 70, 80, 80, [220, 30, 30]); // over f1, g1, h1
      expect(coveredSquares(rgb, const Box(0, 0, 80, 80)), [61, 62, 63]);
    });

    test('a coloured board is not "covered"', () {
      final rgb = greyBoard();
      paint(rgb, 0, 0, 80, 80, [80, 160, 70]);
      paint(rgb, 50, 70, 80, 80, [220, 30, 30]);
      expect(coveredSquares(rgb, const Box(0, 0, 80, 80)), isEmpty);
    });

    test('a clean printed board has none', () {
      expect(coveredSquares(greyBoard(), const Box(0, 0, 80, 80)), isEmpty);
    });
  });
}
