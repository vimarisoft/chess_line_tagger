import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:chess_line_tagger/src/core/line_context.dart';
import 'package:chess_line_tagger/src/themes/detector.dart';
import 'package:test/test.dart';

const initialFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

LineContext context(List<String> moves) =>
    LineContext.parse(TacticalLine.uci(initialFen, moves));

Detector always([int? moveIndex]) => (_) => [Evidence(moveIndex: moveIndex)];

Iterable<Evidence> never(LineContext _) => const [];

void main() {
  group('tagLine', () {
    test('reports an unplayable move and classifies the moves before it', () {
      final result = tagLine(TacticalLine.uci(initialFen, ['e2e4', 'e2e5']));
      expect(result.error!.moveIndex, 1);
      expect(result.error!.kind, LineErrorKind.illegalMove);
      expect(result.themes, isEmpty);
    });

    test('throws a FormatException for an invalid FEN', () {
      expect(() => tagLine(TacticalLine.uci('nonsense', ['e2e4'])),
          throwsFormatException);
    });

    test('returns an unmodifiable result', () {
      final result = tagLine(TacticalLine.uci(initialFen, ['e2e4', 'e7e5']));
      expect(result.has(PuzzleTheme.fork), isFalse);
      expect(() => result.themes[PuzzleTheme.fork] = [],
          throwsA(isA<UnsupportedError>()));
    });
  });

  group('runDetectors', () {
    test('keeps the registry order and the evidence', () {
      final found = runDetectors(context(['e2e4', 'e7e5', 'g1f3']), {
        PuzzleTheme.fork: always(2),
        PuzzleTheme.pin: always(),
        PuzzleTheme.skewer: never,
      });
      expect(found.keys, [PuzzleTheme.fork, PuzzleTheme.pin]);
      expect(found[PuzzleTheme.fork]!.single.moveIndex, 2);
      expect(found[PuzzleTheme.pin]!.single.moveIndex, isNull);
    });

    test('the first of two exclusive themes wins', () {
      final found = runDetectors(context(['e2e4', 'e7e5']), {
        PuzzleTheme.mate: always(),
        PuzzleTheme.crushing: always(),
        PuzzleTheme.equality: always(),
        PuzzleTheme.mateIn1: always(),
        PuzzleTheme.mateIn2: always(),
        PuzzleTheme.backRankMate: always(),
        PuzzleTheme.smotheredMate: always(),
      });
      expect(found.keys, [
        PuzzleTheme.mate,
        PuzzleTheme.mateIn1,
        PuzzleTheme.backRankMate,
      ]);
    });

    test('side attacks are skipped after a fork or a back rank mate', () {
      final found = runDetectors(context(['e2e4', 'e7e5']), {
        PuzzleTheme.fork: always(),
        PuzzleTheme.kingsideAttack: always(),
        PuzzleTheme.queensideAttack: always(),
        PuzzleTheme.pin: always(),
      });
      expect(found.keys, [PuzzleTheme.fork, PuzzleTheme.pin]);
    });

    test('an excluded detector is not even run', () {
      var calls = 0;
      runDetectors(context(['e2e4', 'e7e5']), {
        PuzzleTheme.mate: always(),
        PuzzleTheme.crushing: (_) {
          calls++;
          return const [];
        },
      });
      expect(calls, 0);
    });

    test('lines with fewer than two moves get no themes', () {
      var calls = 0;
      Iterable<Evidence> counting(LineContext _) {
        calls++;
        return const [Evidence()];
      }

      expect(runDetectors(context([]), {PuzzleTheme.fork: counting}), isEmpty);
      expect(runDetectors(context(['e2e4']), {PuzzleTheme.fork: counting}),
          isEmpty);
      expect(calls, 0);
    });
  });
}
