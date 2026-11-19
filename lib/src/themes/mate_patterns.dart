import 'package:dartchess/dartchess.dart';

import '../core/geometry.dart';
import '../core/line_context.dart';
import '../core/move_parsing.dart';
import '../model/tag_result.dart';

// The mate patterns look at the final checkmate. As in the original they
// assume the mated king is the opponent's and that the last move gave the mate.
// Evidence: the mated king and the pieces that make the pattern.

/// The mated king is on its back rank, boxed in by its own pieces, and a
/// piece on the back rank gives check.
Iterable<Evidence> detectBackRankMate(LineContext context) {
  final mate = _Mate.of(context);
  if (mate == null) return const [];
  final backRank = mate.pov == Side.white ? 7 : 0;
  if (mate.king.rank != backRank) return const [];

  final frontRank = mate.pov == Side.white ? backRank - 1 : backRank + 1;
  for (var df = -1; df <= 1; df++) {
    final file = mate.king.file.value + df;
    if (file < 0 || file > 7) continue;
    final square = Square.fromCoords(File(file), Rank(frontRank));
    final piece = mate.board.pieceAt(square);
    if (piece == null ||
        piece.color == mate.pov ||
        mate.board.attacksTo(square, mate.pov).isNotEmpty) {
      return const [];
    }
  }
  final onBackRank = mate.checkers.squares.where((s) => s.rank == backRank);
  return onBackRank.isEmpty
      ? const []
      : [
          mate.evidence([onBackRank.first])
        ];
}

/// A knight gives check and the king has no free square around it.
Iterable<Evidence> detectSmotheredMate(LineContext context) {
  final mate = _Mate.of(context);
  if (mate == null) return const [];
  for (final checker in mate.checkers.squares) {
    if (mate.board.roleAt(checker) != Role.knight) continue;
    final smothered = neighbors(mate.king).every((square) {
      final blocker = mate.board.pieceAt(square);
      return blocker != null && blocker.color != mate.pov;
    });
    return smothered
        ? [
            mate.evidence([checker])
          ]
        : const [];
  }
  return const [];
}

/// The king on the a or h file, not in a corner, is blocked by its own piece
/// next to it; a knight of the pov stands three files away on its rank, and a
/// rook or queen mates along the king's file.
Iterable<Evidence> detectAnastasiaMate(LineContext context) {
  final mate = _Mate.of(context);
  if (mate == null) return const [];
  final king = mate.king;
  final last = mate.last;
  if ((king.file != 0 && king.file != 7) ||
      king.rank == 0 ||
      king.rank == 7 ||
      last.to.file != king.file ||
      !{Role.queen, Role.rook}.contains(last.roleAfterMove)) {
    return const [];
  }
  // Direction from the king towards the center of the board.
  final step = king.file == 0 ? 1 : -1;
  Square onRank(int stepsAway) =>
      Square.fromCoords(File(king.file.value + stepsAway * step), king.rank);

  final blocker = mate.board.pieceAt(onRank(1));
  final knight = mate.board.pieceAt(onRank(3));
  final matches = blocker != null &&
      blocker.color != mate.pov &&
      knight != null &&
      knight.color == mate.pov &&
      knight.role == Role.knight;
  return matches
      ? [
          mate.evidence([last.to, onRank(3)])
        ]
      : const [];
}

/// A rook mates next to the king, defended by a knight that is also next to
/// the king and is itself defended by a pawn.
Iterable<Evidence> detectHookMate(LineContext context) sync* {
  final mate = _Mate.of(context);
  if (mate == null) return;
  final last = mate.last;
  if (last.roleAfterMove != Role.rook ||
      squareDistance(last.to, mate.king) != 1) {
    return;
  }
  for (final knight in mate.board.attacksTo(last.to, mate.pov).squares) {
    if (mate.board.roleAt(knight) != Role.knight ||
        squareDistance(knight, mate.king) != 1) {
      continue;
    }
    for (final pawn in mate.board.attacksTo(knight, mate.pov).squares) {
      if (mate.board.roleAt(pawn) == Role.pawn) {
        yield mate.evidence([last.to, knight, pawn]);
        return;
      }
    }
  }
}

/// A rook mates next to a king in a corner, defended by a knight two files
/// and two ranks away from the king.
Iterable<Evidence> detectArabianMate(LineContext context) sync* {
  final mate = _Mate.of(context);
  if (mate == null) return;
  final king = mate.king;
  final last = mate.last;
  final inCorner =
      (king.file == 0 || king.file == 7) && (king.rank == 0 || king.rank == 7);
  if (!inCorner ||
      last.roleAfterMove != Role.rook ||
      squareDistance(last.to, king) != 1) {
    return;
  }
  for (final knight in mate.board.attacksTo(last.to, mate.pov).squares) {
    if (mate.board.roleAt(knight) == Role.knight &&
        (knight.rank - king.rank).abs() == 2 &&
        (knight.file - king.file).abs() == 2) {
      yield mate.evidence([last.to, knight]);
      return;
    }
  }
}

/// Two bishops cover all the squares around the king, from opposite sides.
Iterable<Evidence> detectBodenMate(LineContext context) =>
    _bishopMate(context, boden: true);

/// Two bishops cover all the squares around the king, from the same side.
Iterable<Evidence> detectDoubleBishopMate(LineContext context) =>
    _bishopMate(context, boden: false);

// Only bishops attack the king's square and its neighbors. Of the pov
// bishops, the two on the lowest squares decide whether they stand on
// opposite sides of the king's file (Boden) or not (double bishop).
Iterable<Evidence> _bishopMate(LineContext context, {required bool boden}) {
  final mate = _Mate.of(context);
  if (mate == null) return const [];
  final bishops =
      mate.board.piecesOf(mate.pov, Role.bishop).squares.take(2).toList();
  if (bishops.length < 2) return const [];

  for (final square in [mate.king, ...neighbors(mate.king)]) {
    final onlyBishops = mate.board
        .attacksTo(square, mate.pov)
        .squares
        .every((s) => mate.board.roleAt(s) == Role.bishop);
    if (!onlyBishops) return const [];
  }
  final onOppositeSides =
      (bishops[0].file < mate.king.file) == (bishops[1].file > mate.king.file);
  return onOppositeSides == boden ? [mate.evidence(bishops)] : const [];
}

/// A queen mates diagonally next to a king that is away from the edges, and
/// every other square around the king is covered by the queen alone or by
/// nobody.
Iterable<Evidence> detectDovetailMate(LineContext context) {
  final mate = _Mate.of(context);
  if (mate == null) return const [];
  final king = mate.king;
  final queen = mate.last.to;
  if (king.file == 0 ||
      king.file == 7 ||
      king.rank == 0 ||
      king.rank == 7 ||
      mate.last.roleAfterMove != Role.queen ||
      queen.file == king.file ||
      queen.rank == king.rank ||
      squareDistance(queen, king) > 1) {
    return const [];
  }
  for (final square in neighbors(king)) {
    if (square == queen) continue;
    final attackers = mate.board.attacksTo(square, mate.pov).squares.toList();
    final queenAlone = attackers.length == 1 && attackers.single == queen;
    if (queenAlone
        ? mate.board.pieceAt(square) != null
        : attackers.isNotEmpty) {
      return const [];
    }
  }
  return [
    mate.evidence([queen])
  ];
}

/// The final checkmate seen by a pattern detector.
final class _Mate {
  _Mate._(this.board, this.king, this.pov, this.last, this.checkers);

  /// Null unless the line ends in checkmate of the opponent's king.
  static _Mate? of(LineContext context) {
    final position = context.finalPosition;
    final king = position.board.kingOf(context.pov.opposite);
    if (!position.isCheckmate || king == null) return null;
    return _Mate._(
      position.board,
      king,
      context.pov,
      context.moves.last,
      position.checkers,
    );
  }

  final Board board;
  final Square king;
  final Side pov;
  final LineMove last;
  final SquareSet checkers;

  /// The mated king followed by [squares].
  Evidence evidence(Iterable<Square> squares) =>
      Evidence(squares: [king, ...squares]);
}
