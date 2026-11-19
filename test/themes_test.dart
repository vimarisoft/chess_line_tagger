import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:dartchess/dartchess.dart';
import 'package:test/test.dart';

const initialFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

TagResult tag(
  String fen,
  String line, {
  Evaluation? evaluation,
}) =>
    tagLine(TacticalLine.uci(
      fen,
      line.split(' '),
      finalEvaluation: evaluation,
    ));

List<Square> squaresOf(TagResult result, PuzzleTheme theme) =>
    result.themes[theme]!.single.squares;

void main() {
  group('move themes', () {
    test('enPassant', () {
      final r = tag('4k3/3p4/8/4P3/8/8/8/4K3 b - - 0 1', 'd7d5 e5d6');
      expect(r.has(PuzzleTheme.enPassant), isTrue);
      expect(r.themes[PuzzleTheme.enPassant]!.single.moveIndex, 1);
      expect(squaresOf(r, PuzzleTheme.enPassant), [Square.d6]);
    });

    test('castling by the pov', () {
      final r = tag(initialFen, 'e2e4 e7e5 g1f3 g8f6 f1e2 f8e7 a2a3 e8g8');
      expect(r.has(PuzzleTheme.castling), isTrue);
      expect(r.themes[PuzzleTheme.castling]!.single.moveIndex, 7);
      expect(squaresOf(r, PuzzleTheme.castling), [Square.g8]);
    });

    test('castling by the opponent alone does not count', () {
      final r = tag(initialFen, 'e2e4 e7e5 g1f3 g8f6 f1e2 f8e7 e1g1 e8g8');
      expect(r.has(PuzzleTheme.castling), isTrue);
      final onlyOpponent =
          tag(initialFen, 'e2e4 e7e5 g1f3 g8f6 f1e2 f8e7 e1g1 b8c6');
      expect(onlyOpponent.has(PuzzleTheme.castling), isFalse);
    });

    test('promotion and underPromotion', () {
      const fen = '8/P5k1/8/8/8/8/8/K7 b - - 0 1';
      final queen = tag(fen, 'g7g6 a7a8q');
      expect(queen.has(PuzzleTheme.promotion), isTrue);
      expect(queen.has(PuzzleTheme.underPromotion), isFalse);
      final knight = tag(fen, 'g7g6 a7a8n');
      expect(knight.has(PuzzleTheme.promotion), isTrue);
      expect(knight.has(PuzzleTheme.underPromotion), isTrue);
    });

    test('advancedPawn needs the 7th rank or promotion', () {
      const fen = '7k/8/P7/8/8/8/8/K7 b - - 0 1';
      final r = tag(fen, 'h8g8 a6a7');
      expect(squaresOf(r, PuzzleTheme.advancedPawn), [Square.a7]);
      expect(
          tag('7k/8/8/P7/8/8/8/K7 b - - 0 1', 'h8g8 a5a6')
              .has(PuzzleTheme.advancedPawn),
          isFalse);
    });

    test('doubleCheck lists both checkers', () {
      final r = tag('4k3/p7/8/8/4N3/8/8/K3R3 b - - 0 1', 'a7a6 e4f6');
      expect(squaresOf(r, PuzzleTheme.doubleCheck).toSet(),
          {Square.f6, Square.e1});
    });

    test('attackingF2F7', () {
      final r = tag(
          'rnbqkbnr/pppp1ppp/8/4p3/2B5/8/PPPP1PPP/RNBQK1NR b KQkq - 0 1',
          'g8f6 c4f7');
      expect(squaresOf(r, PuzzleTheme.attackingF2F7), [Square.f7, Square.e8]);
    });
  });

  group('tactics', () {
    test('fork', () {
      final r = tag('r3k3/p7/8/1N6/8/8/8/K7 b - - 0 1', 'a7a5 b5c7 e8d8 c7a8');
      final evidence = r.themes[PuzzleTheme.fork]!.single;
      expect(evidence.moveIndex, 1);
      expect(evidence.squares.toSet(), {Square.c7, Square.e8, Square.a8});
    });

    test('a fork on the last pov move is ignored', () {
      final r = tag('r3k3/p7/8/1N6/8/8/8/K7 b - - 0 1', 'a7a5 b5c7');
      expect(r.has(PuzzleTheme.fork), isFalse);
    });

    test('hangingPiece', () {
      final r = tag('4k3/8/8/8/8/3q4/8/3RK3 b - - 0 1', 'd3d2 d1d2');
      expect(r.themes[PuzzleTheme.hangingPiece]!.single.moveIndex, 1);
      expect(squaresOf(r, PuzzleTheme.hangingPiece), [Square.d2]);
    });
  });

  group('pins', () {
    test('a pinned knight cannot take the queen it attacks', () {
      final r = tag('4k3/p2n4/8/2Q5/B7/8/8/4K3 b - - 0 1', 'a7a6 a4b5');
      final evidence = r.themes[PuzzleTheme.pin]!.single;
      expect(evidence.moveIndex, 1);
      expect(evidence.squares, [Square.d7, Square.c5]);
    });

    test('no pin without a pinned piece', () {
      final r = tag('4k3/p2n4/8/2Q5/B7/8/8/4K3 b - - 0 1', 'a7a6 a4d1');
      expect(r.has(PuzzleTheme.pin), isFalse);
    });
  });

  group('capturingDefender', () {
    test('the pov first takes the piece that defended the final target', () {
      final r = tag('3rk3/1RRn4/3r1p2/3pp3/8/2P1B3/5KP1/8 b - - 3 33',
          'd8b8 c7d7 d6d7 b7b8');
      final evidence = r.themes[PuzzleTheme.capturingDefender]!.single;
      expect(evidence.moveIndex, 3);
      // The captured knight on d7 defended b8.
      expect(evidence.squares, [Square.d7, Square.b8]);
    });

    test('a mate also counts, not only taking a loose piece', () {
      final r = tag('3qr1k1/R4pbp/2p3p1/1p1p4/1P3Q2/2P1P3/3B2P1/7K b - - 0 33',
          'e8e7 a7e7 g7h8 f4f7');
      final evidence = r.themes[PuzzleTheme.capturingDefender]!.single;
      expect(evidence.squares, [Square.e7, Square.f7]);
    });

    test('a king taking the loose piece does not count', () {
      final r = tag('6k1/8/8/r2n4/2K5/8/8/R7 b - - 0 1', 'g8h8 a1a5 h8g8 c4d5');
      expect(r.has(PuzzleTheme.capturingDefender), isFalse);
    });

    test('is skipped when the previous pov move gave check', () {
      final r = tag(
          '4r3/R1p2k2/3p1pp1/2r2p1p/1pN2Pn1/1P2PKP1/2P3P1/4R3 b - - 3 39',
          'f7g7 a7c7 e8e7 c4d6');
      expect(r.has(PuzzleTheme.capturingDefender), isFalse);
    });

    test('is skipped when the pov was in check before the previous move', () {
      final r = tag(
          '8/5rpk/7p/8/3Q4/B4NKP/R2n2P1/5q2 b - - 3 42', 'f1f2 d4f2 h7h8 a2d2');
      expect(r.has(PuzzleTheme.capturingDefender), isFalse);
    });

    test('needs a previous pov move, so a two-move line has none', () {
      final r =
          tag('3rk3/1RRn4/3r1p2/3pp3/8/2P1B3/5KP1/8 b - - 3 33', 'd8b8 c7d7');
      expect(r.has(PuzzleTheme.capturingDefender), isFalse);
    });
  });

  group('side attacks', () {
    // White king on b1: the black queen takes a2 with check, then is taken.
    const line = 'e2d3 a5a2 c3a2';
    const base = 'r1b2rk1/pp3ppp/2n1pn2/q1bp4/8/2N1PN2/PPQ1BPPP/';

    test('queensideAttack scores checks and captures near the corner', () {
      final r = tag('${base}1K1R3R w - - 0 1', line);
      expect(r.has(PuzzleTheme.queensideAttack), isTrue);
      expect(r.has(PuzzleTheme.kingsideAttack), isFalse);
      expect(squaresOf(r, PuzzleTheme.queensideAttack), [Square.b1]);
    });

    test('a king on a1 is rejected, as in the original', () {
      final r = tag('${base}K2R3R w - - 0 1', line);
      expect(r.has(PuzzleTheme.queensideAttack), isFalse);
    });

    test('endgames and lines without check are not side attacks', () {
      final r = tag('${base}1K1R3R w - - 0 1', 'e2d3 a5a3 b2a3');
      expect(r.has(PuzzleTheme.queensideAttack), isFalse);
      final endgame = tag('6k1/5ppp/8/q7/8/8/2PP4/1K6 w - - 0 1', 'd2d3 a5e1');
      expect(endgame.has(PuzzleTheme.queensideAttack), isFalse);
    });
  });

  // Lines where the original cook.py does not emit the theme. Each one fails if
  // a guard of the detector is removed, so they pin down the quirks.
  group('themes absent in the original', () {
    for (final (theme, reason, fen, line) in [
      (
        PuzzleTheme.quietMove,
        'the last move is never quiet',
        '2r2rk1/3bbpp1/p2p1n1p/1p1Pp3/4P3/5QNP/PPq2PPN/R1B1R1K1 w - - 6 19',
        'e1d1 f6e8'
      ),
      (
        PuzzleTheme.quietMove,
        'a king move is not quiet',
        '1R6/1P4p1/8/6k1/4K3/1r4pP/8/8 w - - 0 39',
        'b8h8 g5g6 h8a8'
      ),
      (
        PuzzleTheme.quietMove,
        'escaping a check is not quiet',
        '2k1r2r/ppp1b1pp/8/8/4R3/1P1Q1N2/qP3PPP/2KR4 b - - 0 19',
        'e7g5 d1d2 a2b1'
      ),
      (
        PuzzleTheme.quietMove,
        'a black pawn on the 3rd rank is advanced',
        '8/8/8/2n1p1p1/1k1pP1P1/1p3P2/3K4/7R w - - 2 49',
        'h1d1 d4d3 d1f1'
      ),
      (
        PuzzleTheme.quietMove,
        'a white pawn on the 6th rank is advanced',
        '7r/3k4/1P3p2/1K1Pp1p1/2N1P1P1/8/8/8 b - - 2 49',
        'h8b8 d5d6 d7e6'
      ),
      (
        PuzzleTheme.defensiveMove,
        'a black pawn on the 3rd rank is advanced',
        '6k1/2Q2pp1/p5rp/3P4/2pn3r/5P1q/P1N2RPP/4R1K1 w - - 0 32',
        'c7a5 c4c3'
      ),
      (
        PuzzleTheme.defensiveMove,
        'a white pawn on the 6th rank is advanced',
        '4r1k1/p1n2rpp/5p1Q/2PN3R/3p4/P5RP/2q2PP1/6K1 b - - 0 32',
        'c7e6 c5c6'
      ),
      (
        PuzzleTheme.defensiveMove,
        'escaping a check needs at least 3 legal moves',
        'r1b1k3/1pp4R/3p4/p2P4/2P5/8/PP2pKPP/8 b - - 1 34',
        'e2e1q f2f3'
      ),
      (
        PuzzleTheme.collinearMove,
        'a bishop does not line up with a rook',
        '5r1k/1p2b2p/1qn3pQ/pB2pp2/P3p2B/2P1P3/1P3PPP/3R2K1 b - - 0 23',
        'c6b8 h6g7'
      ),
      (
        PuzzleTheme.clearance,
        'the previous move must not be a promotion',
        '3B4/1pp5/p1b1B3/P3Q1N1/1P5k/2P5/R3R1p1/1q4K1 w - - 2 39',
        'g1f2 g2g1r d8c7 c6g2'
      ),
      (
        PuzzleTheme.clearance,
        'the pov must not be in check',
        '6k1/1b1q1pbp/4pnp1/2Pp4/rp1P1P2/3BPRNP/4Q1P1/4B1K1 b - - 1 26',
        'b7a8 e1d2 a4a1 e2e1'
      ),
      (
        PuzzleTheme.clearance,
        'a capture that is not in a bad spot does not clear',
        '3rr1k1/p5pp/2p5/8/1P1bbp2/P1PP1B2/6PP/RK3R2 w - - 0 28',
        'b1a2 d4c3 d3e4 d8d2'
      ),
      (
        PuzzleTheme.intermezzo,
        'the first candidate decides, even when it fails',
        'rn1qk2r/5ppp/2p1p3/pp3bN1/1b1P2n1/1QN1PP2/P3B2P/R1B2RK1 w kq - 0 13',
        'b3d1 d8g5 f3g4 b4c3 a2a4 f5g4'
      ),
    ]) {
      test('${theme.name}: $reason', () {
        expect(tag(fen, line).has(theme), isFalse);
      });
    }
  });

  // Lines checked against the original cook.py: whether it emits the theme.
  // Each one fails if a condition of the detector is removed or altered.
  group('sequence themes against the original', () {
    for (final (theme, expected, reason, fen, line) in [
      (
        PuzzleTheme.attraction,
        true,
        'a king takes on the square and is checked there',
        '6R1/pp1r1p1p/6k1/6p1/5pP1/7P/P3r3/1KR5 b - - 1 32',
        'g6h6 g8g6 h6g6 c1c6'
      ),
      (
        PuzzleTheme.attraction,
        true,
        'a queen takes and is captured on that square',
        '5rk1/4q3/3N2pp/2PR1b2/3Q1p2/P7/5PPP/1r1R2K1 w - - 4 30',
        'd5f5 b1d1 d4d1 e7d6 h2h3 d6d1'
      ),
      (
        PuzzleTheme.attraction,
        true,
        'a rook takes and is captured on that square',
        'r3r1k1/pp1n1pp1/2p3p1/3p4/3PnqPN/2P4P/PPQN1P2/4RRK1 w - - 2 18',
        'c2e4 e8e4 e1e4 d7f6 g1h1 f4e4'
      ),
      (
        PuzzleTheme.attraction,
        false,
        'only a king, queen or rook counts as attracted',
        '2k5/2p5/P1Qn4/3p1p1p/3bq1rN/6P1/R6K/4B2R w - - 0 33',
        'a2a3 e4g2 h4g2 g4g3 a3d3 g3g2'
      ),
      (
        PuzzleTheme.attraction,
        false,
        'only a king, queen or rook counts as attracted (2)',
        'r3r1k1/p1pq1pp1/1b5p/3p4/3pb2B/2P2N1P/PP3PP1/R2Q1R1K w - - 0 18',
        'd1d4 e4f3 g2f3 d7g4 a2a4 g4f3'
      ),
      (
        PuzzleTheme.attraction,
        false,
        'only a king, queen or rook counts as attracted (3)',
        'r4rk1/pbq2ppp/2n5/4p1Q1/2Pp4/1P1B1N2/PB3PPP/4R1K1 b - - 0 19',
        'h7h5 e1e5 c6e5 g5g7 g8g7 f3e5'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'taking a more valuable piece with a cheaper one is not skipped by value',
        '7r/1k1q1pp1/1p3n1p/pPrp3P/Q5P1/3BPP2/3K4/1RR5 b - - 2 25',
        'c5b5 c1c7 d7c7 d3b5'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'taking a more valuable piece with a cheaper one is not skipped by value (2)',
        'rnb1k2r/pppp2p1/4p2p/5p2/1q1Pn2P/2NQPN2/PPP2PP1/R3KB1R w KQkq - 1 9',
        'd3e4 b4b5 c3b5 f5e4'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'compares points with the python-chess type number',
        '4b2r/r6k/6p1/3BQ1Rn/3P1P1P/p1qN4/2P5/2K5 b - - 0 33',
        'c3a5 e5h8 h7h8 g5g6'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'compares points with the python-chess type number (2)',
        '5r1k/1p2b2p/1qn3pQ/pB2pp2/P3p2B/2P1P3/1P3PPP/3R2K1 b - - 0 23',
        'c6d8 h6f8 e7f8 d1d8'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'the square is not where the opponent just moved',
        '6k1/P5P1/1n4K1/8/8/8/8/8 b - - 2 68',
        'b6d7 a7a8q d7b8 a8b8'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'a promotion must be on the file of the opponent piece',
        '6k1/p7/4pr2/2P3r1/4Bp1q/1Q3PpP/P4bP1/3R1R1K w - - 1 33',
        'b3a3 h4h3 g2h3 g3g2 h1h2 g2f1r'
      ),
      (
        PuzzleTheme.deflection,
        false,
        'a promotion must come from a square the opponent piece attacked',
        '3r2k1/p4p2/2P5/6p1/7p/4PNPP/P1p1KP1B/3r3R w - - 0 31',
        'f3h4 d1d7 c6d7 c2c1n h1c1'
      ),
      (
        PuzzleTheme.interference,
        true,
        'a pov piece blocks the line of the defender',
        '1r4k1/6pp/8/1N6/8/7P/6PP/1RB3K1 w - - 0 1',
        'h3h4 h7h6 c1b2 b8b5'
      ),
      (
        PuzzleTheme.interference,
        true,
        'an opponent piece blocks its own defender',
        'r2qr1k1/5p1p/pn3bp1/1p6/3P2bN/1P1B2PP/PB3PQ1/R3R1K1 b - - 0 19',
        'g8f8 g2a8 e8e7 a8d8'
      ),
      (
        PuzzleTheme.interference,
        false,
        'a defender on a1 is ignored, as in the original',
        'r5k1/6pp/8/N7/8/7P/6PP/R1B3K1 w - - 0 1',
        'h3h4 h7h6 c1a3 a8a5'
      ),
      (
        PuzzleTheme.interference,
        false,
        'only the defender on the lowest square is looked at',
        'Q1b1r1k1/p4ppp/6rq/4n3/B2pN3/7P/PP3PP1/R4RK1 w - - 8 26',
        'a8c8 e5f3 g1h1 g6e6 g2f3 h6h3 h1g1'
      ),
      (
        PuzzleTheme.interference,
        false,
        'the pov blocker may not capture on the square of the opponent move',
        'r2q1rk1/pp3p2/4pn1R/8/3Q4/5N2/PPP2PPb/R5K1 w - - 0 19',
        'h6h2 f6h5 d4h8 g8h8 b2b4'
      ),
      (
        PuzzleTheme.interference,
        false,
        'the pov blocker may not capture on the square of the opponent move (2)',
        'r3k3/pR6/2p5/8/1BpPn1P1/8/q1P2PP1/2KR1B2 w - - 0 23',
        'f2f3 e4d6 b7e7 e8e7 d1e1'
      ),
    ]) {
      test('${theme.name} ${expected ? 'found' : 'absent'}: $reason', () {
        expect(tag(fen, line).has(theme), expected);
      });
    }
  });

  // Final positions checked against the original cook.py: the mate patterns it
  // emits, each with its mirror image (colors swapped, board flipped). The
  // `guard` rows fail if a condition of a pattern detector is removed.
  group('mate patterns against the original', () {
    for (final (reason, fen, line, expected) in [
      (
        'anastasiaMate found',
        '8/p3N1pk/8/K7/8/8/8/4Q3 b - - 0 1',
        'a7a6 e1h1',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'anastasiaMate found (mirror)',
        '4q3/8/8/8/k7/8/P3n1PK/8 w - - 0 1',
        'a2a3 e8h8',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'arabianMate found',
        '2K5/p7/8/8/8/5N2/6R1/7k b - - 0 1',
        'a7a6 g2g1',
        {PuzzleTheme.arabianMate}
      ),
      (
        'arabianMate found (mirror)',
        '7K/6r1/5n2/8/8/8/P7/2k5 w - - 0 1',
        'a2a3 g7g8',
        {PuzzleTheme.arabianMate}
      ),
      (
        'backRankMate found',
        '2K4k/p5pr/5Q2/8/8/8/8/8 b - - 0 1',
        'a7a6 f6d8',
        {PuzzleTheme.backRankMate}
      ),
      (
        'backRankMate found (mirror)',
        '8/8/8/8/8/5q2/P5PR/2k4K w - - 0 1',
        'a2a3 f3d1',
        {PuzzleTheme.backRankMate}
      ),
      (
        'bodenMate found',
        '3kb3/p3p3/8/8/3B4/5K1B/8/8 b - - 0 1',
        'a7a6 d4b6',
        {PuzzleTheme.bodenMate}
      ),
      (
        'bodenMate found (mirror)',
        '8/8/5k1b/3b4/8/8/P3P3/3KB3 w - - 0 1',
        'a2a3 d5b3',
        {PuzzleTheme.bodenMate}
      ),
      (
        'doubleBishopMate found',
        '4K3/p7/6B1/2B5/8/8/p7/k7 b - - 0 1',
        'a7a6 c5d4',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'doubleBishopMate found (mirror)',
        'K7/P7/8/8/2b5/6b1/P7/4k3 w - - 0 1',
        'a2a3 c4d5',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'dovetailMate found',
        '3K4/p5Q1/1k6/1b6/8/8/8/8 b - - 0 1',
        'a7a6 g7c7',
        {PuzzleTheme.dovetailMate}
      ),
      (
        'dovetailMate found (mirror)',
        '8/8/8/8/1B6/1K6/P5q1/3k4 w - - 0 1',
        'a2a3 g2c2',
        {PuzzleTheme.dovetailMate}
      ),
      (
        'guard an-blockercolor',
        '8/p3K3/7Q/7r/4N1Bk/8/8/8 b - - 0 1',
        'a7a6 h6h5',
        <PuzzleTheme>{}
      ),
      (
        'guard an-blockercolor (mirror)',
        '8/8/8/4n1bK/7R/7q/P3k3/8 w - - 0 1',
        'a2a3 h3h4',
        <PuzzleTheme>{}
      ),
      (
        'guard an-corner',
        '8/p7/5K2/8/8/1R6/8/kr1N4 b - - 0 1',
        'a7a6 b3a3',
        <PuzzleTheme>{}
      ),
      (
        'guard an-corner (mirror)',
        'KR1n4/8/1r6/8/8/5k2/P7/8 w - - 0 1',
        'a2a3 b6a6',
        <PuzzleTheme>{}
      ),
      (
        'guard an-file',
        '8/p7/8/kb1N4/b7/8/Q7/7K b - - 0 1',
        'a7a6 a2d2',
        <PuzzleTheme>{}
      ),
      (
        'guard an-file (mirror)',
        '7k/q7/8/B7/KB1n4/8/P7/8 w - - 0 1',
        'a2a3 a7d7',
        <PuzzleTheme>{}
      ),
      (
        'guard an-flip, an-queen',
        '8/p3N1pk/8/K7/8/8/8/4Q3 b - - 0 1',
        'a7a6 e1h4',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'guard an-flip, an-queen (mirror)',
        '4q3/8/8/8/k7/8/P3n1PK/8 w - - 0 1',
        'a2a3 e8h5',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'guard an-knightcolor',
        '7Q/p6R/7n/4n1pk/8/6K1/8/8 b - - 0 1',
        'a7a6 h7h6',
        <PuzzleTheme>{}
      ),
      (
        'guard an-knightcolor (mirror)',
        '8/8/6k1/8/4N1PK/7N/P6r/7q w - - 0 1',
        'a2a3 h2h3',
        <PuzzleTheme>{}
      ),
      (
        'guard an-rook',
        '8/p7/2R5/8/1K6/8/kp1N4/8 b - - 0 1',
        'a7a6 c6a6',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'guard an-rook (mirror)',
        '8/KP1n4/8/1k6/8/2r5/P7/8 w - - 0 1',
        'a2a3 c3a3',
        {PuzzleTheme.anastasiaMate}
      ),
      (
        'guard ar-corner',
        '8/p7/7K/8/7k/1R6/5N2/8 b - - 0 1',
        'a7a6 b3h3',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-corner (mirror)',
        '8/5n2/1r6/7K/8/7k/P7/8 w - - 0 1',
        'a2a3 b6h6',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-filepart',
        '5Nrk/p1N3pp/7R/8/8/3K4/8/8 b - - 0 1',
        'a7a6 h6h7',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-filepart (mirror)',
        '8/8/3k4/8/8/7r/P1n3PP/5nRK w - - 0 1',
        'a2a3 h3h2',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-rank',
        '8/p7/6K1/8/8/N7/rR6/k7 b - - 0 1',
        'a7a6 b2b1',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-rank (mirror)',
        'K7/Rr6/n7/8/8/6k1/P7/8 w - - 0 1',
        'a2a3 b7b8',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-rookdist',
        '8/p7/8/8/1R6/2N5/2K5/k4N2 b - - 0 1',
        'a7a6 b4a4',
        <PuzzleTheme>{}
      ),
      (
        'guard ar-rookdist (mirror)',
        'K4n2/2k5/2n5/1r6/8/8/P7/8 w - - 0 1',
        'a2a3 b5a5',
        <PuzzleTheme>{}
      ),
      (
        'guard bo-allbishops',
        '8/p7/1B6/8/B7/7K/8/7k b - - 0 1',
        'a7a6 a4c6',
        <PuzzleTheme>{}
      ),
      (
        'guard bo-allbishops (mirror)',
        '7K/8/7k/b7/8/1b6/P7/8 w - - 0 1',
        'a2a3 a5c3',
        <PuzzleTheme>{}
      ),
      (
        'guard bo-len',
        '6bk/p6p/8/8/8/B7/8/6K1 b - - 0 1',
        'a7a6 a3b2',
        <PuzzleTheme>{}
      ),
      (
        'guard bo-len (mirror)',
        '6k1/8/b7/8/8/8/P6P/6BK w - - 0 1',
        'a2a3 a6b7',
        <PuzzleTheme>{}
      ),
      (
        'guard bo-lt2',
        '8/p7/8/2B5/8/8/7p/1B2K2k b - - 0 1',
        'a7a6 b1e4',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'guard bo-lt2 (mirror)',
        '1b2k2K/7P/8/8/2b5/8/P7/8 w - - 0 1',
        'a2a3 b8e5',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'guard bo-order',
        '8/p7/8/8/4B2K/8/p7/k5B1 b - - 0 1',
        'a7a6 g1d4',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'guard bo-order (mirror)',
        'K5b1/P7/8/4b2k/8/8/P7/8 w - - 0 1',
        'a2a3 g8d5',
        {PuzzleTheme.doubleBishopMate}
      ),
      (
        'guard br-attackers',
        '3K3k/p4Qpr/8/8/8/8/8/8 b - - 0 1',
        'a7a6 f7f8',
        <PuzzleTheme>{}
      ),
      (
        'guard br-attackers (mirror)',
        '8/8/8/8/8/8/P4qPR/3k3K w - - 0 1',
        'a2a3 f2f1',
        <PuzzleTheme>{}
      ),
      (
        'guard br-checkerrank',
        '7k/p3N1pp/8/5KN1/8/8/8/8 b - - 0 1',
        'a7a6 g5f7',
        <PuzzleTheme>{}
      ),
      (
        'guard br-checkerrank (mirror)',
        '8/8/8/8/5kn1/8/P3n1PP/7K w - - 0 1',
        'a2a3 g4f2',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nodiag1',
        '5k1K/p2Rnp2/8/8/8/8/8/8 b - - 0 1',
        'a7a6 d7d8',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nodiag1 (mirror)',
        '8/8/8/8/8/8/P2rNP2/5K1k w - - 0 1',
        'a2a3 d2d1',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nodiag2',
        '7k/p4K1p/8/8/8/8/8/3R4 b - - 0 1',
        'a7a6 d1d8',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nodiag2 (mirror)',
        '3r4/8/8/8/8/8/P4k1P/7K w - - 0 1',
        'a2a3 d8d1',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nonepiece',
        '3k4/p7/2K5/8/8/7Q/8/8 b - - 0 1',
        'a7a6 h3d7',
        <PuzzleTheme>{}
      ),
      (
        'guard br-nonepiece (mirror)',
        '8/8/7q/8/8/2k5/P7/3K4 w - - 0 1',
        'a2a3 h6d2',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-dist',
        '8/p7/8/K2bp3/2bkr3/2rp4/1Q6/8 b - - 0 1',
        'a7a6 b2b6',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-dist (mirror)',
        '8/1q6/2RP4/2BKR3/k2BP3/8/P7/8 w - - 0 1',
        'a2a3 b7b3',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-edge',
        '8/p7/5K2/1Q6/N7/8/8/k7 b - - 0 1',
        'a7a6 b5b2',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-edge (mirror)',
        'K7/8/8/n7/1q6/5k2/P7/8 w - - 0 1',
        'a2a3 b4b7',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-elif',
        '2K5/p6Q/1k6/1p6/8/8/8/8 b - - 0 1',
        'a7a6 h7c7',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-elif (mirror)',
        '8/8/8/8/1P6/1K6/P6q/2k5 w - - 0 1',
        'a2a3 h2c2',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-occupied',
        '8/p2K4/5Q2/bk6/nr6/8/8/8 b - - 0 1',
        'a7a6 f6c6',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-occupied (mirror)',
        '8/8/8/NR6/BK6/5q2/P2k4/8 w - - 0 1',
        'a2a3 f3c3',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-queenfile',
        '8/p4rnr/6k1/8/2K2P1Q/8/4p3/8 b - - 0 1',
        'a7a6 h4g5',
        <PuzzleTheme>{}
      ),
      (
        'guard dt-queenfile (mirror)',
        '8/4P3/8/2k2p1q/8/6K1/P4RNR/8 w - - 0 1',
        'a2a3 h5g4',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-knightdist',
        '4k3/p3pR1N/4P1P1/3K4/8/1B6/8/8 b - - 0 1',
        'a7a6 f7f8',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-knightdist (mirror)',
        '8/8/1b6/8/3k4/4p1p1/P3Pr1n/4K3 w - - 0 1',
        'a2a3 f2f1',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-pawn',
        '8/p7/8/8/8/3K4/2R1N3/3k4 b - - 0 1',
        'a7a6 c2c1',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-pawn (mirror)',
        '3K4/2r1n3/3k4/8/8/8/P7/8 w - - 0 1',
        'a2a3 c7c8',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-rookdist',
        '2kN4/p1PR4/8/5B2/K7/8/8/8 b - - 0 1',
        'a7a6 d7f7',
        <PuzzleTheme>{}
      ),
      (
        'guard hk-rookdist (mirror)',
        '8/8/8/k7/5b2/8/P1pr4/2Kn4 w - - 0 1',
        'a2a3 d2f2',
        <PuzzleTheme>{}
      ),
      (
        'guard sm-blockercolor',
        '8/p7/1p6/kN6/PR1N4/4K3/8/8 b - - 0 1',
        'a7a6 d4c6',
        <PuzzleTheme>{}
      ),
      (
        'guard sm-blockercolor (mirror)',
        '8/8/4k3/pr1n4/Kn6/1P6/P7/8 w - - 0 1',
        'a2a3 d5c3',
        <PuzzleTheme>{}
      ),
      (
        'hookMate found',
        '8/p7/8/8/8/1N6/k1P5/1RK5 b - - 0 1',
        'a7a6 b1a1',
        {PuzzleTheme.hookMate}
      ),
      (
        'hookMate found (mirror)',
        '1rk5/K1p5/1n6/8/8/8/P7/8 w - - 0 1',
        'a2a3 b8a8',
        {PuzzleTheme.hookMate}
      ),
      (
        'smotheredMate found',
        '2K5/p1Q5/8/8/8/8/rp6/kn2N3 b - - 0 1',
        'a7a6 e1c2',
        {PuzzleTheme.smotheredMate}
      ),
      (
        'smotheredMate found (mirror)',
        'KN2n3/RP6/8/8/8/8/P1q5/2k5 w - - 0 1',
        'a2a3 e8c7',
        {PuzzleTheme.smotheredMate}
      ),
    ]) {
      test(reason, () {
        final found = tag(fen, line)
            .tags
            .where((t) => t.group == ThemeGroup.mateThemes)
            .toSet();
        expect(found, expected);
      });
    }
  });

  // The original skips the side attacks after a back rank mate, although the
  // score would hold (checked on the original: both raw attacks are true).
  group('side attacks after a back rank mate', () {
    for (final (reason, fen, line, skipped) in [
      (
        'queenside attack is skipped after a back rank mate',
        '1kq5/pp3pQ1/2p5/4p3/4Pn1p/5P1P/1PP2P1K/5B2 b - - 0 38',
        'c8e8 g7e5 b8a8 e5e8',
        PuzzleTheme.queensideAttack
      ),
      (
        'queenside attack is skipped after a back rank mate (mirror)',
        '5b2/1pp2p1k/5p1p/4pN1P/4P3/2P5/PP3Pq1/1KQ5 w - - 0 38',
        'c1e1 g2e4 b1a1 e4e1',
        PuzzleTheme.queensideAttack
      ),
      (
        'kingside attack is skipped after a back rank mate',
        '4rk1r/p1Q3pp/2p2n2/2b5/3q2b1/2N5/PPPP1PPP/R1B2RK1 w - - 1 14',
        'a2a3 d4f2 f1f2 c5f2 g1h1 e8e1',
        PuzzleTheme.kingsideAttack
      ),
      (
        'kingside attack is skipped after a back rank mate (mirror)',
        'r1b2rk1/pppp1ppp/2n5/3Q2B1/2B5/2P2N2/P1q3PP/4RK1R b - - 1 14',
        'a7a6 d5f7 f8f7 c4f7 g8h8 e1e8',
        PuzzleTheme.kingsideAttack
      ),
    ]) {
      test(reason, () {
        final r = tag(fen, line);
        expect(r.has(PuzzleTheme.backRankMate), isTrue);
        expect(r.has(skipped), isFalse);
      });
    }
  });

  // The endgame themes need both positions after moves 0 and 1 to qualify.
  group('endgames against the original', () {
    for (final (reason, fen, line, expected) in [
      (
        'kings and pawns only',
        '8/5k2/8/3p4/3P4/8/5K2/8 b - - 0 1',
        'f7e6 f2e3',
        {PuzzleTheme.pawnEndgame}
      ),
      (
        'no pieces besides the kings',
        '8/5k2/8/8/8/8/5K2/8 b - - 0 1',
        'f7e6 f2e3',
        <PuzzleTheme>{}
      ),
      (
        'queen endgame',
        '4k3/8/8/3q4/8/8/P7/K7 w - - 0 1',
        'a2a3 d5d1',
        {PuzzleTheme.queenEndgame}
      ),
      (
        'rook endgame',
        '4k3/8/8/8/8/8/P6r/K7 w - - 0 1',
        'a2a3 h2h1',
        {PuzzleTheme.rookEndgame}
      ),
      (
        'bishop endgame',
        '4k3/8/6b1/8/8/8/P7/K7 w - - 0 1',
        'a2a3 g6f5',
        {PuzzleTheme.bishopEndgame}
      ),
      (
        'knight endgame',
        '4k3/8/6n1/8/8/8/P7/K7 w - - 0 1',
        'a2a3 g6f4',
        {PuzzleTheme.knightEndgame}
      ),
      (
        'queen and rook endgame',
        '4k3/8/8/3q4/8/8/P6R/K7 w - - 0 1',
        'a2a3 d5d1',
        {PuzzleTheme.queenRookEndgame}
      ),
      (
        'two queens and a rook',
        '4k3/8/8/8/3q4/8/PQ5R/KQ6 w - - 0 1',
        'a2a3 d4d3',
        <PuzzleTheme>{}
      ),
      (
        'queen and knight',
        '4k3/8/6n1/3q4/8/8/P7/K7 w - - 0 1',
        'a2a3 d5d3',
        <PuzzleTheme>{}
      ),
      (
        'the second position must keep the pieces',
        '4k3/8/8/8/8/8/1p6/R3K3 w - - 0 1',
        'e1d2 b2a1q',
        <PuzzleTheme>{}
      ),
      (
        'a rook is needed in both positions of a queen and rook endgame',
        '4k3/P7/8/3q4/8/8/8/4K3 b - - 0 1',
        'd5d4 a7a8r',
        <PuzzleTheme>{}
      ),
      (
        'the first position must be an endgame too',
        '4k3/8/8/8/8/8/p7/3RK3 b - - 0 1',
        'a2a1q d1a1',
        <PuzzleTheme>{}
      ),
    ]) {
      test(reason, () {
        final found = tag(fen, line)
            .tags
            .where((t) => t.name.endsWith('Endgame'))
            .toSet();
        expect(found, expected);
      });
    }
  });

  group('mate', () {
    // Fool's mate: move 0 is White's mistake, Black mates on move 3.
    final r = tag(initialFen, 'f2f3 e7e5 g2g4 d8h4');

    test('mate and mateIn2 with the king and the checker as evidence', () {
      expect(r.has(PuzzleTheme.mate), isTrue);
      expect(r.has(PuzzleTheme.mateIn2), isTrue);
      expect(r.has(PuzzleTheme.mateIn1), isFalse);
      final evidence = r.themes[PuzzleTheme.mateIn2]!.single;
      expect(evidence.moveIndex, isNull);
      expect(evidence.squares, [Square.e1, Square.h4]);
    });

    test('a mate hides the evaluation goals', () {
      final withEval = tag(initialFen, 'f2f3 e7e5 g2g4 d8h4',
          evaluation: const Evaluation.mate(-2));
      expect(withEval.has(PuzzleTheme.mate), isTrue);
      expect(withEval.has(PuzzleTheme.crushing), isFalse);
    });

    test('mateIn1 and mateIn5', () {
      final scholar = tag(
          'r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 0 1',
          'g8f6 h5f7');
      expect(scholar.has(PuzzleTheme.mateIn1), isTrue);
      expect(scholar.has(PuzzleTheme.mateIn2), isFalse);
    });

    test('no mate without checkmate', () {
      expect(tag(initialFen, 'e2e4 e7e5').has(PuzzleTheme.mate), isFalse);
    });
  });

  group('goals', () {
    const line = 'e2e4 e7e5';

    test('are not emitted without an evaluation', () {
      final r = tag(initialFen, line);
      for (final goal in [
        PuzzleTheme.crushing,
        PuzzleTheme.advantage,
        PuzzleTheme.equality,
      ]) {
        expect(r.has(goal), isFalse);
      }
    });

    test('use the pov score and the 200/600 thresholds', () {
      // The pov is Black, so a White score is flipped.
      for (final (cp, expected) in [
        (-601, PuzzleTheme.crushing),
        (-600, PuzzleTheme.advantage),
        (-201, PuzzleTheme.advantage),
        (-200, PuzzleTheme.equality),
        (0, PuzzleTheme.equality),
        (500, PuzzleTheme.equality),
      ]) {
        final r = tag(initialFen, line, evaluation: Evaluation.cp(cp));
        expect(r.tags.where((t) => t.group == ThemeGroup.goals), [expected],
            reason: '$cp');
      }
    });

    test('a mate score for the pov is crushing', () {
      final r = tag(initialFen, line, evaluation: const Evaluation.mate(-3));
      expect(r.has(PuzzleTheme.crushing), isTrue);
      final against =
          tag(initialFen, line, evaluation: const Evaluation.mate(3));
      expect(against.has(PuzzleTheme.equality), isTrue);
    });
  });

  group('lengths', () {
    const moves = 'e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 d2d3 d7d6';

    test('depend on the number of moves', () {
      for (final (count, expected) in [
        (2, PuzzleTheme.oneMove),
        (3, PuzzleTheme.long),
        (4, PuzzleTheme.short),
        (5, PuzzleTheme.long),
        (7, PuzzleTheme.long),
        (8, PuzzleTheme.veryLong),
      ]) {
        final line = moves.split(' ').take(count).join(' ');
        final r = tag(initialFen, line);
        expect(r.tags.where((t) => t.group == ThemeGroup.lengths), [expected],
            reason: '$count moves');
      }
    });

    test('count only the playable moves', () {
      final r = tag(initialFen, 'e2e4 e7e5 g1f3 b8c6 e2e4');
      expect(r.error!.moveIndex, 4);
      expect(r.has(PuzzleTheme.short), isTrue);
    });
  });

  test('results satisfy the theme relations', () {
    final r = tag(initialFen, 'f2f3 e7e5 g2g4 d8h4',
        evaluation: const Evaluation.mate(-2));
    for (final theme in r.tags) {
      for (final implied in themeImplications[theme] ?? <PuzzleTheme>{}) {
        expect(r.has(implied), isTrue,
            reason: '${theme.name} implies ${implied.name}');
      }
      for (final other in r.tags) {
        expect(areExclusive(theme, other), isFalse);
      }
    }
  });

  // Probes are invented; the expectations come from the original
  // `zugzwang.py` run with a stub engine that returns them.
  group('zugzwang against the original', () {
    for (final (reason, fen, line, probes, expected) in const <(
      String,
      String,
      String,
      List<(Evaluation, Evaluation)?>?,
      int?
    )>[
      (
        'a worse position as is than with the turn passed',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(500), Evaluation.cp(0))],
        1
      ),
      (
        'a small difference is not enough',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(100), Evaluation.cp(0))],
        null
      ),
      ('no probes', '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1', 'g8h8 a2a3', null, null),
      (
        'a move without probe',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [null],
        null
      ),
      (
        'white mates as is, no mate when passing',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.mate(2), Evaluation.cp(0))],
        1
      ),
      (
        'black mates when the turn is passed',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(0), Evaluation.mate(-3))],
        1
      ),
      (
        'white mates when the turn is passed',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(0), Evaluation.mate(3))],
        null
      ),
      (
        'white mates as is, black mates when passing',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.mate(2), Evaluation.mate(-2))],
        1
      ),
      (
        'black mates as is, white mates when passing',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.mate(-2), Evaluation.mate(2))],
        null
      ),
      (
        'mate for both when passing',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.mate(-2), Evaluation.mate(-2))],
        null
      ),
      (
        'a difference of 0.28 winning chances',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(160), Evaluation.cp(0))],
        null
      ),
      (
        'a difference of 0.31 winning chances',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(170), Evaluation.cp(0))],
        1
      ),
      (
        '168 centipawns, just under the threshold',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(168), Evaluation.cp(0))],
        null
      ),
      (
        '169 centipawns, just over the threshold',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(169), Evaluation.cp(0))],
        1
      ),
      (
        'a difference of 0.22 winning chances',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(120), Evaluation.cp(0))],
        null
      ),
      (
        'a difference of 0.38 winning chances',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [(Evaluation.cp(220), Evaluation.cp(0))],
        1
      ),
      (
        'the first qualifying move decides',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3 h8g8 a3a4',
        [
          (Evaluation.cp(500), Evaluation.cp(0)),
          (Evaluation.cp(500), Evaluation.cp(0))
        ],
        1
      ),
      (
        'the second pov move qualifies',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3 h8g8 a3a4',
        [
          (Evaluation.cp(0), Evaluation.cp(0)),
          (Evaluation.cp(500), Evaluation.cp(0))
        ],
        3
      ),
      (
        'the second pov move has no probe',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3 h8g8 a3a4',
        [(Evaluation.cp(500), Evaluation.cp(0)), null],
        1
      ),
      (
        'only the first pov move has a probe',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3 h8g8 a3a4',
        [(Evaluation.cp(0), Evaluation.cp(0))],
        null
      ),
      (
        'probes of a move that does not exist are ignored',
        '6k1/8/5PK1/8/8/8/P7/8 b - - 0 1',
        'g8h8 a2a3',
        [
          (Evaluation.cp(0), Evaluation.cp(0)),
          (Evaluation.cp(500), Evaluation.cp(0))
        ],
        null
      ),
      (
        'check is skipped',
        '7k/8/5PK1/8/8/8/8/R7 b - - 0 1',
        'h8g8 a1a8',
        [(Evaluation.cp(500), Evaluation.cp(0))],
        null
      ),
      (
        '15 legal moves',
        'rnbqkb2/p1pppp1p/p4r1n/6p1/2N1P3/1P3P1N/P1PP2PP/R1BQK2R b KQq - 1 7',
        'f6f5 e4f5',
        [(Evaluation.cp(500), Evaluation.cp(0))],
        1
      ),
      (
        '16 legal moves',
        'rn2k1nr/p1p2p1p/2bb1Pp1/1p6/7P/4p1P1/P1PPP3/R1BQKBNR w KQkq - 4 13',
        'g1h3 d6b4',
        [(Evaluation.cp(500), Evaluation.cp(0))],
        null
      ),
      (
        '16 legal moves counting the promotions',
        '3K4/8/8/8/6b1/8/3p4/1k6 b - - 0 1',
        'g4c8 d8e8',
        [(Evaluation.cp(500), Evaluation.cp(0))],
        null
      ),
      (
        'a worse position as is than with the turn passed (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-500), Evaluation.cp(0))],
        1
      ),
      (
        'a small difference is not enough (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-100), Evaluation.cp(0))],
        null
      ),
      (
        'no probes (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        null,
        null
      ),
      (
        'a move without probe (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [null],
        null
      ),
      (
        'white mates as is, no mate when passing (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.mate(-2), Evaluation.cp(0))],
        1
      ),
      (
        'black mates when the turn is passed (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(0), Evaluation.mate(3))],
        1
      ),
      (
        'white mates when the turn is passed (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(0), Evaluation.mate(-3))],
        null
      ),
      (
        'white mates as is, black mates when passing (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.mate(-2), Evaluation.mate(2))],
        1
      ),
      (
        'black mates as is, white mates when passing (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.mate(2), Evaluation.mate(-2))],
        null
      ),
      (
        'mate for both when passing (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.mate(2), Evaluation.mate(2))],
        null
      ),
      (
        'a difference of 0.28 winning chances (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-160), Evaluation.cp(0))],
        null
      ),
      (
        'a difference of 0.31 winning chances (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-170), Evaluation.cp(0))],
        1
      ),
      (
        '168 centipawns, just under the threshold (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-168), Evaluation.cp(0))],
        null
      ),
      (
        '169 centipawns, just over the threshold (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-169), Evaluation.cp(0))],
        1
      ),
      (
        'a difference of 0.22 winning chances (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-120), Evaluation.cp(0))],
        null
      ),
      (
        'a difference of 0.38 winning chances (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [(Evaluation.cp(-220), Evaluation.cp(0))],
        1
      ),
      (
        'the first qualifying move decides (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6 h1g1 a6a5',
        [
          (Evaluation.cp(-500), Evaluation.cp(0)),
          (Evaluation.cp(-500), Evaluation.cp(0))
        ],
        1
      ),
      (
        'the second pov move qualifies (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6 h1g1 a6a5',
        [
          (Evaluation.cp(0), Evaluation.cp(0)),
          (Evaluation.cp(-500), Evaluation.cp(0))
        ],
        3
      ),
      (
        'the second pov move has no probe (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6 h1g1 a6a5',
        [(Evaluation.cp(-500), Evaluation.cp(0)), null],
        1
      ),
      (
        'only the first pov move has a probe (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6 h1g1 a6a5',
        [(Evaluation.cp(0), Evaluation.cp(0))],
        null
      ),
      (
        'probes of a move that does not exist are ignored (mirrored)',
        '8/p7/8/8/8/5pk1/8/6K1 w - - 0 1',
        'g1h1 a7a6',
        [
          (Evaluation.cp(0), Evaluation.cp(0)),
          (Evaluation.cp(-500), Evaluation.cp(0))
        ],
        null
      ),
      (
        'check is skipped (mirrored)',
        'r7/8/8/8/8/5pk1/8/7K w - - 0 1',
        'h1g1 a8a1',
        [(Evaluation.cp(-500), Evaluation.cp(0))],
        null
      ),
      (
        '15 legal moves (mirrored)',
        'r1bqk2r/p1pp2pp/1p3p1n/2n1p3/6P1/P4R1N/P1PPPP1P/RNBQKB2 w Qkq - 1 7',
        'f3f4 e5f4',
        [(Evaluation.cp(-500), Evaluation.cp(0))],
        1
      ),
      (
        '16 legal moves (mirrored)',
        'r1bqkbnr/p1ppp3/4P1p1/7p/1P6/2BB1pP1/P1P2P1P/RN2K1NR b KQkq - 4 13',
        'g8h6 d3b5',
        [(Evaluation.cp(-500), Evaluation.cp(0))],
        null
      ),
      (
        '16 legal moves counting the promotions (mirrored)',
        '1K6/3P4/8/6B1/8/8/8/3k4 w - - 0 1',
        'g5c1 d1e1',
        [(Evaluation.cp(-500), Evaluation.cp(0))],
        null
      ),
    ]) {
      test(reason, () {
        final result = tagLine(TacticalLine.uci(
          fen,
          line.split(' '),
          zugzwangProbes: probes
              ?.map((p) => p == null ? null : ZugzwangProbe(p.$1, p.$2))
              .toList(),
        ));
        expect(result.has(PuzzleTheme.zugzwang), expected != null);
        if (expected != null) {
          expect(
              result.themes[PuzzleTheme.zugzwang]!.single.moveIndex, expected);
        }
      });
    }
  });
}
