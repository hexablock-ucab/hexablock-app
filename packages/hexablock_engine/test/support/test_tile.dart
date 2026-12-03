import 'package:hexablock_engine/hexablock_engine.dart';

/// A cell content of no variant (C-23c): an integer that merges with an equal
/// one into their sum.
///
/// It shows that the board and the rules depend on no variant's cell type.
/// It defines `==` because the tests compare board contents.
class TestTile implements IMergeable<TestTile> {
  /// A tile that holds [value].
  TestTile(this._value);

  final int _value;

  @override
  bool canMergeWith(TestTile other) => other._value == _value;

  @override
  TestTile mergedWith(TestTile other) => TestTile(_value + other._value);

  @override
  bool operator ==(Object other) => other is TestTile && other._value == _value;

  @override
  int get hashCode => _value.hashCode;

  @override
  String toString() => 'TestTile($_value)';
}
