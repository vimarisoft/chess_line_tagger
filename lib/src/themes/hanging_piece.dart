import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// The first pov move takes an undefended piece, and the pov does not lose
/// that material back later.
Iterable<Evidence> detectHangingPiece(LineContext context) {
  final moves = context.moves;
  final opponentMove = moves[0];
  final povMove = moves[1];
  final to = povMove.to;
  final board = opponentMove.after.board;
  final captured = board.pieceAt(to);

  if (captured == null || captured.role == Role.pawn) return const [];
  if (!isHanging(board, captured, to)) return const [];

  // The opponent just took a piece of equal or greater value on that square.
  final opponentCapture = context.start.board.pieceAt(opponentMove.to);
  if (opponentCapture != null &&
      pieceValues[opponentCapture.role]! >= pieceValues[captured.role]! &&
      opponentMove.to == to) {
    return const [];
  }

  final keepsMaterial = moves.length < 4 ||
      materialDiff(moves[3].after.board, context.pov) >=
          materialDiff(povMove.after.board, context.pov);
  return keepsMaterial
      ? [
          Evidence(moveIndex: 1, squares: [to]),
        ]
      : const [];
}
