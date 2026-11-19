// ignore_for_file: avoid_print
import 'package:chess_line_tagger/chess_line_tagger.dart';

void main() {
  // Move 0 (f3) is White's mistake; Black, the pov, plays moves 1 and 3.
  final line = TacticalLine.uci(
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
    ['f2f3', 'e7e5', 'g2g4', 'd8h4'],
  );

  final result = tagLine(line);
  for (final entry in result.themes.entries) {
    print('${entry.key.name}: ${entry.value}');
  }
  final error = result.error;
  if (error != null) print('The line stopped early: $error');
}
