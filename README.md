# Chess Line Tagger

Classifies a chess tactical line with [Lichess puzzle themes](https://lichess.org/training/themes)
(`fork`, `pin`, `mateIn2`, `sacrifice`, ...). It is a Dart port of the tagger of
[lichess-puzzler](https://github.com/ornicar/lichess-puzzler) (`tagger/cook.py`,
`tagger/util.py` and `tagger/zugzwang.py`), built on [dartchess](https://pub.dev/packages/dartchess).
Pure Dart: no Flutter, and no engine needed (except for the optional themes below).

> **Status: pre-1.0, not published on pub.dev.** Implemented themes: `mate`, `mateIn1`...`mateIn5`, `hangingPiece`,
> `fork`, `pin`, `skewer`, `discoveredAttack`, `trappedPiece`, `xRayAttack`, `sacrifice`,
> `exposedKing`, `capturingDefender`, `kingsideAttack`, `queensideAttack`, `quietMove`, `defensiveMove`,
> `collinearMove`, `clearance`, `intermezzo`, `attraction`, `deflection`, `interference`, the mate patterns
> (`smotheredMate`, `backRankMate`, `anastasiaMate`, `hookMate`, `arabianMate`, `bodenMate`,
> `doubleBishopMate`, `dovetailMate`), the endgames (`pawnEndgame`, `queenEndgame`,
> `rookEndgame`, `bishopEndgame`, `knightEndgame`, `queenRookEndgame`), `zugzwang` (with probes), `doubleCheck`,
> `advancedPawn`, `attackingF2F7`, `castling`, `enPassant`, `promotion`, `underPromotion`,
> the goals (`crushing`, `advantage`, `equality`, which need `finalEvaluation`) and the
> lengths (`oneMove`, `short`, `long`, `veryLong`). `overloading` is not ported.
> Each detector follows `cook.py`, quirks included; `zugzwang` follows `zugzwang.py` but
> takes the engine evaluations as input. The API may still change before 1.0.

## Installation

Not published on pub.dev yet; depend on it from GitHub:

```yaml
dependencies:
  chess_line_tagger:
    git:
      url: https://github.com/vimarisoft/chess_line_tagger.git
      ref: v0.1.0
```


## Usage

```dart
import 'package:chess_line_tagger/chess_line_tagger.dart';

final result = tagLine(TacticalLine.uci(
  'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', // before move 0
  ['f2f3', 'e7e5', 'g2g4', 'd8h4'],
));

result.has(PuzzleTheme.mateIn2); // true
result.themes; // Map<PuzzleTheme, List<Evidence>>
result.error; // set if a move could not be played
```

A line is a FEN plus moves, in UCI (`TacticalLine.uci`) or SAN (`TacticalLine.san`).

* **Move 0** creates the problem, normally a mistake by the side to move in the FEN.
* The side that does *not* move in the FEN is the point of view (pov). It plays the
  odd-indexed moves and is assumed to find the best move every time, against the
  best defense. The library does not check this; themes of a line that breaks the
  assumption are not meaningful.
* Lines with fewer than two playable moves get no themes.
* A move that is illegal or cannot be parsed does not throw: the line is classified up to
  the previous move and `TagResult.error` says what failed. An invalid FEN throws a
  `FormatException`.

### Optional inputs

* `finalEvaluation` (centipawns or mate, from White's point of view): enables
  `crushing`, `advantage` and `equality` for lines that do not end in checkmate.
* `zugzwangProbes`: one pair of evaluations per pov move, with gaps allowed: the
  position after that move (opponent to move) as is, and with the turn passed.
  Probes are only needed when the position is not check and the opponent has at
  most 15 legal moves. Enables `zugzwang`.

Without them those themes are not emitted.

### Evidence and metadata

Each theme comes with `Evidence`: the index of the move in the line (`null` for themes
that describe the whole line) and the key squares. Every `PuzzleTheme` also has a `group`
(as on the Lichess themes page) and a `level` (position, move, sequence, result or
descriptor). The relations the original tagger enforces are exposed as data:
`themeExclusions` (themes that never appear together) and `themeImplications` (`mateIn2`
implies `mate`, `underPromotion` implies `promotion`).

## Layout

```
lib/chess_line_tagger.dart        public API
lib/src/model/               themes, input and output types, relations
lib/src/core/                internal: parsed line context, move parsing
lib/src/themes/              detectors and their registry (evaluation order matters)
test/                        unit tests and golden lines from lichess-puzzler
tool/gen_fixtures.py         regenerates test/fixtures/lines.json with the original cook.py
```

## Tests

```
dart pub get
dart analyze
dart test
```

`test/fixtures/lines.json` holds the lines of lichess-puzzler's `tagger/test.py`, replayed
by python-chess (final FEN, SAN) and tagged by the original `cook.py`; the tests check that
every implemented theme matches those tags. Each line also comes with its mirror image
(colors swapped, board flipped), so both sides are tested as pov. `test/fixtures/facts.json`
holds what the original `util.py` and python-chess compute (defenders, pins, pseudo-legal
moves, trapped pieces, legal move counts) for every piece of every position of those lines. To regenerate
both see the header of `tool/gen_fixtures.py`.

## AI assistance

This port was written mainly by [Claude](https://claude.ai) (Anthropic),
and the author guided the API design and reviews and maintains the result.
Many thanks to Claude for the work.

## License

AGPL-3.0, see `LICENSE`. This library is derived from lichess-puzzler (AGPL-3.0)
and depends on dartchess (GPL-3.0). See `NOTICE`.
