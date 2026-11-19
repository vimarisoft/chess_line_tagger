import 'package:dartchess/dartchess.dart';

import '../core/geometry.dart';
import '../core/line_context.dart';
import '../model/tag_result.dart';

/// The pov attacks the opponent's king, castled or at home on the king's side
/// (files g and h), in a middlegame.
Iterable<Evidence> detectKingsideAttack(LineContext context) => _sideAttack(
      context,
      cornerFile: 7,
      kingFiles: const [6, 7],
      minPieces: 20,
    );

/// The pov attacks the opponent's king on the queen's side (files a to c).
Iterable<Evidence> detectQueensideAttack(LineContext context) => _sideAttack(
      context,
      cornerFile: 0,
      kingFiles: const [0, 1, 2],
      minPieces: 18,
    );

/// The opponent's king, after move 0, stands on its back rank on one of
/// [kingFiles] with at least [minPieces] pieces on the board, and the pov
/// gives check at some point. Then each pov move scores: +1 for a check, +1
/// for a capture within 3 squares of the corner, -1 for a move at least 5
/// squares away from it. The theme needs a score of 2.
///
/// Evidence: the opponent's king square.
Iterable<Evidence> _sideAttack(
  LineContext context, {
  required int cornerFile,
  required List<int> kingFiles,
  required int minPieces,
}) {
  final pov = context.pov;
  final backRank = pov == Side.white ? 7 : 0;
  final board = context.moves.first.after.board;
  final king = board.kingOf(pov.opposite);

  // Quirk of the original: it tests `not king_square`, which also rejects a
  // king on a1 (square 0).
  if (king == null || king.value == 0) return const [];
  if (king.rank != backRank ||
      !kingFiles.contains(king.file.value) ||
      board.occupied.size < minPieces ||
      !context.povMoves.any((move) => move.isCheck)) {
    return const [];
  }

  final corner = Square.fromCoords(File(cornerFile), Rank(backRank));
  var score = 0;
  for (final move in context.povMoves) {
    final distance = squareDistance(corner, move.to);
    if (move.isCheck) score++;
    if (move.isCapture && distance <= 3) {
      score++;
    } else if (distance >= 5) {
      score--;
    }
  }
  return score >= 2
      ? [
          Evidence(squares: [king])
        ]
      : const [];
}
