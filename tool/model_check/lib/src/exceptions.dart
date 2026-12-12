import 'dart:convert';
import 'dart:io';

/// The classes of the code that the model leaves out on purpose, each with
/// its reason (tool/model_check/exceptions.json).
class ModelExceptions {
  ModelExceptions(Map<String, String> reasons)
    : _reasons = Map.unmodifiable(reasons) {
    for (final MapEntry(key: name, value: reason) in _reasons.entries) {
      if (reason.trim().isEmpty) {
        throw FormatException('The exception $name gives no reason.');
      }
    }
  }

  /// Reads `{"classes": [{"name": …, "reason": …}]}`.
  factory ModelExceptions.read(File file) {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final reasons = <String, String>{};
    for (final entry
        in (json['classes']! as List<Object?>).cast<Map<String, Object?>>()) {
      reasons[entry['name']! as String] = entry['reason'] as String? ?? '';
    }
    return ModelExceptions(reasons);
  }

  final Map<String, String> _reasons;

  bool covers(String name) => _reasons.containsKey(name);

  Iterable<String> get names => _reasons.keys;
}
