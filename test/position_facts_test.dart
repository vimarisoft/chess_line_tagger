import 'dart:convert';
import 'dart:io';

import 'package:chess_line_tagger/src/core/pins.dart';
import 'package:chess_line_tagger/src/core/position_facts.dart';
import 'package:dartchess/dartchess.dart' hide File;
import 'package:test/test.dart';

Board board(String boardFen) => Board.parseFen(boardFen);

void main() {
  group('material', () {
    test('counts every piece but the king', () {
      expect(materialCount(Board.standard, Side.white), 39);
      expect(materialDiff(Board.standard, Side.white), 0);
    });

    test('materialDiff is signed', () {
      final b = board('4k3/8/8/8/8/8/PPP5/Q3K3');
      expect(materialDiff(b, Side.white), 12);
      expect(materialDiff(b, Side.black), -12);
    });
  });

  group('isDefended', () {
    test('a piece guarded by a pawn is defended', () {
      final b = board('4k3/8/8/8/4n3/3p4/8/4K3');
      expect(isDefended(b, Piece.blackPawn, Square.d3), isFalse);
      final c = board('4k3/8/8/3p4/4n3/8/8/4K3');
      expect(isDefended(c, Piece.blackKnight, Square.e4), isTrue);
    });

    test('a defender behind an attacking rook counts (x-ray)', () {
      // The black rook on e1 only defends e4 once the white rook on e2 is gone.
      final b = board('4k3/8/8/8/4n3/8/4R3/4r1K1');
      expect(b.attacksTo(Square.e4, Side.black).isEmpty, isTrue);
      expect(isDefended(b, Piece.blackKnight, Square.e4), isTrue);
      final withoutRook = board('4k3/8/8/8/4n3/8/4R3/6K1');
      expect(isDefended(withoutRook, Piece.blackKnight, Square.e4), isFalse);
    });
  });

  group('isInBadSpot', () {
    test('an attacked and undefended piece is in a bad spot', () {
      final b = board('4k3/8/8/8/4n3/8/8/4RK2');
      expect(isInBadSpot(b, Square.e4), isTrue);
    });

    test('a defended piece is safe unless a lower piece attacks it', () {
      final defended = board('4k3/8/8/3p4/4n3/8/8/4RK2');
      expect(isInBadSpot(defended, Square.e4), isFalse);
      final queen = board('4k3/8/3p4/8/4q3/5P2/8/4RK2');
      expect(
          canBeTakenByLowerPiece(queen, Piece.blackQueen, Square.e4), isTrue);
      expect(isInBadSpot(queen, Square.e4), isTrue);
    });

    test('an unattacked piece and an empty square are safe', () {
      final b = board('4k3/8/8/8/4n3/8/8/5K2');
      expect(isInBadSpot(b, Square.e4), isFalse);
      expect(isInBadSpot(b, Square.a1), isFalse);
    });
  });

  group('legalMoveCount', () {
    // Counts checked with python-chess.
    for (final (name, fen, expected) in [
      ('each promotion piece is a move', '8/P5k1/8/8/8/8/8/K7 w - - 0 1', 7),
      (
        'castling is one move per side',
        'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1',
        26
      ),
      (
        'a check leaves only the evasions',
        '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1',
        3
      ),
      ('en passant counts', '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1', 7),
    ]) {
      test(name, () {
        expect(legalMoveCount(Chess.fromSetup(Setup.parseFen(fen))), expected);
      });
    }
  });

  group('attackedOpponentSquares', () {
    test('lists the opponent pieces a knight attacks', () {
      final b = board('k7/r7/2N5/8/8/8/8/4K3');
      final attacked = attackedOpponentSquares(b, Square.c6, Side.white);
      expect(attacked, hasLength(1));
      expect(attacked.single.$1, Piece.blackRook);
      expect(attacked.single.$2, Square.a7);
    });

    test('skips own pieces and empty squares', () {
      final b = board('k7/8/2N5/8/3P4/8/8/4K3');
      expect(attackedOpponentSquares(b, Square.c6, Side.white), isEmpty);
    });

    test('a square without a piece attacks nothing', () {
      expect(
          attackedOpponentSquares(
              board('4k3/8/8/8/8/8/8/4K3'), Square.a1, Side.white),
          isEmpty);
    });
  });

  group('golden facts from util.py', () {
    final json = jsonDecode(File('test/fixtures/facts.json').readAsStringSync())
        as Map<String, Object?>;
    final positions =
        (json['positions']! as List<Object?>).cast<Map<String, Object?>>();

    test('the fixtures are loaded', () {
      expect(positions.length > 500, isTrue);
    });

    test('every piece of every position matches', () {
      for (final position in positions) {
        final fen = position['fen']! as String;
        final pos = Chess.fromSetup(Setup.parseFen(fen));
        final b = pos.board;
        expect(legalMoveCount(pos), position['legalMoves'],
            reason: 'legal $fen');
        final rows =
            (position['pieces']! as List<Object?>).cast<List<Object?>>();
        for (final row in rows) {
          final square = Square(row[0]! as int);
          final piece = b.pieceAt(square)!;
          final where = '$fen ${piece.role.name}@${square.name}';
          expect(isDefended(b, piece, square), row[1] == 1,
              reason: 'defended $where');
          if (piece.role != Role.king) {
            expect(canBeTakenByLowerPiece(b, piece, square), row[2] == 1,
                reason: 'lower $where');
            expect(isInBadSpot(b, square), row[3] == 1,
                reason: 'bad spot $where');
          }
          final attacked = [
            for (final (_, s)
                in attackedOpponentSquares(b, square, piece.color))
              s.value,
          ]..sort();
          expect(attacked, (row[4]! as List<Object?>).cast<int>(),
              reason: 'attacked $where');

          final pin = pinRay(b, piece.color, square);
          final expectedPin = row[5] == null
              ? SquareSet.full
              : SquareSet.fromSquares(
                  (row[5]! as List<Object?>).cast<int>().map(Square.new));
          expect(pin, expectedPin, reason: 'pin $where');

          if (row[6] != null) {
            final targets = pseudoLegalTargets(pos, square)
                .squares
                .map((s) => s.value)
                .toList()
              ..sort();
            expect(targets, (row[6]! as List<Object?>).cast<int>(),
                reason: 'pseudo-legal $where');
          }
          expect(isTrapped(pos, square), row[7] == 1, reason: 'trapped $where');
        }
      }
    });
  });
}
