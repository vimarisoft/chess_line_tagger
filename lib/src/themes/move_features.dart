import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/move_parsing.dart';
import '../model/tag_result.dart';

/// A pov pawn reaches the 7th rank (or the 2nd for Black), or promotes.
Iterable<Evidence> detectAdvancedPawn(LineContext context) => [
      for (final move in context.povMoves)
        if (move.role == Role.pawn &&
            (move.side == Side.white ? move.to.rank > 5 : move.to.rank < 2))
          Evidence(moveIndex: move.index, squares: [move.to]),
    ];

/// A pov move gives check with two pieces.
Iterable<Evidence> detectDoubleCheck(LineContext context) => [
      for (final move in context.povMoves)
        if (move.checkers.size > 1)
          Evidence(
              moveIndex: move.index, squares: move.checkers.squares.toList()),
    ];

/// The first pov move that captures on f2 or f7 decides: the theme holds when
/// the opponent's king still stands on e1 or e8.
Iterable<Evidence> detectAttackingF2F7(LineContext context) {
  for (final move in context.povMoves) {
    final onF2F7 = move.to == Square.f2 || move.to == Square.f7;
    if (onF2F7 && move.before.board.pieceAt(move.to) != null) {
      final kingSquare = move.to == Square.f7 ? Square.e8 : Square.e1;
      final king = move.after.board.pieceAt(kingSquare);
      final found =
          king != null && king.role == Role.king && king.color != context.pov;
      return found
          ? [
              Evidence(moveIndex: move.index, squares: [move.to, kingSquare]),
            ]
          : const [];
    }
  }
  return const [];
}

/// A pov move captures en passant.
Iterable<Evidence> detectEnPassant(LineContext context) =>
    _povMovesWhere(context, (move) => move.isEnPassant);

/// A pov move castles.
Iterable<Evidence> detectCastling(LineContext context) =>
    _povMovesWhere(context, (move) => move.isCastling);

/// A pov move promotes.
Iterable<Evidence> detectPromotion(LineContext context) =>
    _povMovesWhere(context, (move) => move.promotion != null);

/// The first pov move that checkmates or promotes decides: a mate counts only
/// when it promotes to a knight, otherwise any promotion that is not to a
/// queen counts.
Iterable<Evidence> detectUnderPromotion(LineContext context) {
  for (final move in context.povMoves) {
    final bool found;
    if (move.after.isCheckmate) {
      found = move.promotion == Role.knight;
    } else if (move.promotion != null && move.promotion != Role.queen) {
      found = true;
    } else {
      continue;
    }
    return found
        ? [
            Evidence(moveIndex: move.index, squares: [move.to]),
          ]
        : const [];
  }
  return const [];
}

Iterable<Evidence> _povMovesWhere(
  LineContext context,
  bool Function(LineMove move) test,
) =>
    [
      for (final move in context.povMoves)
        if (test(move)) Evidence(moveIndex: move.index, squares: [move.to]),
    ];
