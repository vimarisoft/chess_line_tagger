import 'dart:convert';
import 'dart:io';

import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:chess_line_tagger/src/themes/registry.dart';
import 'package:test/test.dart';

// Same cp that lichess-puzzler's tagger/test.py passes: a huge pov advantage.
const _testCp = 999999998;

/// Compares the themes found with the tags of the original cook.py, for the
/// themes that have a detector.
void main() {
  final json = jsonDecode(File('test/fixtures/lines.json').readAsStringSync())
      as Map<String, Object?>;
  final cases = (json['cases']! as List<Object?>).cast<Map<String, Object?>>();
  final implemented = detectors.keys.toSet();

  group('themes match the original cook.py', () {
    for (final c in cases) {
      final id = c['id']! as String;
      test(id, () {
        final fen = c['fen']! as String;
        final povIsWhite = fen.split(' ')[1] == 'b';
        final result = tagLine(TacticalLine.uci(
          fen,
          (c['moves']! as List<Object?>).cast<String>(),
          finalEvaluation: Evaluation.cp(povIsWhite ? _testCp : -_testCp),
        ));
        final expected = (c['tags']! as List<Object?>)
            .cast<String>()
            .map(PuzzleTheme.fromName)
            .whereType<PuzzleTheme>()
            .where(implemented.contains)
            .toSet();
        expect(result.error, isNull);
        expect(result.tags.toSet(), expected);
      });
    }
  });

  test('evidence points at moves of the line', () {
    for (final c in cases) {
      final moves = (c['moves']! as List<Object?>).cast<String>();
      final result = tagLine(TacticalLine.uci(c['fen']! as String, moves));
      result.themes.forEach((theme, evidence) {
        expect(evidence, isNotEmpty, reason: '${c['id']} ${theme.name}');
        for (final e in evidence) {
          final index = e.moveIndex;
          if (index != null) {
            expect(index >= 0 && index < moves.length, isTrue,
                reason: '${c['id']} ${theme.name} $index');
          }
        }
      });
    }
  });

  // castling and enPassant by the pov do not occur in the fixtures; themes_test
  // covers them with hand-made lines.
  test('the fixtures exercise the implemented themes', () {
    final seen = <PuzzleTheme>{};
    for (final c in cases) {
      for (final tag in (c['tags']! as List<Object?>).cast<String>()) {
        final theme = PuzzleTheme.fromName(tag);
        if (theme != null) seen.add(theme);
      }
    }
    for (final theme in [
      PuzzleTheme.mate,
      PuzzleTheme.fork,
      PuzzleTheme.hangingPiece,
      PuzzleTheme.doubleCheck,
      PuzzleTheme.advancedPawn,
      PuzzleTheme.attackingF2F7,
      PuzzleTheme.underPromotion,
      PuzzleTheme.pin,
      PuzzleTheme.skewer,
      PuzzleTheme.discoveredAttack,
      PuzzleTheme.trappedPiece,
      PuzzleTheme.xRayAttack,
      PuzzleTheme.sacrifice,
      PuzzleTheme.exposedKing,
      PuzzleTheme.capturingDefender,
      PuzzleTheme.kingsideAttack,
      PuzzleTheme.queensideAttack,
      PuzzleTheme.quietMove,
      PuzzleTheme.defensiveMove,
      PuzzleTheme.collinearMove,
      PuzzleTheme.intermezzo,
      PuzzleTheme.clearance,
      PuzzleTheme.attraction,
      PuzzleTheme.deflection,
      PuzzleTheme.interference,
      PuzzleTheme.backRankMate,
      PuzzleTheme.rookEndgame,
      PuzzleTheme.queenRookEndgame,
    ]) {
      expect(seen.contains(theme), isTrue, reason: theme.name);
    }
  });
}
