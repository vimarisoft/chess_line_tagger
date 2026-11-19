import 'package:dartchess/dartchess.dart';
import 'package:meta/meta.dart';

/// An engine evaluation from White's point of view.
@immutable
final class Evaluation {
  /// A score in centipawns; positive favors White.
  const Evaluation.cp(int centipawns)
      : cp = centipawns,
        mate = null;

  /// A forced mate in [movesToMate] moves; positive means White mates,
  /// negative means Black mates. Must not be zero.
  const Evaluation.mate(int movesToMate)
      : cp = null,
        mate = movesToMate,
        assert(movesToMate != 0, 'movesToMate must not be zero');

  /// Score in centipawns, or `null` for a mate score.
  final int? cp;

  /// Moves to mate, or `null` for a centipawn score.
  final int? mate;

  /// Centipawn value used for a mate score.
  static const int mateCentipawns = 100000;

  /// The score in centipawns from the point of view of [side].
  ///
  /// A mate counts as [mateCentipawns].
  int centipawnsFor(Side side) {
    final mateMoves = mate;
    final white = mateMoves == null
        ? cp!
        : (mateMoves > 0 ? mateCentipawns : -mateCentipawns);
    return side == Side.white ? white : -white;
  }

  @override
  bool operator ==(Object other) =>
      other is Evaluation && other.cp == cp && other.mate == mate;

  @override
  int get hashCode => Object.hash(cp, mate);

  @override
  String toString() =>
      mate == null ? 'Evaluation.cp($cp)' : 'Evaluation.mate($mate)';
}
