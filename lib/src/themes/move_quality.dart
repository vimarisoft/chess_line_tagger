import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/move_parsing.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// A pov move, not the last one, that does nothing forcing: it neither gives
/// nor escapes a check, captures nothing, attacks no opponent piece, is not an
/// advanced pawn move and is not a king move.
Iterable<Evidence> detectQuietMove(LineContext context) sync* {
  final lastIndex = context.moves.length - 1;
  for (final move in context.povMoves) {
    if (move.index != lastIndex && _isQuiet(move, context.pov)) {
      yield Evidence(moveIndex: move.index, squares: [move.to]);
    }
  }
}

/// The last move is uneventful (like a quiet move, but it may be a king move
/// or escape a check) and had at least 3 alternatives, or a pov move
/// escapes a check quietly (see [_checkEscape]).
Iterable<Evidence> detectDefensiveMove(LineContext context) {
  final last = context.moves.last;
  if (legalMoveCount(last.before) >= 3 && _isUneventful(last, context.pov)) {
    return [
      Evidence(moveIndex: last.index, squares: [last.from, last.to]),
    ];
  }
  final escape = _checkEscape(context);
  return escape == null ? const [] : [escape];
}

/// The first pov move decides: it escapes a check with a move that is neither
/// a check nor a capture, and the position had at least 3 legal moves. A
/// first pov move that gives check, captures or had fewer than 3 moves ends
/// the search without a match (a quirk of the original).
Evidence? _checkEscape(LineContext context) {
  for (final move in context.povMoves) {
    if (move.isCheck || move.isCapture) return null;
    if (legalMoveCount(move.before) < 3) return null;
    if (move.before.isCheck) {
      return Evidence(moveIndex: move.index, squares: [move.from, move.to]);
    }
  }
  return null;
}

/// A pov bishop, rook or queen moves without capturing along the line of an
/// opponent ray piece it could have captured, and that piece moves along that
/// kind of line. Evidence: origin, the opponent piece and destination.
Iterable<Evidence> detectCollinearMove(LineContext context) sync* {
  for (final move in context.povMoves) {
    if (!rayRoles.contains(move.roleAfterMove) || move.isCapture) continue;
    final evidence = _collinearTarget(move, context.pov);
    if (evidence != null) yield evidence;
  }
}

Evidence? _collinearTarget(LineMove move, Side pov) {
  final board = move.before.board;
  final piece = board.pieceAt(move.from)!;
  for (final square in attacks(piece, move.from, board.occupied).squares) {
    final target = board.pieceAt(square);
    if (target == null ||
        target.color == pov ||
        !rayRoles.contains(target.role) ||
        !_areCollinear(move.from, square, move.to)) {
      continue;
    }
    final orthogonal =
        move.from.rank == square.rank || move.from.file == square.file;
    if (orthogonal && target.role == Role.bishop) continue;
    if (!orthogonal && target.role == Role.rook) continue;
    if (move.before.legalMovesOf(move.from).has(square)) {
      return Evidence(
        moveIndex: move.index,
        squares: [move.from, square, move.to],
      );
    }
  }
  return null;
}

// Whether three squares share a rank, a file or a diagonal.
bool _areCollinear(Square a, Square b, Square c) {
  int rank(Square s) => s.rank.value;
  int file(Square s) => s.file.value;
  return (rank(a) == rank(b) && rank(b) == rank(c)) ||
      (file(a) == file(b) && file(b) == file(c)) ||
      (rank(a) - file(a) == rank(b) - file(b) &&
          rank(b) - file(b) == rank(c) - file(c)) ||
      (rank(a) + file(a) == rank(b) + file(b) &&
          rank(b) + file(b) == rank(c) + file(c));
}

// A quiet move also gives and escapes no check and is not a king move.
bool _isQuiet(LineMove move, Side pov) =>
    _isUneventful(move, pov) &&
    !move.before.isCheck &&
    move.roleAfterMove != Role.king;

// A move that gives no check, takes nothing, attacks no opponent piece and is
// not an advanced pawn move.
bool _isUneventful(LineMove move, Side pov) =>
    !move.isCheck &&
    !move.isCapture &&
    attackedOpponentSquares(move.after.board, move.to, pov).isEmpty &&
    !_isAdvancedPawnMove(move);

// A promotion, or a pawn that reaches the fifth rank or beyond from its side.
bool _isAdvancedPawnMove(LineMove move) {
  if (move.promotion != null) return true;
  if (move.role != Role.pawn) return false;
  return move.side == Side.white ? move.to.rank > 4 : move.to.rank < 3;
}
