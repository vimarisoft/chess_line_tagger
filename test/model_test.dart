import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:dartchess/dartchess.dart';
import 'package:test/test.dart';

void main() {
  group('PuzzleTheme', () {
    test('fromName round-trips every theme', () {
      for (final theme in PuzzleTheme.values) {
        expect(PuzzleTheme.fromName(theme.name), theme);
      }
    });

    test('unknown and never-emitted names are not themes', () {
      for (final name in ['overloading', 'coercion', 'simplification', 'x']) {
        expect(PuzzleTheme.fromName(name), isNull);
      }
    });

    test('keeps the exact Lichess keys', () {
      expect(PuzzleTheme.queenRookEndgame.name, 'queenRookEndgame');
      expect(PuzzleTheme.attackingF2F7.name, 'attackingF2F7');
      expect(PuzzleTheme.xRayAttack.name, 'xRayAttack');
    });
  });

  group('Evaluation', () {
    test('centipawnsFor flips the sign for Black', () {
      expect(const Evaluation.cp(150).centipawnsFor(Side.white), 150);
      expect(const Evaluation.cp(150).centipawnsFor(Side.black), -150);
    });

    test('a mate counts as a huge score for the side that mates', () {
      const whiteMates = Evaluation.mate(3);
      expect(whiteMates.centipawnsFor(Side.white), Evaluation.mateCentipawns);
      expect(whiteMates.centipawnsFor(Side.black), -Evaluation.mateCentipawns);
      const blackMates = Evaluation.mate(-2);
      expect(blackMates.centipawnsFor(Side.black), Evaluation.mateCentipawns);
    });

    test('has value equality', () {
      expect(const Evaluation.cp(10), const Evaluation.cp(10));
      expect(const Evaluation.cp(10) == const Evaluation.mate(10), isFalse);
    });
  });

  group('theme relations', () {
    test('every exclusion set has at least two themes', () {
      for (final set in themeExclusions) {
        expect(set.length >= 2, isTrue);
      }
    });

    test('an implied theme is never exclusive with its implier', () {
      themeImplications.forEach((theme, implied) {
        expect(implied.contains(theme), isFalse);
        for (final other in implied) {
          expect(areExclusive(theme, other), isFalse);
        }
      });
    });

    test('the length, endgame and mate-pattern groups are exclusive sets', () {
      for (final group in [
        ThemeGroup.lengths,
        ThemeGroup.phases,
        ThemeGroup.mateThemes,
      ]) {
        final themes =
            PuzzleTheme.values.where((t) => t.group == group).toSet();
        expect(
            themeExclusions.any((set) =>
                set.length == themes.length && themes.every(set.contains)),
            isTrue);
      }
    });

    test('mate excludes the evaluation goals but not mate patterns', () {
      expect(areExclusive(PuzzleTheme.mate, PuzzleTheme.crushing), isTrue);
      expect(areExclusive(PuzzleTheme.mate, PuzzleTheme.backRankMate), isFalse);
      expect(
          areExclusive(PuzzleTheme.fork, PuzzleTheme.kingsideAttack), isTrue);
      expect(areExclusive(PuzzleTheme.fork, PuzzleTheme.backRankMate), isFalse);
      expect(areExclusive(PuzzleTheme.fork, PuzzleTheme.fork), isFalse);
    });
  });
}
