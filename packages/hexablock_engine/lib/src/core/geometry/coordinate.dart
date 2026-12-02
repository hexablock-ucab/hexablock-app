/// A cell position as a list of integers (ADR-0004).
///
/// Immutable and compared by content, because boards and sets key their
/// cells by it (ADR-0010). Only a topology interprets the numbers.
class Coordinate {
  /// Creates a coordinate; it needs at least one component.
  Coordinate(List<int> components)
    : components = List.unmodifiable(components) {
    if (components.isEmpty) {
      throw ArgumentError.value(
        components,
        'components',
        'needs at least one component',
      );
    }
  }

  /// The integers of this position, in the order its topology defines.
  final List<int> components;

  @override
  bool operator ==(Object other) {
    if (other is! Coordinate || other.components.length != components.length) {
      return false;
    }
    for (var i = 0; i < components.length; i++) {
      if (other.components[i] != components[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(components);

  @override
  String toString() => '[${components.join(', ')}]';
}
