import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/move_parsing.dart';
import '../core/pins.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// After a pov move, a pinned opponent piece cannot attack a pov piece that
/// is worth more than it or hanging, or cannot escape a pov attacker that
/// takes it. One evidence per pov move: the pinned square and the other piece.
Iterable<Evidence> detectPin(LineContext context) sync* {
  for (final move in context.povMoves) {
    final squares = _pinPreventsAttack(move, context.pov) ??
        _pinPreventsEscape(move, context.pov);
    if (squares != null) {
      yield Evidence(moveIndex: move.index, squares: squares);
    }
  }
}

// The pinned piece can't attack a pov piece.
List<Square>? _pinPreventsAttack(LineMove move, Side pov) {
  final board = move.after.board;
  for (final (square, piece) in board.pieces) {
    if (piece.color == pov) continue;
    final pinDir = pinRay(board, piece.color, square);
    if (pinDir == SquareSet.full) continue;
    for (final attack in attacks(piece, square, board.occupied).squares) {
      final attacked = board.pieceAt(attack);
      if (attacked != null &&
          attacked.color == pov &&
          !pinDir.has(attack) &&
          (pieceValues[attacked.role]! > pieceValues[piece.role]! ||
              isHanging(board, attacked, attack))) {
        return [square, attack];
      }
    }
  }
  return null;
}

// The pinned piece can't escape a pov attacker.
List<Square>? _pinPreventsEscape(LineMove move, Side pov) {
  final board = move.after.board;
  for (final (pinnedSquare, pinned) in board.pieces) {
    if (pinned.color == pov) continue;
    final pinDir = pinRay(board, pinned.color, pinnedSquare);
    if (pinDir == SquareSet.full) continue;
    for (final attackerSquare in board.attacksTo(pinnedSquare, pov).squares) {
      if (!pinDir.has(attackerSquare)) continue;
      final attacker = board.pieceAt(attackerSquare)!;
      if (pieceValues[pinned.role]! > pieceValues[attacker.role]!) {
        return [pinnedSquare, attackerSquare];
      }
      if (isHanging(board, pinned, pinnedSquare) &&
          !board.attacksTo(attackerSquare, pov.opposite).has(pinnedSquare) &&
          pseudoLegalTargets(move.after, pinnedSquare)
              .squares
              .any((to) => !pinDir.has(to))) {
        return [pinnedSquare, attackerSquare];
      }
    }
  }
  return null;
}
