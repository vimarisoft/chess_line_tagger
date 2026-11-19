import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/move_parsing.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// A pov move (after the first) takes a loose piece, or mates, and its previous
/// pov move had captured a piece that defended the square it now takes.
///
/// A loose piece is one that the move does not trade down (its value is at most
/// the capturer's), that is not defended, and that did not just move there.
/// Evidence: the square of the defender that was captured, and the square of
/// the move that exploits it.
Iterable<Evidence> detectCapturingDefender(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    if (!move.after.isCheckmate && !_takesLoosePiece(move, moves)) continue;

    final previous = moves[move.index - 2];
    if (previous.isCheck || previous.to == move.from) continue;

    // The piece the previous move captured, seen from the position before it.
    final board = previous.before.board;
    final defender = board.pieceAt(previous.to);
    if (defender != null &&
        board.attacksTo(move.to, defender.color).has(previous.to) &&
        !previous.before.isCheck) {
      yield Evidence(
        moveIndex: move.index,
        squares: [previous.to, move.to],
      );
    }
  }
}

bool _takesLoosePiece(LineMove move, List<LineMove> moves) {
  final board = move.before.board;
  final captured = board.pieceAt(move.to);
  final mover = move.roleAfterMove;
  return captured != null &&
      mover != Role.king &&
      pieceValues[captured.role]! <= pieceValues[mover]! &&
      isHanging(board, captured, move.to) &&
      moves[move.index - 1].to != move.to;
}
