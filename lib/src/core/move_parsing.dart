import 'package:dartchess/dartchess.dart';

import '../model/tactical_line.dart';
import '../model/tag_result.dart';

/// A move of a line, with the positions around it.
///
/// Squares follow python-chess for standard chess: for castling, [to] is the
/// king's destination (`g1`), not the rook square.
final class LineMove {
  /// Creates a line move; use [buildLineMove] to derive one from a position.
  const LineMove({
    required this.index,
    required this.before,
    required this.after,
    required this.from,
    required this.to,
    required this.role,
    required this.isCastling,
    required this.isEnPassant,
    this.promotion,
    this.captured,
  });

  /// Index of the move in the line.
  final int index;

  /// Position before the move.
  final Position before;

  /// Position after the move.
  final Position after;

  /// Origin square.
  final Square from;

  /// Destination square (the king's destination when castling).
  final Square to;

  /// Role of the piece that moved, before any promotion.
  final Role role;

  /// Promotion role, if any.
  final Role? promotion;

  /// The captured piece, including the pawn taken en passant.
  final Piece? captured;

  /// Whether the move is castling.
  final bool isCastling;

  /// Whether the move is an en passant capture.
  final bool isEnPassant;

  /// The side that played the move.
  Side get side => before.turn;

  /// Role of the piece standing on [to] after the move.
  Role get roleAfterMove => promotion ?? role;

  /// Whether the move captures a piece.
  bool get isCapture => captured != null;

  /// Whether the move gives check.
  bool get isCheck => after.isCheck;

  /// The pieces giving check after the move.
  SquareSet get checkers => after.checkers;

  /// The move in standard UCI notation.
  String get uci => '${from.name}${to.name}${promotion?.letter ?? ''}';
}

/// The outcome of [resolveMove].
sealed class MoveResolution {
  const MoveResolution();
}

/// A legal move of the position.
final class ResolvedMove extends MoveResolution {
  /// Wraps the legal [move].
  const ResolvedMove(this.move);

  /// The legal move.
  final NormalMove move;
}

/// A move that could not be resolved.
final class FailedMove extends MoveResolution {
  /// Wraps the failure [kind].
  const FailedMove(this.kind);

  /// Why the move failed.
  final LineErrorKind kind;
}

final RegExp _uciPattern = RegExp(r'^[a-h][1-8][a-h][1-8][qrbn]?$');

/// Resolves [text] to a legal move of [position]. Never throws.
MoveResolution resolveMove(
  Position position,
  String text,
  MoveNotation notation,
) {
  final failure = switch (notation) {
    MoveNotation.uci => LineErrorKind.illegalMove,
    MoveNotation.san => LineErrorKind.unresolvedSan,
  };

  final Move? move;
  switch (notation) {
    case MoveNotation.uci:
      if (!_uciPattern.hasMatch(text)) {
        return const FailedMove(LineErrorKind.invalidNotation);
      }
      final uciMove = NormalMove.fromUci(text);
      move = position.isLegal(uciMove) ? uciMove : null;
    case MoveNotation.san:
      try {
        move = position.parseSan(text.trim());
      } on RangeError {
        // parseSan indexes into the string without checking its length.
        return const FailedMove(LineErrorKind.unresolvedSan);
      }
  }

  // isLegal accepts a pawn move to the last rank without a promotion piece.
  if (move is! NormalMove || _missesPromotion(position, move)) {
    return FailedMove(failure);
  }
  return ResolvedMove(move);
}

bool _missesPromotion(Position position, NormalMove move) =>
    move.promotion == null &&
    position.board.pawns.has(move.from) &&
    SquareSet.backranks.has(move.to);

/// Plays the legal [move] on [before] and describes it.
LineMove buildLineMove(int index, Position before, NormalMove move) {
  final board = before.board;
  final side = before.turn;
  final piece = board.pieceAt(move.from)!;

  // A king moving two files, or onto its own rook, is castling.
  final isCastling = piece.role == Role.king &&
      ((move.to.file - move.from.file).abs() == 2 ||
          board.bySide(side).has(move.to));
  final isEnPassant = piece.role == Role.pawn &&
      move.from.file != move.to.file &&
      board.pieceAt(move.to) == null;

  final Square to;
  final Piece? captured;
  if (isCastling) {
    final castlingSide =
        move.to > move.from ? CastlingSide.king : CastlingSide.queen;
    to = kingCastlesTo(side, castlingSide);
    captured = null;
  } else {
    to = move.to;
    captured = isEnPassant
        ? Piece(color: side.opposite, role: Role.pawn)
        : board.pieceAt(move.to);
  }

  return LineMove(
    index: index,
    before: before,
    after: before.playUnchecked(move),
    from: move.from,
    to: to,
    role: piece.role,
    promotion: move.promotion,
    captured: captured,
    isCastling: isCastling,
    isEnPassant: isEnPassant,
  );
}
