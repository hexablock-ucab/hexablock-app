import '../geometry/coordinate.dart';

/// A variant event, sent to the listeners inside the `StateChange` of a move
/// (the message of the Observer, not a participant; C-06, C-19c, FR-09).
///
/// Immutable. Each subclass answers [kind], a kebab-case key
/// (`lines-cleared`) that the sound map and the presenters use, and passes
/// the cells it affects, in order, to this constructor. Nobody checks the
/// class of an event.
abstract class GameEvent {
  /// Keeps the [cells] the event affects, in order; only subclasses call it.
  GameEvent(List<Coordinate> cells) : _cells = List.unmodifiable(cells);

  final List<Coordinate> _cells;

  /// The cells the event affects, in order.
  List<Coordinate> get cells => _cells;

  /// The kebab-case key of the event.
  String get kind;

  @override
  String toString() => '$kind$_cells';
}
