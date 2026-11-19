import 'package:dartchess/dartchess.dart';
import 'package:meta/meta.dart';

import 'puzzle_theme.dart';

/// Where a theme was found in a line.
@immutable
final class Evidence {
  /// Creates evidence for [moveIndex] with the key [squares].
  const Evidence({this.moveIndex, this.squares = const []});

  /// Index of the move in the line, or `null` when the theme describes the
  /// whole line (`mateIn2`, `short`, ...).
  final int? moveIndex;

  /// Key squares of the pattern.
  final List<Square> squares;

  @override
  String toString() => 'Evidence(move: $moveIndex, squares: '
      '${squares.map((s) => s.name).join(',')})';
}

/// Why a move of a line could not be used.
enum LineErrorKind {
  /// A UCI string is not well formed.
  invalidNotation,

  /// A UCI move is well formed but not legal in its position.
  illegalMove,

  /// A SAN move could not be resolved: it is garbage, ambiguous or illegal.
  unresolvedSan,
}

/// The first move of a line that could not be played.
///
/// The line is classified up to the move before it.
@immutable
final class LineError {
  /// Creates an error for the move at [moveIndex].
  const LineError({
    required this.moveIndex,
    required this.kind,
    required this.input,
  });

  /// Index of the offending move.
  final int moveIndex;

  /// The kind of failure.
  final LineErrorKind kind;

  /// The move text as given.
  final String input;

  @override
  String toString() => 'LineError(move $moveIndex "$input": ${kind.name})';
}

/// The themes found in a line.
@immutable
final class TagResult {
  /// Creates a result; [themes] is copied and made unmodifiable.
  TagResult({required Map<PuzzleTheme, List<Evidence>> themes, this.error})
      : themes = Map.unmodifiable(themes);

  /// Each theme found, with its evidence, in detection order.
  final Map<PuzzleTheme, List<Evidence>> themes;

  /// Set when a move could not be played; the themes cover the moves before.
  final LineError? error;

  /// The themes found, in detection order.
  Iterable<PuzzleTheme> get tags => themes.keys;

  /// Whether [theme] was found.
  bool has(PuzzleTheme theme) => themes.containsKey(theme);
}
