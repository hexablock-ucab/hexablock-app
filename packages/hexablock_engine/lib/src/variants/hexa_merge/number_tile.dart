import '../../core/errors/invalid_value_error.dart';
import '../../core/rules/mergeable.dart';

/// A numbered tile of Hexa Merge (FR-60, FR-62, C-19a, C-19f, C-32, ADR-0010).
///
/// Always holds a power of two at least 2. Merges only with an equal tile into
/// a tile of double its value.
class NumberTile implements IMergeable<NumberTile> {
  /// Creates a tile with [value]; refuses any value that is not a power of 2
  /// at least 2 (check `tile-value`).
  NumberTile(int value) : _value = value {
    if (value < 2 || (value & (value - 1)) != 0) {
      throw InvalidValueError(
        'tile value $value must be a power of 2 at least 2',
        'tile-value',
      );
    }
  }

  final int _value;

  /// The power-of-two value shown on this tile.
  int get value => _value;

  @override
  bool canMergeWith(NumberTile other) => _value == other._value;

  @override
  NumberTile mergedWith(NumberTile other) {
    if (!canMergeWith(other)) {
      throw StateError('cannot merge $_value with ${other._value}');
    }
    return NumberTile(_value * 2);
  }

  /// Whether this tile has reached or exceeded [target] (FR-64).
  bool reaches(NumberTile target) => _value >= target._value;

  @override
  bool operator ==(Object other) =>
      other is NumberTile && _value == other._value;

  @override
  int get hashCode => _value.hashCode;

  @override
  String toString() => 'NumberTile($_value)';
}
