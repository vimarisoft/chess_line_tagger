import '../core/line_context.dart';
import '../model/tag_result.dart';
import 'detector.dart';

/// The line ends in checkmate.
///
/// Like the original tagger, it does not check who gives the mate.
Iterable<Evidence> detectMate(LineContext context) => _mateEvidence(context);

/// Builds the detector of `mateIn<n>`.
///
/// The mate is in `moves.length ~/ 2` moves; five or more all count as
/// `mateIn5`.
Detector detectMateIn(int n) => (context) {
      final movesToMate = context.moves.length ~/ 2;
      final matches = n >= 5 ? movesToMate >= 5 : movesToMate == n;
      return matches ? _mateEvidence(context) : const [];
    };

// Key squares: the mated king and the pieces giving check.
Iterable<Evidence> _mateEvidence(LineContext context) {
  final position = context.finalPosition;
  if (!position.isCheckmate) return const [];
  final king = position.board.kingOf(position.turn);
  return [
    Evidence(squares: [if (king != null) king, ...position.checkers.squares]),
  ];
}
