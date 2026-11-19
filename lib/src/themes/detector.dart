import '../core/line_context.dart';
import '../model/puzzle_theme.dart';
import '../model/tag_result.dart';
import '../model/theme_relations.dart';

/// Finds one theme in a line; returns no evidence when the theme is absent.
typedef Detector = Iterable<Evidence> Function(LineContext context);

/// Runs [registry] over [context] and returns the themes found.
///
/// Lines with fewer than two playable moves have no pov move and get no
/// themes. A theme is skipped when one already found excludes it.
Map<PuzzleTheme, List<Evidence>> runDetectors(
  LineContext context,
  Map<PuzzleTheme, Detector> registry,
) {
  final found = <PuzzleTheme, List<Evidence>>{};
  if (context.moves.length < 2) return found;

  for (final MapEntry(key: theme, value: detect) in registry.entries) {
    if (found.keys.any((other) => areExclusive(theme, other))) continue;
    final evidence = detect(context).toList(growable: false);
    if (evidence.isNotEmpty) found[theme] = evidence;
  }
  return found;
}
