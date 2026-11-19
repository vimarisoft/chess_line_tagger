import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../core/position_facts.dart';
import '../model/tag_result.dart';

// These detectors look at a pov capture, the opponent move before it and the
// pov move before that. They skip the first pov move, which has no such
// history, so `moves[i - 1]` and `moves[i - 2]` always exist.

/// The pov takes on the square the opponent just moved to, with a ray piece
/// that the opponent's previous piece had been standing in front of.
Iterable<Evidence> detectXRayAttack(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    if (!move.isCapture) continue;
    final opponentMove = moves[move.index - 1];
    if (opponentMove.to != move.to || opponentMove.roleAfterMove == Role.king) {
      continue;
    }
    if (moves[move.index - 2].to != opponentMove.to) continue;
    if (between(move.from, move.to).has(opponentMove.from)) {
      yield Evidence(
        moveIndex: move.index,
        squares: [move.from, move.to, opponentMove.from],
      );
    }
  }
}

/// A pov ray piece takes a piece that stood behind a more valuable piece the
/// opponent just moved away from the line, and that piece is in a bad spot.
Iterable<Evidence> detectSkewer(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    final capture = move.before.board.pieceAt(move.to);
    if (capture == null ||
        !rayRoles.contains(move.roleAfterMove) ||
        move.after.isCheckmate) {
      continue;
    }
    final opponentMove = moves[move.index - 1];
    if (opponentMove.to == move.to ||
        !between(move.from, move.to).has(opponentMove.from)) {
      continue;
    }
    if (pieceValues[opponentMove.roleAfterMove]! > pieceValues[capture.role]! &&
        isInBadSpot(move.before.board, move.to)) {
      yield Evidence(
        moveIndex: move.index,
        squares: [move.from, move.to, opponentMove.from],
      );
    }
  }
}

/// A pov move gives a discovered check, or a pov capture is opened up by the
/// previous pov move.
///
/// Discovered checks decide first. In the capture search, the first capture
/// on the square the opponent just moved to ends the search without a match,
/// as in the original tagger.
Iterable<Evidence> detectDiscoveredAttack(LineContext context) sync* {
  var foundCheck = false;
  for (final move in context.povMoves) {
    if (move.checkers.isNotEmpty && !move.checkers.has(move.to)) {
      foundCheck = true;
      yield Evidence(
        moveIndex: move.index,
        squares: move.checkers.squares.toList(),
      );
    }
  }
  if (foundCheck) return;

  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    if (!move.isCapture) continue;
    if (moves[move.index - 1].to == move.to) return;
    final previous = moves[move.index - 2];
    if (between(move.from, move.to).has(previous.from) &&
        move.to != previous.to &&
        move.from != previous.to &&
        !previous.isCastling) {
      yield Evidence(
        moveIndex: move.index,
        squares: [previous.from, move.from, move.to],
      );
      return;
    }
  }
}

/// A pov move takes a piece (not a pawn) that had no safe square to go to.
Iterable<Evidence> detectTrappedPiece(LineContext context) sync* {
  final moves = context.moves;
  for (final move in context.povMoves.skip(1)) {
    final captured = move.before.board.pieceAt(move.to);
    if (captured == null || captured.role == Role.pawn) continue;
    final opponentMove = moves[move.index - 1];
    // If the opponent just moved there, the trapped piece was where it came from.
    final square = opponentMove.to == move.to ? opponentMove.from : move.to;
    if (isTrapped(moves[move.index - 2].after, square)) {
      yield Evidence(moveIndex: move.index, squares: [square, move.to]);
    }
  }
}
