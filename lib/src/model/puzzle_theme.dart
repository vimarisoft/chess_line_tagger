/// Theme groups, as listed on lichess.org/training/themes.
///
/// `mate` and the `mateInN` themes belong to [mates]; Lichess also lists
/// `mate` under goals.
enum ThemeGroup {
  /// Endgame types.
  phases,

  /// Basic tactical motifs.
  motifs,

  /// Advanced tactical motifs.
  advanced,

  /// `mate` and `mateIn1` ... `mateIn5`.
  mates,

  /// Named mate patterns.
  mateThemes,

  /// Castling, en passant and promotions.
  specialMoves,

  /// Expected outcome of the line.
  goals,

  /// Length of the line.
  lengths,
}

/// How much of the line a theme looks at.
enum ThemeLevel {
  /// A property of a single position.
  position,

  /// A property of a single move.
  move,

  /// A tactic that spans several moves of the line.
  sequence,

  /// How the line ends.
  result,

  /// A summary of the whole line, such as its length.
  descriptor,
}

/// A Lichess puzzle theme that the lichess-puzzler tagger can emit.
///
/// Enum names are the exact Lichess theme keys.
enum PuzzleTheme {
  advancedPawn(ThemeGroup.motifs, ThemeLevel.move),
  advantage(ThemeGroup.goals, ThemeLevel.result),
  anastasiaMate(ThemeGroup.mateThemes, ThemeLevel.result),
  arabianMate(ThemeGroup.mateThemes, ThemeLevel.result),
  attackingF2F7(ThemeGroup.motifs, ThemeLevel.move),
  attraction(ThemeGroup.advanced, ThemeLevel.sequence),
  backRankMate(ThemeGroup.mateThemes, ThemeLevel.result),
  bishopEndgame(ThemeGroup.phases, ThemeLevel.position),
  bodenMate(ThemeGroup.mateThemes, ThemeLevel.result),
  capturingDefender(ThemeGroup.motifs, ThemeLevel.sequence),
  castling(ThemeGroup.specialMoves, ThemeLevel.move),
  clearance(ThemeGroup.advanced, ThemeLevel.sequence),
  collinearMove(ThemeGroup.advanced, ThemeLevel.move),
  crushing(ThemeGroup.goals, ThemeLevel.result),
  defensiveMove(ThemeGroup.advanced, ThemeLevel.move),
  deflection(ThemeGroup.advanced, ThemeLevel.sequence),
  discoveredAttack(ThemeGroup.motifs, ThemeLevel.sequence),
  doubleBishopMate(ThemeGroup.mateThemes, ThemeLevel.result),
  doubleCheck(ThemeGroup.motifs, ThemeLevel.move),
  dovetailMate(ThemeGroup.mateThemes, ThemeLevel.result),
  enPassant(ThemeGroup.specialMoves, ThemeLevel.move),
  equality(ThemeGroup.goals, ThemeLevel.result),
  exposedKing(ThemeGroup.motifs, ThemeLevel.position),
  fork(ThemeGroup.motifs, ThemeLevel.move),
  hangingPiece(ThemeGroup.motifs, ThemeLevel.sequence),
  hookMate(ThemeGroup.mateThemes, ThemeLevel.result),
  interference(ThemeGroup.advanced, ThemeLevel.sequence),
  intermezzo(ThemeGroup.advanced, ThemeLevel.sequence),
  kingsideAttack(ThemeGroup.motifs, ThemeLevel.sequence),
  knightEndgame(ThemeGroup.phases, ThemeLevel.position),
  long(ThemeGroup.lengths, ThemeLevel.descriptor),
  mate(ThemeGroup.mates, ThemeLevel.result),
  mateIn1(ThemeGroup.mates, ThemeLevel.result),
  mateIn2(ThemeGroup.mates, ThemeLevel.result),
  mateIn3(ThemeGroup.mates, ThemeLevel.result),
  mateIn4(ThemeGroup.mates, ThemeLevel.result),
  mateIn5(ThemeGroup.mates, ThemeLevel.result),
  oneMove(ThemeGroup.lengths, ThemeLevel.descriptor),
  pawnEndgame(ThemeGroup.phases, ThemeLevel.position),
  pin(ThemeGroup.motifs, ThemeLevel.position),
  promotion(ThemeGroup.specialMoves, ThemeLevel.move),
  queenEndgame(ThemeGroup.phases, ThemeLevel.position),
  queenRookEndgame(ThemeGroup.phases, ThemeLevel.position),
  queensideAttack(ThemeGroup.motifs, ThemeLevel.sequence),
  quietMove(ThemeGroup.advanced, ThemeLevel.move),
  rookEndgame(ThemeGroup.phases, ThemeLevel.position),
  sacrifice(ThemeGroup.motifs, ThemeLevel.sequence),
  short(ThemeGroup.lengths, ThemeLevel.descriptor),
  skewer(ThemeGroup.motifs, ThemeLevel.sequence),
  smotheredMate(ThemeGroup.mateThemes, ThemeLevel.result),
  trappedPiece(ThemeGroup.motifs, ThemeLevel.sequence),
  underPromotion(ThemeGroup.specialMoves, ThemeLevel.move),
  veryLong(ThemeGroup.lengths, ThemeLevel.descriptor),
  xRayAttack(ThemeGroup.advanced, ThemeLevel.sequence),
  zugzwang(ThemeGroup.advanced, ThemeLevel.position);

  const PuzzleTheme(this.group, this.level);

  /// The Lichess group of this theme.
  final ThemeGroup group;

  /// How much of the line this theme looks at.
  final ThemeLevel level;

  static final Map<String, PuzzleTheme> _byName = {
    for (final theme in values) theme.name: theme,
  };

  /// Returns the theme with the given Lichess key, or `null` if unknown.
  static PuzzleTheme? fromName(String name) => _byName[name];
}
