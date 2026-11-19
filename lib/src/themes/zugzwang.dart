import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/evaluation.dart';
import '../model/tag_result.dart';

/// The opponent would be better off if it could pass after a pov move.
///
/// Needs `zugzwangProbes`, one per pov move; without them, or for a move with
/// no probe, nothing is found. Positions in check or with more than 15 legal
/// moves are not considered. The first pov move whose probe qualifies decides.
///
/// Evidence: the index of that pov move.
Iterable<Evidence> detectZugzwang(LineContext context) {
  final probes = context.zugzwangProbes;
  if (probes == null) return const [];

  final opponent = context.pov.opposite;
  final povMoves = context.povMoves;
  for (var i = 0; i < povMoves.length && i < probes.length; i++) {
    final probe = probes[i];
    final move = povMoves[i];
    if (probe == null || move.isCheck || legalMoveCount(move.after) > 15) {
      continue;
    }
    if (_winChances(probe.asIs, opponent) <
        _winChances(probe.turnPassed, opponent) - 0.3) {
      return [Evidence(moveIndex: move.index)];
    }
  }
  return const [];
}

// Winning chances of [side], from -1 to 1. A mate counts as a sure win or
// loss; otherwise the logistic curve of lichess is used.
double _winChances(Evaluation evaluation, Side side) {
  final cp = evaluation.centipawnsFor(side);
  if (evaluation.mate != null) return cp > 0 ? 1 : -1;
  return 2 / (1 + math.exp(-0.00368208 * cp)) - 1;
}
