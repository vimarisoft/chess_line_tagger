import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

/// A pov ray piece lands, without capturing, on or beyond the square the
/// previous pov piece has just left, so the previous move cleared the way
/// (that piece was either not a capture or ended up in a bad spot).
///
/// Evidence: the destination of the previous pov move and of this one.
Iterable<Evidence> detectClearance(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    if (move.before.board.pieceAt(move.to) != null) continue;
    if (!rayRoles.contains(move.roleAfterMove)) continue;

    final opponent = moves[move.index - 1];
    final previous = moves[move.index - 2];
    if (previous.promotion != null ||
        previous.to == move.from ||
        previous.to == move.to ||
        move.before.isCheck) {
      continue;
    }
    if (move.isCheck && opponent.roleAfterMove == Role.king) continue;

    final onTheWay = previous.from == move.to ||
        between(move.from, move.to).has(previous.from);
    if (!onTheWay) continue;

    final wasQuiet = previous.before.board.pieceAt(previous.to) == null;
    if (wasQuiet || isInBadSpot(previous.after.board, previous.to)) {
      yield Evidence(moveIndex: move.index, squares: [previous.to, move.to]);
    }
  }
}

/// The first pov capture that does not answer the opponent's last move decides:
/// the opponent had captured on that same square, and the pov capture was
/// already possible before the pov's previous move.
///
/// The search ends at that first candidate even when it fails (a quirk of the
/// original). Evidence: origin and destination of the capture.
Iterable<Evidence> detectIntermezzo(LineContext context) {
  final moves = context.moves;
  final opponentSide = context.pov.opposite;
  for (final move in context.povMoves.skip(1)) {
    if (!move.isCapture) continue;
    final opponent = moves[move.index - 1];
    final previous = moves[move.index - 2];
    final answersOpponent = previous.after.board
        .attacksTo(move.to, opponentSide)
        .has(opponent.from);
    if (answersOpponent || previous.to == move.to) continue;

    final beforePrevious = moves[move.index - 3];
    final holds = beforePrevious.to == move.to &&
        beforePrevious.isCapture &&
        beforePrevious.after.isLegal(
          NormalMove(from: move.from, to: move.to, promotion: move.promotion),
        );
    return holds
        ? [
            Evidence(moveIndex: move.index, squares: [move.from, move.to])
          ]
        : const [];
  }
  return const [];
}

/// A pov move to a square, and the opponent's king, queen or rook takes there.
/// Then a pov move attacks that square and either gives check (the king was
/// lured) or the pov move after that captures on it.
///
/// Evidence: the square the piece was lured to and the pov piece that attacks
/// it afterwards.
Iterable<Evidence> detectAttraction(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves) {
    final i = move.index;
    if (i + 2 >= moves.length) continue;
    final reply = moves[i + 1];
    if (reply.to != move.to) continue;

    final lured = reply.roleAfterMove;
    if (lured != Role.king && lured != Role.queen && lured != Role.rook) {
      continue;
    }
    final next = moves[i + 2];
    if (!next.after.board.attacksTo(reply.to, context.pov).has(next.to)) {
      continue;
    }
    final capturesLater = i + 4 < moves.length && moves[i + 4].to == reply.to;
    if (lured == Role.king || capturesLater) {
      yield Evidence(moveIndex: i, squares: [reply.to, next.to]);
    }
  }
}

/// A pov move (after the first) takes a piece that is worth no more than the
/// capturer, or promotes, on a square that an opponent piece guarded before
/// its last move and no longer guards. The previous pov move took nothing or
/// something cheap, and the opponent answered it by recapturing there or by
/// escaping its check.
///
/// Quirk of the original: it compares the value in points of the piece the
/// previous pov move captured with the piece type number of python-chess
/// (pawn 1 ... queen 5, king 6) of the piece that moved, see [_typeNumber].
/// Evidence: the square and the origin of the opponent's last move.
Iterable<Evidence> detectDeflection(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    final captured = move.before.board.pieceAt(move.to);
    if (captured == null && move.promotion == null) continue;
    if (captured != null &&
        pieceValues[captured.role]! > pieceValues[move.roleAfterMove]!) {
      continue;
    }

    final opponent = moves[move.index - 1];
    final previous = moves[move.index - 2];
    final previousCapture = previous.before.board.pieceAt(previous.to);
    final squareIsNew = move.to != opponent.to && move.to != previous.to;
    final previousWasCheapOrNone = previousCapture == null ||
        pieceValues[previousCapture.role]! <
            _typeNumber(previous.roleAfterMove);
    final opponentReplied = opponent.to == previous.to || previous.isCheck;
    if (!previousWasCheapOrNone || !squareIsNew || !opponentReplied) continue;

    final guarded = _attacksFrom(opponent.before.board, opponent.from);
    final guardedTheSquare = guarded.has(move.to) ||
        (move.promotion != null &&
            move.to.file == opponent.from.file &&
            guarded.has(move.from));
    final stillGuards =
        _attacksFrom(move.before.board, opponent.to).has(move.to);
    if (guardedTheSquare && !stillGuards) {
      yield Evidence(moveIndex: move.index, squares: [move.to, opponent.from]);
    }
  }
}

/// A pov move takes a hanging piece whose ray-piece defender had its line
/// blocked: by the opponent's own last move, or by the pov's previous move.
///
/// Of several defenders the one on the lowest square is looked at, and one on
/// a1 is ignored (quirks of the original, which pops a square set and tests
/// the square for truth). Evidence: the blocking square, the defender and the
/// captured square.
Iterable<Evidence> detectInterference(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    final board = move.before.board;
    final captured = board.pieceAt(move.to);
    if (captured == null || !isHanging(board, captured, move.to)) continue;

    final opponent = moves[move.index - 1];
    final previous = moves[move.index - 2];
    // Interference by an opponent piece, then by a pov piece (which may not
    // be the piece the opponent just moved there).
    final evidence = _blockedDefender(
            previous.after.board, captured, move.to, opponent.to) ??
        (move.to != opponent.to
            ? _blockedDefender(
                previous.before.board, captured, move.to, previous.to)
            : null);
    if (evidence != null)
      yield Evidence(moveIndex: move.index, squares: evidence);
  }
}

// The squares [blocker, defender, target] when the ray-piece defender of
// [captured] on [target], seen on [board], has [blocker] on its line.
List<Square>? _blockedDefender(
  Board board,
  Piece captured,
  Square target,
  Square blocker,
) {
  final defender = board.attacksTo(target, captured.color).first;
  if (defender == null || defender.value == 0) return null;
  final piece = board.pieceAt(defender);
  if (piece == null || !rayRoles.contains(piece.role)) return null;
  return between(target, defender).has(blocker)
      ? [blocker, defender, target]
      : null;
}

// The squares attacked by the piece on [square], or none if it is empty.
SquareSet _attacksFrom(Board board, Square square) {
  final piece = board.pieceAt(square);
  return piece == null
      ? SquareSet.empty
      : attacks(piece, square, board.occupied);
}

// The piece type number of python-chess: pawn 1 ... queen 5, king 6.
int _typeNumber(Role role) => switch (role) {
      Role.pawn => 1,
      Role.knight => 2,
      Role.bishop => 3,
      Role.rook => 4,
      Role.queen => 5,
      Role.king => 6,
    };
