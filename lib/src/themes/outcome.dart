import '../core/line_context.dart';
import '../model/tag_result.dart';

// Goals need the final evaluation; without it no goal is found.
// Thresholds are in centipawns from the pov. `advantage` relies on `crushing`
// being evaluated first, as the exclusions are applied in registry order.

/// The pov is winning by more than 600 centipawns.
Iterable<Evidence> detectCrushing(LineContext context) =>
    _whenPovScore(context, (cp) => cp > 600);

/// The pov is winning by more than 200 centipawns.
Iterable<Evidence> detectAdvantage(LineContext context) =>
    _whenPovScore(context, (cp) => cp > 200);

/// The pov is not winning by more than 200 centipawns.
Iterable<Evidence> detectEquality(LineContext context) =>
    _whenPovScore(context, (cp) => cp <= 200);

Iterable<Evidence> _whenPovScore(
  LineContext context,
  bool Function(int cp) test,
) {
  final evaluation = context.finalEvaluation;
  if (evaluation == null) return const [];
  return test(evaluation.centipawnsFor(context.pov))
      ? const [Evidence()]
      : const [];
}

// Lengths count the playable moves of the line.

/// The line has two moves.
Iterable<Evidence> detectOneMove(LineContext context) =>
    context.moves.length == 2 ? const [Evidence()] : const [];

/// The line has four moves.
Iterable<Evidence> detectShort(LineContext context) =>
    context.moves.length == 4 ? const [Evidence()] : const [];

/// The line has three, five, six or seven moves.
Iterable<Evidence> detectLong(LineContext context) {
  final length = context.moves.length;
  return length > 2 && length < 8 && length != 4
      ? const [Evidence()]
      : const [];
}

/// The line has eight moves or more.
Iterable<Evidence> detectVeryLong(LineContext context) =>
    context.moves.length >= 8 ? const [Evidence()] : const [];
