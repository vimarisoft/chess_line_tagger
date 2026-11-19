import 'puzzle_theme.dart';

/// Sets of themes that never appear together in one result.
///
/// Mirrors the if/elif chains of the original tagger. When several themes of
/// a set match, the one that is evaluated first wins.
const List<Set<PuzzleTheme>> themeExclusions = [
  // Outcome: a mate hides the evaluation-based goals.
  {
    PuzzleTheme.mate,
    PuzzleTheme.crushing,
    PuzzleTheme.advantage,
    PuzzleTheme.equality,
  },
  // Mate length.
  {
    PuzzleTheme.mateIn1,
    PuzzleTheme.mateIn2,
    PuzzleTheme.mateIn3,
    PuzzleTheme.mateIn4,
    PuzzleTheme.mateIn5,
  },
  // Mate patterns.
  {
    PuzzleTheme.smotheredMate,
    PuzzleTheme.backRankMate,
    PuzzleTheme.anastasiaMate,
    PuzzleTheme.hookMate,
    PuzzleTheme.arabianMate,
    PuzzleTheme.bodenMate,
    PuzzleTheme.doubleBishopMate,
    PuzzleTheme.dovetailMate,
  },
  // Endgame types.
  {
    PuzzleTheme.pawnEndgame,
    PuzzleTheme.queenEndgame,
    PuzzleTheme.rookEndgame,
    PuzzleTheme.bishopEndgame,
    PuzzleTheme.knightEndgame,
    PuzzleTheme.queenRookEndgame,
  },
  // Line length.
  {
    PuzzleTheme.oneMove,
    PuzzleTheme.short,
    PuzzleTheme.long,
    PuzzleTheme.veryLong,
  },
  // Side attacks.
  {PuzzleTheme.kingsideAttack, PuzzleTheme.queensideAttack},
  // Side attacks are skipped after a back rank mate or a fork.
  {PuzzleTheme.backRankMate, PuzzleTheme.kingsideAttack},
  {PuzzleTheme.backRankMate, PuzzleTheme.queensideAttack},
  {PuzzleTheme.fork, PuzzleTheme.kingsideAttack},
  {PuzzleTheme.fork, PuzzleTheme.queensideAttack},
];

/// Themes that are always emitted together with another theme.
const Map<PuzzleTheme, Set<PuzzleTheme>> themeImplications = {
  PuzzleTheme.mateIn1: {PuzzleTheme.mate},
  PuzzleTheme.mateIn2: {PuzzleTheme.mate},
  PuzzleTheme.mateIn3: {PuzzleTheme.mate},
  PuzzleTheme.mateIn4: {PuzzleTheme.mate},
  PuzzleTheme.mateIn5: {PuzzleTheme.mate},
  PuzzleTheme.smotheredMate: {PuzzleTheme.mate},
  PuzzleTheme.backRankMate: {PuzzleTheme.mate},
  PuzzleTheme.anastasiaMate: {PuzzleTheme.mate},
  PuzzleTheme.hookMate: {PuzzleTheme.mate},
  PuzzleTheme.arabianMate: {PuzzleTheme.mate},
  PuzzleTheme.bodenMate: {PuzzleTheme.mate},
  PuzzleTheme.doubleBishopMate: {PuzzleTheme.mate},
  PuzzleTheme.dovetailMate: {PuzzleTheme.mate},
  PuzzleTheme.underPromotion: {PuzzleTheme.promotion},
};

/// Whether [a] and [b] may not appear together in one result.
bool areExclusive(PuzzleTheme a, PuzzleTheme b) {
  if (a == b) return false;
  return themeExclusions.any((set) => set.contains(a) && set.contains(b));
}
