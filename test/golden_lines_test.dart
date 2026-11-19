import 'dart:convert';
import 'dart:io';

import 'package:chess_line_tagger/chess_line_tagger.dart';
import 'package:chess_line_tagger/src/core/line_context.dart';
import 'package:test/test.dart';

/// Lines from lichess-puzzler's tagger/test.py, replayed by python-chess.
/// Regenerate with tool/gen_fixtures.py.
List<Map<String, Object?>> loadCases() {
  final json = jsonDecode(File('test/fixtures/lines.json').readAsStringSync())
      as Map<String, Object?>;
  return (json['cases']! as List<Object?>).cast<Map<String, Object?>>();
}

void main() {
  final cases = loadCases();

  test('the fixtures are loaded', () {
    expect(cases.length > 100, isTrue);
  });

  group('UCI lines reach the python-chess final position', () {
    for (final c in cases) {
      final id = c['id']! as String;
      test(id, () {
        final moves = (c['moves']! as List<Object?>).cast<String>();
        final ctx =
            LineContext.parse(TacticalLine.uci(c['fen']! as String, moves));
        expect(ctx.error, isNull);
        expect(ctx.moves.map((m) => m.uci), moves);
        expect(ctx.finalPosition.fen, c['finalFen']);
      });
    }
  });

  group('SAN lines resolve to the same moves', () {
    for (final c in cases) {
      final id = c['id']! as String;
      test(id, () {
        final san = (c['san']! as List<Object?>).cast<String>();
        final ctx =
            LineContext.parse(TacticalLine.san(c['fen']! as String, san));
        expect(ctx.error, isNull);
        expect(ctx.moves.map((m) => m.uci), c['moves']);
        expect(ctx.finalPosition.fen, c['finalFen']);
      });
    }
  });
}
