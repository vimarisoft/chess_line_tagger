import 'package:dartchess/dartchess.dart';

import '../core/line_context.dart';
import '../model/tag_result.dart';
import 'detector.dart';

// Endgame themes look at the positions after the first two moves of the line.
// Evidence: none; they describe the whole line.

/// Builds the detector of the endgame with only kings, pawns and [role]
/// pieces. Both positions need at least one piece of that role, on either side.
Detector detectPieceEndgame(Role role) => (context) => _bothPositions(
      context,
      (board) =>
          board.pieces.any((entry) => entry.$2.role == role) &&
          board.pieces.every(
            (entry) =>
                const {Role.king, Role.pawn}.contains(entry.$2.role) ||
                entry.$2.role == role,
          ),
    );

/// Exactly one queen, at least one rook, and no other pieces than kings and
/// pawns.
Iterable<Evidence> detectQueenRookEndgame(LineContext context) =>
    _bothPositions(context, (board) {
      final roles = [for (final (_, piece) in board.pieces) piece.role];
      return roles.where((r) => r == Role.queen).length == 1 &&
          roles.contains(Role.rook) &&
          roles.every(
            (r) =>
                const {Role.queen, Role.rook, Role.pawn, Role.king}.contains(r),
          );
    });

// Holds when [test] is true after move 0 and after move 1.
Iterable<Evidence> _bothPositions(
  LineContext context,
  bool Function(Board board) test,
) =>
    test(context.moves[0].after.board) && test(context.moves[1].after.board)
        ? const [Evidence()]
        : const [];
