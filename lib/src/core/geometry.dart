import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';

/// Number of king steps between two squares.
int squareDistance(Square a, Square b) => math.max(
      (a.file.value - b.file.value).abs(),
      (a.rank.value - b.rank.value).abs(),
    );

/// The squares at most one king step away from [square], [square] excluded.
Iterable<Square> neighbors(Square square) sync* {
  for (var df = -1; df <= 1; df++) {
    for (var dr = -1; dr <= 1; dr++) {
      final file = square.file.value + df;
      final rank = square.rank.value + dr;
      if ((df != 0 || dr != 0) &&
          file >= 0 &&
          file < 8 &&
          rank >= 0 &&
          rank < 8) {
        yield Square.fromCoords(File(file), Rank(rank));
      }
    }
  }
}
