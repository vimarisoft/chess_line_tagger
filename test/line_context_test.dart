import 'dart:math';

import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:chess_line_tagger/src/core/line_context.dart';
import 'package:dartchess/dartchess.dart';
import 'package:test/test.dart';

const initialFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

void main() {
  group('LineContext.parse', () {
    test('pov is the side that does not move in the FEN', () {
      expect(
          LineContext.parse(TacticalLine.uci(initialFen, [])).pov, Side.black);
      const blackToMove =
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
      expect(
          LineContext.parse(TacticalLine.uci(blackToMove, [])).pov, Side.white);
    });

    test('chains the positions of the line', () {
      final ctx = LineContext.parse(
          TacticalLine.uci(initialFen, ['e2e4', 'e7e5', 'g1f3']));
      expect(ctx.error, isNull);
      expect(ctx.moves, hasLength(3));
      expect(ctx.moves[0].before.fen, ctx.start.fen);
      for (var i = 1; i < 3; i++) {
        expect(ctx.moves[i].before.fen, ctx.moves[i - 1].after.fen);
        expect(ctx.moves[i].index, i);
      }
      expect(ctx.finalPosition.fen, ctx.moves.last.after.fen);
      expect(ctx.povMoves.map((m) => m.index), [1]);
    });

    test('an empty line has no moves and no error', () {
      final ctx = LineContext.parse(TacticalLine.uci(initialFen, []));
      expect(ctx.moves, isEmpty);
      expect(ctx.error, isNull);
      expect(ctx.finalPosition.fen, ctx.start.fen);
    });

    test('stops at an illegal move', () {
      final ctx = LineContext.parse(
          TacticalLine.uci(initialFen, ['e2e4', 'e7e5', 'e2e4', 'g8f6']));
      expect(ctx.moves, hasLength(2));
      expect(ctx.error!.moveIndex, 2);
      expect(ctx.error!.kind, LineErrorKind.illegalMove);
      expect(ctx.error!.input, 'e2e4');
    });

    test('stops at a malformed move', () {
      final ctx =
          LineContext.parse(TacticalLine.uci(initialFen, ['e2e4', 'zz']));
      expect(ctx.moves, hasLength(1));
      expect(ctx.error!.kind, LineErrorKind.invalidNotation);
    });

    test('stops at an unresolvable SAN move', () {
      final ctx = LineContext.parse(TacticalLine.san(
          initialFen, ['e4', 'e5', 'Qh5', 'Nc6', 'Bc4', 'Nf6', 'Qxf7#', 'a6']));
      expect(ctx.moves, hasLength(7));
      expect(ctx.error!.moveIndex, 7);
      expect(ctx.error!.kind, LineErrorKind.unresolvedSan);
      expect(ctx.finalPosition.isCheckmate, isTrue);
    });

    test('moves after a checkmate are illegal', () {
      final ctx = LineContext.parse(TacticalLine.uci(
          initialFen, ['f2f3', 'e7e5', 'g2g4', 'd8h4', 'a2a3']));
      expect(ctx.moves, hasLength(4));
      expect(ctx.error!.kind, LineErrorKind.illegalMove);
    });

    test('throws a FormatException for an invalid FEN', () {
      for (final fen in [
        '',
        'garbage',
        '8/8/8/8/8/8/8/8 w - - 0 1',
        '8/8/8/8/8/8/8/4K3 w - - 0 1',
        '4k3/8/8/8/8/8/8/4K2P w - - 0 1',
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1',
      ]) {
        expect(() => LineContext.parse(TacticalLine.uci(fen, [])),
            throwsFormatException,
            reason: fen);
      }
    });

    test('only throws FormatException on random FENs', () {
      final random = Random(7);
      const alphabet = 'rnbqkpRNBQKP12345678/ w-0b_';
      for (var i = 0; i < 20000; i++) {
        final fen = String.fromCharCodes([
          for (var j = random.nextInt(40); j > 0; j--)
            alphabet.codeUnitAt(random.nextInt(alphabet.length)),
        ]);
        try {
          LineContext.parse(TacticalLine.uci(fen, ['e2e4']));
        } on FormatException {
          // expected
        }
      }
    });

    test('keeps the optional evaluation inputs', () {
      final probes = [
        const ZugzwangProbe(Evaluation.cp(0), Evaluation.cp(300))
      ];
      final ctx = LineContext.parse(TacticalLine.uci(
        initialFen,
        ['e2e4'],
        finalEvaluation: const Evaluation.cp(250),
        zugzwangProbes: probes,
      ));
      expect(ctx.finalEvaluation, const Evaluation.cp(250));
      expect(ctx.zugzwangProbes, hasLength(1));
    });
  });
}
