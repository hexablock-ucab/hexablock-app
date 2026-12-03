import '../errors/invalid_value_error.dart';

/// A cell position as a list of integers (ADR-0004, C-31).
///
/// Immutable and compared by content, because a board keys its cells by it
/// (ADR-0010). Only a topology interprets the numbers; the topology that
/// receives a coordinate checks its length and range (`ITopology.isValid`).
class Coordinate {
  /// Creates a coordinate; it needs at least one component
  /// (check `coordinate-empty`).
  Coordinate(List<int> components)
    : _components = List.unmodifiable(components) {
    if (_components.isEmpty) {
      throw InvalidValueError(
        'a coordinate needs at least one component',
        'coordinate-empty',
      );
    }
  }

  final List<int> _components;

  /// The component at [index], in the order its topology defines.
  int component(int index) => _components[index];

  /// The number of components.
  int get dimension => _components.length;

  @override
  bool operator ==(Object other) {
    if (other is! Coordinate || other.dimension != dimension) {
      return false;
    }
    for (var i = 0; i < dimension; i++) {
      if (other._components[i] != _components[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_components);

  @override
  String toString() => '[${_components.join(', ')}]';
}
