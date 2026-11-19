import 'dart:math';

import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../model/tag_result.dart';

/// The opponent's king is on the pov's side of the board, has no pawn in
/// front of it or beside it, and a later pov move (not the first or the last)
/// gives check.
Iterable<Evidence> detectExposedKing(LineContext context) {
  final pov = context.pov;
  final board = context.moves[0].after.board;
  final king = board.kingOf(pov.opposite);
  if (king == null) return const [];

  // Ranks counted from the pov's own back rank.
  final rank = pov == Side.white ? king.rank : 7 - king.rank;
  if (rank < 5) return const [];

  // The three squares toward the pov's side, and the two beside the king.
  final towardPov = pov == Side.white ? -1 : 1;
  final offsets = [
    (-1, towardPov),
    (0, towardPov),
    (1, towardPov),
    (-1, 0),
    (1, 0),
  ];
  final cover = [
    for (final (df, dr) in offsets)
      if (_square(king, df, dr) case final square?) square,
  ];
  final pawn = Piece(color: pov.opposite, role: Role.pawn);
  if (cover.any((square) => board.pieceAt(square) == pawn)) return const [];

  final laterMoves = context.povMoves.skip(1).toList();
  for (final move in laterMoves.take(max(0, laterMoves.length - 1))) {
    if (move.isCheck) {
      return [
        Evidence(moveIndex: move.index, squares: [king, move.to]),
      ];
    }
  }
  return const [];
}

Square? _square(Square from, int df, int dr) {
  final file = from.file + df;
  final rank = from.rank + dr;
  if (file < 0 || file > 7 || rank < 0 || rank > 7) return null;
  return Square.fromCoords(File(file), Rank(rank));
}
