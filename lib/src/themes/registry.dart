import 'package:dartchess/dartchess.dart' show Role;

import '../model/puzzle_theme.dart';
import 'capture_tactics.dart';
import 'capturing_defender.dart';
import 'detector.dart';
import 'endgame.dart';
import 'exposed_king.dart';
import 'fork.dart';
import 'hanging_piece.dart';
import 'mate.dart';
import 'mate_patterns.dart';
import 'move_features.dart';
import 'move_quality.dart';
import 'outcome.dart';
import 'pin.dart';
import 'sacrifice.dart';
import 'sequence_tactics.dart';
import 'side_attack.dart';
import 'zugzwang.dart';

/// The detectors, in evaluation order.
///
/// The order follows the original tagger and matters: when two themes are
/// exclusive (see `themeExclusions`), the one listed first wins.
final Map<PuzzleTheme, Detector> detectors = {
  PuzzleTheme.mateIn1: detectMateIn(1),
  PuzzleTheme.mateIn2: detectMateIn(2),
  PuzzleTheme.mateIn3: detectMateIn(3),
  PuzzleTheme.mateIn4: detectMateIn(4),
  PuzzleTheme.mateIn5: detectMateIn(5),
  PuzzleTheme.mate: detectMate,
  PuzzleTheme.smotheredMate: detectSmotheredMate,
  PuzzleTheme.backRankMate: detectBackRankMate,
  PuzzleTheme.anastasiaMate: detectAnastasiaMate,
  PuzzleTheme.hookMate: detectHookMate,
  PuzzleTheme.arabianMate: detectArabianMate,
  PuzzleTheme.bodenMate: detectBodenMate,
  PuzzleTheme.doubleBishopMate: detectDoubleBishopMate,
  PuzzleTheme.dovetailMate: detectDovetailMate,
  PuzzleTheme.crushing: detectCrushing,
  PuzzleTheme.advantage: detectAdvantage,
  PuzzleTheme.equality: detectEquality,
  PuzzleTheme.attraction: detectAttraction,
  PuzzleTheme.deflection: detectDeflection,
  PuzzleTheme.advancedPawn: detectAdvancedPawn,
  PuzzleTheme.doubleCheck: detectDoubleCheck,
  PuzzleTheme.quietMove: detectQuietMove,
  PuzzleTheme.defensiveMove: detectDefensiveMove,
  PuzzleTheme.sacrifice: detectSacrifice,
  PuzzleTheme.xRayAttack: detectXRayAttack,
  PuzzleTheme.fork: detectFork,
  PuzzleTheme.hangingPiece: detectHangingPiece,
  PuzzleTheme.trappedPiece: detectTrappedPiece,
  PuzzleTheme.discoveredAttack: detectDiscoveredAttack,
  PuzzleTheme.exposedKing: detectExposedKing,
  PuzzleTheme.skewer: detectSkewer,
  PuzzleTheme.collinearMove: detectCollinearMove,
  PuzzleTheme.interference: detectInterference,
  PuzzleTheme.intermezzo: detectIntermezzo,
  PuzzleTheme.pin: detectPin,
  PuzzleTheme.attackingF2F7: detectAttackingF2F7,
  PuzzleTheme.clearance: detectClearance,
  PuzzleTheme.enPassant: detectEnPassant,
  PuzzleTheme.castling: detectCastling,
  PuzzleTheme.promotion: detectPromotion,
  PuzzleTheme.underPromotion: detectUnderPromotion,
  PuzzleTheme.capturingDefender: detectCapturingDefender,
  PuzzleTheme.pawnEndgame: detectPieceEndgame(Role.pawn),
  PuzzleTheme.queenEndgame: detectPieceEndgame(Role.queen),
  PuzzleTheme.rookEndgame: detectPieceEndgame(Role.rook),
  PuzzleTheme.bishopEndgame: detectPieceEndgame(Role.bishop),
  PuzzleTheme.knightEndgame: detectPieceEndgame(Role.knight),
  PuzzleTheme.queenRookEndgame: detectQueenRookEndgame,
  PuzzleTheme.kingsideAttack: detectKingsideAttack,
  PuzzleTheme.queensideAttack: detectQueensideAttack,
  PuzzleTheme.zugzwang: detectZugzwang,
  PuzzleTheme.oneMove: detectOneMove,
  PuzzleTheme.short: detectShort,
  PuzzleTheme.long: detectLong,
  PuzzleTheme.veryLong: detectVeryLong,
};
