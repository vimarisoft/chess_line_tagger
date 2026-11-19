import 'package:dartchess/dartchess.dart';

import 'pins.dart';

/// Material value of each role; the king counts as 99.
const Map<Role, int> pieceValues = {
  Role.pawn: 1,
  Role.knight: 3,
  Role.bishop: 3,
  Role.rook: 5,
  Role.queen: 9,
  Role.king: 99,
};

/// Roles that attack along rays.
const List<Role> rayRoles = [Role.queen, Role.rook, Role.bishop];

/// Total material of [side], without the king.
int materialCount(Board board, Side side) {
  var total = 0;
  for (final role in Role.values) {
    if (role == Role.king) continue;
    total += board.piecesOf(side, role).size * pieceValues[role]!;
  }
  return total;
}

/// Material of [side] minus material of the opponent.
int materialDiff(Board board, Side side) =>
    materialCount(board, side) - materialCount(board, side.opposite);

/// The pieces not of side [pov] that the piece on [from] attacks, with their
/// squares.
List<(Piece, Square)> attackedOpponentSquares(
  Board board,
  Square from,
  Side pov,
) {
  final piece = board.pieceAt(from);
  if (piece == null) return const [];
  return [
    for (final square in attacks(piece, from, board.occupied).squares)
      if (board.pieceAt(square) case final target? when target.color != pov)
        (target, square),
  ];
}

/// Whether [piece] on [square] has a defender, also counting a defender that
/// stands behind an attacking ray piece (x-ray defense).
bool isDefended(Board board, Piece piece, Square square) {
  if (board.attacksTo(square, piece.color).isNotEmpty) return true;
  for (final attacker
      in board.attacksTo(square, piece.color.opposite).squares) {
    final attackerPiece = board.pieceAt(attacker);
    if (attackerPiece != null && rayRoles.contains(attackerPiece.role)) {
      final withoutAttacker = board.removePieceAt(attacker);
      if (withoutAttacker.attacksTo(square, piece.color).isNotEmpty) {
        return true;
      }
    }
  }
  return false;
}

/// Whether [piece] on [square] is not defended.
bool isHanging(Board board, Piece piece, Square square) =>
    !isDefended(board, piece, square);

/// Whether a non-king piece of lower value attacks [square].
bool canBeTakenByLowerPiece(Board board, Piece piece, Square square) {
  for (final attacker
      in board.attacksTo(square, piece.color.opposite).squares) {
    final role = board.roleAt(attacker)!;
    if (role != Role.king && pieceValues[role]! < pieceValues[piece.role]!) {
      return true;
    }
  }
  return false;
}

/// Whether the piece on [square] is attacked and either hanging or takeable
/// by a lower piece. An empty square is never in a bad spot.
bool isInBadSpot(Board board, Square square) {
  final piece = board.pieceAt(square);
  if (piece == null) return false;
  return board.attacksTo(square, piece.color.opposite).isNotEmpty &&
      (isHanging(board, piece, square) ||
          canBeTakenByLowerPiece(board, piece, square));
}

/// Whether the piece on [square] is attacked, and every move it has, other
/// than taking an equal or better piece, leaves it in a bad spot.
///
/// Pawns, kings, pinned pieces and any piece of a side in check are never
/// trapped.
bool isTrapped(Position position, Square square) {
  final board = position.board;
  if (position.isCheck || isPinned(board, position.turn, square)) return false;
  final piece = board.pieceAt(square);
  if (piece == null || piece.role == Role.pawn || piece.role == Role.king) {
    return false;
  }
  if (!isInBadSpot(board, square)) return false;

  for (final to in position.legalMovesOf(square).squares) {
    final captured = board.pieceAt(to);
    if (captured != null &&
        pieceValues[captured.role]! >= pieceValues[piece.role]!) {
      return false;
    }
    final after = position.playUnchecked(NormalMove(from: square, to: to));
    if (!isInBadSpot(after.board, to)) return false;
  }
  return true;
}

/// Number of legal moves of the side to move, counting each promotion piece
/// as a separate move and a castling as one move.
int legalMoveCount(Position position) {
  var count = 0;
  for (final MapEntry(key: from, value: targets)
      in position.legalMoves.entries) {
    final isPawn = position.board.roleAt(from) == Role.pawn;
    for (final to in targets.squares) {
      count += isPawn && (to.rank == 0 || to.rank == 7) ? 4 : 1;
    }
  }
  return count;
}
