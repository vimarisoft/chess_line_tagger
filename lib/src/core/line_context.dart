import 'package:dartchess/dartchess.dart';

import '../model/evaluation.dart';
import '../model/tactical_line.dart';
import '../model/tag_result.dart';
import 'move_parsing.dart';

/// A parsed line: every position and move, ready for the detectors.
///
/// Parsing stops at the first move that cannot be played; [moves] then holds
/// the moves before it and [error] describes the failure.
final class LineContext {
  LineContext._({
    required this.start,
    required this.moves,
    required this.finalEvaluation,
    required this.zugzwangProbes,
    required this.error,
  });

  /// Parses [line].
  ///
  /// Throws a [FormatException] if the FEN is not a valid position.
  factory LineContext.parse(TacticalLine line) {
    final start = _parseFen(line.fen);
    final moves = <LineMove>[];
    LineError? error;
    var position = start;

    parsing:
    for (var i = 0; i < line.moves.length; i++) {
      final text = line.moves[i];
      switch (resolveMove(position, text, line.notation)) {
        case FailedMove(:final kind):
          error = LineError(moveIndex: i, kind: kind, input: text);
          break parsing;
        case ResolvedMove(:final move):
          final lineMove = buildLineMove(i, position, move);
          moves.add(lineMove);
          position = lineMove.after;
      }
    }

    return LineContext._(
      start: start,
      moves: List.unmodifiable(moves),
      finalEvaluation: line.finalEvaluation,
      zugzwangProbes: line.zugzwangProbes,
      error: error,
    );
  }

  /// Position before move 0.
  final Position start;

  /// The playable moves of the line.
  final List<LineMove> moves;

  /// Evaluation after the last move, if given.
  final Evaluation? finalEvaluation;

  /// Zugzwang probes, one per pov move, if given.
  final List<ZugzwangProbe?>? zugzwangProbes;

  /// The first unplayable move, if any.
  final LineError? error;

  /// The side that benefits from move 0: the one not moving in [start].
  Side get pov => start.turn.opposite;

  /// The moves of [pov], at the odd indices.
  late final List<LineMove> povMoves =
      List.unmodifiable(moves.where((m) => m.index.isOdd));

  /// The position after the last playable move.
  Position get finalPosition => moves.isEmpty ? start : moves.last.after;
}

Position _parseFen(String fen) {
  try {
    return Chess.fromSetup(Setup.parseFen(fen));
  } on FenException catch (e) {
    throw FormatException('Invalid FEN: $e', fen);
  } on PositionSetupException catch (e) {
    throw FormatException('Invalid position: $e', fen);
  }
}
