import 'core/line_context.dart';
import 'model/tactical_line.dart';
import 'model/tag_result.dart';
import 'themes/detector.dart';
import 'themes/registry.dart';

/// Classifies [line] with Lichess puzzle themes.
///
/// A move that cannot be played does not throw: the line is classified up to
/// the previous move and [TagResult.error] describes the failure.
///
/// Throws a [FormatException] if [TacticalLine.fen] is not a valid position.
TagResult tagLine(TacticalLine line) {
  final context = LineContext.parse(line);
  return TagResult(
    themes: runDetectors(context, detectors),
    error: context.error,
  );
}
