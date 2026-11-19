import 'dart:math';

import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// A pov move, other than the last one, lands on a safe square and attacks
/// two or more pieces that are worth more than the forking piece or hanging.
Iterable<Evidence> detectFork(LineContext context) sync* {
  final moves = context.povMoves;
  for (final move in moves.take(max(0, moves.length - 1))) {
    final board = move.after.board;
    final to = move.to;
    if (isInBadSpot(board, to)) continue;

    final forkerValue = pieceValues[move.roleAfterMove]!;
    final capturers = board.attacksTo(to, context.pov.opposite);
    final forked = <Square>[];
    for (final (piece, square)
        in attackedOpponentSquares(board, to, context.pov)) {
      if (piece.role == Role.pawn) continue;
      if (pieceValues[piece.role]! > forkerValue ||
          (isHanging(board, piece, square) && !capturers.has(square))) {
        forked.add(square);
      }
    }
    if (forked.length > 1) {
      yield Evidence(moveIndex: move.index, squares: [to, ...forked]);
    }
  }
}
