import 'package:meta/meta.dart';

import 'evaluation.dart';

/// Notation of the moves of a [TacticalLine].
enum MoveNotation {
  /// Long algebraic notation such as `e2e4` or `e7e8q`; castling is the
  /// king move (`e1g1`).
  uci,

  /// Standard algebraic notation such as `Nf3` or `O-O`.
  san,
}

/// Engine evaluations of the position as is and with the turn passed.
///
/// Used by the zugzwang theme. Both values are from White's point of view.
@immutable
final class ZugzwangProbe {
  /// Creates a probe from the two evaluations.
  const ZugzwangProbe(this.asIs, this.turnPassed);

  /// Evaluation of the position after the pov move, with the opponent to move.
  final Evaluation asIs;

  /// Evaluation of the same position with the side to move passing.
  final Evaluation turnPassed;
}

/// A tactical line: a starting position and the moves played from it.
///
/// Move 0 is the move that creates the problem, normally a mistake by the
/// side to move in [fen]. The side that does not move in [fen] is the point
/// of view (pov): it plays the odd-indexed moves and is assumed to find the
/// best move every time, against the best defense. Themes are only meaningful
/// for lines that satisfy this assumption; it is not checked.
@immutable
final class TacticalLine {
  /// A line with moves in UCI notation.
  TacticalLine.uci(
    this.fen,
    List<String> moves, {
    this.finalEvaluation,
    List<ZugzwangProbe?>? zugzwangProbes,
  })  : notation = MoveNotation.uci,
        moves = List.unmodifiable(moves),
        zugzwangProbes =
            zugzwangProbes == null ? null : List.unmodifiable(zugzwangProbes);

  /// A line with moves in SAN notation.
  TacticalLine.san(
    this.fen,
    List<String> moves, {
    this.finalEvaluation,
    List<ZugzwangProbe?>? zugzwangProbes,
  })  : notation = MoveNotation.san,
        moves = List.unmodifiable(moves),
        zugzwangProbes =
            zugzwangProbes == null ? null : List.unmodifiable(zugzwangProbes);

  /// FEN of the position before move 0.
  final String fen;

  /// The moves, in [notation].
  final List<String> moves;

  /// The notation of [moves].
  final MoveNotation notation;

  /// Evaluation after the last move. Enables `crushing`, `advantage` and
  /// `equality` when the line does not end in checkmate.
  final Evaluation? finalEvaluation;

  /// One entry per pov move (entry `k` belongs to move `2k + 1`); `null`
  /// entries mean no data for that move. Enables `zugzwang`.
  final List<ZugzwangProbe?>? zugzwangProbes;
}
