import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// After a pov move (not the first), the pov is two or more points of
/// material below where it stood after move 0, and no opponent move from
/// move 2 on promotes (as in the original tagger).
///
/// Only the first such pov move counts.
Iterable<Evidence> detectSacrifice(LineContext context) {
  final moves = context.moves;
  final initial = materialDiff(moves[0].after.board, context.pov);
  for (final move in context.povMoves.skip(1)) {
    if (materialDiff(move.after.board, context.pov) - initial > -2) continue;
    final opponentPromotes = moves.any(
      (m) => m.index.isEven && m.index >= 2 && m.promotion != null,
    );
    return opponentPromotes
        ? const []
        : [
            Evidence(moveIndex: move.index, squares: [move.to]),
          ];
  }
  return const [];
}
