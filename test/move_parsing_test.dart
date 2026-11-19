import 'dart:math';

import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:chess_line_tagger/src/core/move_parsing.dart';
import 'package:dartchess/dartchess.dart';
import 'package:test/test.dart';

Position fen(String fen) => Chess.fromSetup(Setup.parseFen(fen));

LineErrorKind? failure(MoveResolution r) => r is FailedMove ? r.kind : null;

LineMove play(Position pos, String text, MoveNotation notation) {
  final r = resolveMove(pos, text, notation);
  expect(r is ResolvedMove, isTrue, reason: '$text: $r');
  return buildLineMove(0, pos, (r as ResolvedMove).move);
}

void main() {
  const initial = Chess.initial;
  final castlingFen = fen('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');

  group('UCI', () {
    test('accepts a legal move', () {
      final r = resolveMove(initial, 'e2e4', MoveNotation.uci);
      expect(r is ResolvedMove, isTrue);
      expect((r as ResolvedMove).move, NormalMove.fromUci('e2e4'));
    });

    test('rejects malformed strings without throwing', () {
      for (final text in [
        '',
        'e',
        'e2',
        'e2e',
        'e2e4x',
        'E2E4',
        'e2e9',
        'Q@e4',
        '0000',
        'e2e4 ',
        ' e2e4',
        'e2e4qq',
        'e7e8k',
      ]) {
        expect(failure(resolveMove(initial, text, MoveNotation.uci)),
            LineErrorKind.invalidNotation,
            reason: text);
      }
    });

    test('rejects illegal moves', () {
      for (final text in ['e2e5', 'e7e5', 'e1g1', 'a1a2', 'e2e2']) {
        expect(failure(resolveMove(initial, text, MoveNotation.uci)),
            LineErrorKind.illegalMove,
            reason: text);
      }
    });

    test('rejects a pawn reaching the last rank without promotion', () {
      final pos = fen('8/P6k/8/8/8/8/8/K7 w - - 0 1');
      expect(failure(resolveMove(pos, 'a7a8', MoveNotation.uci)),
          LineErrorKind.illegalMove);
      expect(
          resolveMove(pos, 'a7a8q', MoveNotation.uci) is ResolvedMove, isTrue);
    });
  });

  group('SAN', () {
    test('accepts legal moves, annotations and surrounding spaces', () {
      for (final text in ['e4', 'Nf3', 'Nf3+', ' Nf3 ', 'Nf3!?']) {
        expect(resolveMove(initial, text, MoveNotation.san) is ResolvedMove,
            isTrue,
            reason: text);
      }
    });

    test('fails on garbage, illegal and ambiguous moves without throwing', () {
      for (final text in ['', 'x', 'N', 'Nf6', 'Zz9', 'e5', 'exd5', '+', '#']) {
        expect(failure(resolveMove(initial, text, MoveNotation.san)),
            LineErrorKind.unresolvedSan,
            reason: text);
      }
      final rooks = fen('4k3/8/8/8/8/8/4K3/R6R w - - 0 1');
      expect(failure(resolveMove(rooks, 'Rd1', MoveNotation.san)),
          LineErrorKind.unresolvedSan);
      expect(
          resolveMove(rooks, 'Rad1', MoveNotation.san) is ResolvedMove, isTrue);
    });

    test('fails on a missing promotion piece', () {
      final pos = fen('8/P6k/8/8/8/8/8/K7 w - - 0 1');
      expect(failure(resolveMove(pos, 'a8', MoveNotation.san)),
          LineErrorKind.unresolvedSan);
      expect(
          resolveMove(pos, 'a8=Q', MoveNotation.san) is ResolvedMove, isTrue);
    });

    test('never throws on random strings', () {
      final random = Random(42);
      const alphabet = 'abcdefgh12345678NBRQKxO-=+#@! ';
      for (var i = 0; i < 20000; i++) {
        final text = String.fromCharCodes([
          for (var j = random.nextInt(8); j > 0; j--)
            alphabet.codeUnitAt(random.nextInt(alphabet.length)),
        ]);
        resolveMove(castlingFen, text, MoveNotation.san);
        resolveMove(castlingFen, text, MoveNotation.uci);
      }
    });
  });

  group('buildLineMove', () {
    test('describes a normal move', () {
      final m = play(initial, 'g1f3', MoveNotation.uci);
      expect(m.from, Square.g1);
      expect(m.to, Square.f3);
      expect(m.role, Role.knight);
      expect(m.isCapture, isFalse);
      expect(m.isCastling, isFalse);
      expect(m.side, Side.white);
      expect(m.uci, 'g1f3');
      expect(m.after.turn, Side.black);
    });

    test('castling reports the king destination in every notation', () {
      for (final (text, notation, to) in [
        ('e1g1', MoveNotation.uci, Square.g1),
        ('e1h1', MoveNotation.uci, Square.g1),
        ('O-O', MoveNotation.san, Square.g1),
        ('e1c1', MoveNotation.uci, Square.c1),
        ('e1a1', MoveNotation.uci, Square.c1),
        ('O-O-O', MoveNotation.san, Square.c1),
      ]) {
        final m = play(castlingFen, text, notation);
        expect(m.isCastling, isTrue, reason: text);
        expect(m.from, Square.e1, reason: text);
        expect(m.to, to, reason: text);
        expect(m.role, Role.king, reason: text);
        expect(m.captured, isNull, reason: text);
        expect(m.uci, 'e1${to.name}', reason: text);
        expect(m.after.board.pieceAt(to), Piece.whiteKing, reason: text);
      }
    });

    test('black castling', () {
      final pos = fen('r3k2r/8/8/8/8/8/8/R3K2R b KQkq - 0 1');
      final m = play(pos, 'O-O', MoveNotation.san);
      expect(m.to, Square.g8);
      expect(m.after.board.pieceAt(Square.f8), Piece.blackRook);
    });

    test('a king step is not castling', () {
      final m = play(castlingFen, 'e1e2', MoveNotation.uci);
      expect(m.isCastling, isFalse);
      expect(m.to, Square.e2);
    });

    test('captures', () {
      final pos = fen('4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1');
      final m = play(pos, 'e4d5', MoveNotation.uci);
      expect(m.captured, Piece.blackPawn);
      expect(m.isCapture, isTrue);
      expect(m.isEnPassant, isFalse);
    });

    test('en passant captures the pawn beside the destination', () {
      final pos = fen('4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1');
      for (final (text, notation) in [
        ('e5d6', MoveNotation.uci),
        ('exd6', MoveNotation.san),
      ]) {
        final m = play(pos, text, notation);
        expect(m.isEnPassant, isTrue, reason: text);
        expect(m.captured, Piece.blackPawn, reason: text);
        expect(m.after.board.pieceAt(Square.d5), isNull, reason: text);
        expect(m.after.board.pieceAt(Square.d6), Piece.whitePawn, reason: text);
      }
    });

    test('promotion', () {
      final pos = fen('3r3k/P7/8/8/8/8/8/K7 w - - 0 1');
      final m = play(pos, 'a7a8n', MoveNotation.uci);
      expect(m.role, Role.pawn);
      expect(m.promotion, Role.knight);
      expect(m.roleAfterMove, Role.knight);
      expect(m.uci, 'a7a8n');
      expect(m.after.board.pieceAt(Square.a8), Piece.whiteKnight);
      final san = play(pos, 'a8=Q', MoveNotation.san);
      expect(san.promotion, Role.queen);
    });

    test('promotion with capture', () {
      final pos = fen('1r5k/P7/8/8/8/8/8/K7 w - - 0 1');
      final m = play(pos, 'a7b8q', MoveNotation.uci);
      expect(m.captured, Piece.blackRook);
      expect(m.isEnPassant, isFalse);
    });
  });
}
