import 'package:dartchess/dartchess.dart';

/// The line through the king of [color] and the enemy slider that pins the
/// piece on [square], or [SquareSet.full] if that piece is not pinned.
SquareSet pinRay(Board board, Side color, Square square) {
  final king = board.kingOf(color);
  if (king == null) return SquareSet.full;

  final enemy = board.bySide(color.opposite);
  final bit = SquareSet.fromSquare(square);
  final lines = [
    (rookAttacks(king, SquareSet.empty), board.rooksAndQueens),
    (bishopAttacks(king, SquareSet.empty), board.bishopsAndQueens),
  ];
  for (final (rays, sliders) in lines) {
    if (!rays.isIntersected(bit)) continue;
    // The square can only lie on one kind of line from the king.
    for (final sniper in (rays & sliders & enemy).squaresReversed) {
      if ((between(sniper, king) & (board.occupied | bit)) == bit) {
        return ray(king, sniper);
      }
    }
    break;
  }
  return SquareSet.full;
}

/// Whether the piece on [square] is pinned to the king of [color].
bool isPinned(Board board, Side color, Square square) =>
    pinRay(board, color, square) != SquareSet.full;

/// The squares the piece on [from] can move to, ignoring checks and pins.
///
/// Castling is not included. En passant is only included for the side to move.
SquareSet pseudoLegalTargets(Position position, Square from) {
  final board = position.board;
  final piece = board.pieceAt(from);
  if (piece == null) return SquareSet.empty;

  if (piece.role != Role.pawn) {
    return attacks(piece, from, board.occupied).diff(board.bySide(piece.color));
  }

  final side = piece.color;
  var targets = pawnAttacks(side, from) & board.bySide(side.opposite);
  final epSquare = position.epSquare;
  if (epSquare != null && side == position.turn) {
    targets =
        targets | (pawnAttacks(side, from) & SquareSet.fromSquare(epSquare));
  }

  final delta = side == Side.white ? 8 : -8;
  final step = from + delta;
  if (step >= 0 && step < 64 && !board.occupied.has(Square(step))) {
    targets = targets.withSquare(Square(step));
    final onStartRank = from.rank == (side == Side.white ? 1 : 6);
    final doubleStep = step + delta;
    if (onStartRank && !board.occupied.has(Square(doubleStep))) {
      targets = targets.withSquare(Square(doubleStep));
    }
  }
  return targets;
}
