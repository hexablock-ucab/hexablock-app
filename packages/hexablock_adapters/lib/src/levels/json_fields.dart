/// Reads typed fields of a decoded JSON object for the level mappers.
///
/// A missing field or a field of the wrong type raises a [FormatException]
/// that names the field by its path, such as `payload.par.moves`.
class JsonFields {
  /// Wraps [json], found at `path` in the document (empty for the root).
  const JsonFields(this.json, [this._path = '']);

  /// The decoded object.
  final Map<String, Object?> json;

  /// Where [json] is in the document.
  final String _path;

  String _name(String key) => _path.isEmpty ? key : '$_path.$key';

  Object? _require(String key) {
    if (!json.containsKey(key)) {
      throw FormatException('missing field ${_name(key)}');
    }
    return json[key];
  }

  /// The string at [key].
  String string(String key) {
    final value = _require(key);
    if (value is! String) {
      throw FormatException('${_name(key)} must be a string');
    }
    return value;
  }

  /// The integer at [key].
  int integer(String key) {
    final value = _require(key);
    if (value is! int) {
      throw FormatException('${_name(key)} must be an integer');
    }
    return value;
  }

  /// The object at [key].
  JsonFields object(String key) {
    final value = _require(key);
    if (value is! Map<String, Object?>) {
      throw FormatException('${_name(key)} must be an object');
    }
    return JsonFields(value, _name(key));
  }

  /// The list at [key].
  List<Object?> list(String key) {
    final value = _require(key);
    if (value is! List<Object?>) {
      throw FormatException('${_name(key)} must be a list');
    }
    return value;
  }

  /// The list of objects at [key].
  List<JsonFields> objects(String key) => [
    for (final (i, item) in list(key).indexed)
      if (item is Map<String, Object?>)
        JsonFields(item, '${_name(key)}[$i]')
      else
        throw FormatException('${_name(key)}[$i] must be an object'),
  ];

  /// The list of strings at [key].
  List<String> strings(String key) => [
    for (final (i, item) in list(key).indexed)
      if (item is String)
        item
      else
        throw FormatException('${_name(key)}[$i] must be a string'),
  ];

  /// The list of integer lists at [key], such as a list of cells.
  List<List<int>> integerLists(String key) => [
    for (final (i, item) in list(key).indexed)
      _integers(item, '${_name(key)}[$i]'),
  ];

  /// The integer list at [key], such as one cell.
  List<int> integers(String key) => _integers(_require(key), _name(key));

  static List<int> _integers(Object? value, String name) {
    if (value is! List<Object?>) {
      throw FormatException('$name must be a list of integers');
    }
    return [
      for (final n in value)
        if (n is int)
          n
        else
          throw FormatException('$name must be a list of integers'),
    ];
  }
}
