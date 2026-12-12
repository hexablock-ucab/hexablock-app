import '../geometry/coordinate.dart';

/// A variant event, sent to the listeners inside the `StateChange` of a move
/// (the message of the Observer, not a participant; C-06, C-19c, FR-09).
///
/// Immutable. Each subclass answers [kind], a kebab-case key
/// (`lines-cleared`) that the sound map and the presenters use, and passes
/// the cells it affects, in order, to this constructor, and how many units
/// it moved or removed when that matters to whoever shows it (a screen that
/// animates one tile at a time). Nobody checks the class of an event.
abstract class GameEvent {
  /// Keeps the [cells] the event affects, in order, and its [amount]; only
  /// subclasses call it.
  GameEvent(List<Coordinate> cells, {this._amount = 0})
    : _cells = List.unmodifiable(cells);

  final List<Coordinate> _cells;
  final int _amount;

  /// The cells the event affects, in order.
  List<Coordinate> get cells => _cells;

  /// How many units (tiles, pieces) the event moved or removed; 0 when the
  /// event does not count any.
  int get amount => _amount;

  /// The kebab-case key of the event.
  String get kind;

  @override
  String toString() => '$kind$_cells';
}
