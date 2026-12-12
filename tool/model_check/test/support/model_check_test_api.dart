import 'dart:convert';
import 'dart:io';

import 'package:hexablock_model_check/model_check.dart';
import 'package:test/test.dart';

/// Testing API of the check: writes a minimal project in a temporary folder,
/// compares it with a minimal model and asserts the differences.
class ModelCheckTestApi {
  final Directory _repository = Directory.systemTemp.createTempSync(
    'model_check',
  );
  final List<Map<String, Object?>> _classes = [];
  final List<Map<String, Object?>> _records = [];
  final Map<String, String> _exceptions = {};
  bool _hasWidgets = false;
  List<Difference> _differences = const [];

  static const _package = 'game';

  void dispose() => _repository.deleteSync(recursive: true);

  /// A Dart file of the project, with its path inside `lib/src`.
  void givenCode(String path, String source) {
    File('${_repository.path}/lib/src/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(source);
  }

  void givenModelClass(
    String name, {
    String kind = 'class',
    String folder = 'core',
    List<Map<String, Object?>> typeParameters = const [],
    Map<String, String> attributes = const {},
    List<Map<String, Object?>> operations = const [],
    List<String> literals = const [],
    List<Map<String, Object?>> relations = const [],
  }) {
    _classes.add({
      'name': name,
      'kind': kind,
      'package': _package,
      'folder': folder,
      'typeParameters': typeParameters,
      'attributes': [
        for (final MapEntry(:key, :value) in attributes.entries)
          {
            'name': key,
            'type': value,
            'visibility': 'private',
            'static': false,
          },
      ],
      'operations': operations,
      'literals': literals,
      'relations': relations,
    });
  }

  void givenModelRecord(String name, String fields) => _records.add({
    'name': name,
    'fields': fields,
    'package': _package,
    'folder': 'core',
  });

  void givenException(String name) => _exceptions[name] = 'a reason';

  /// The project also holds widgets, as the app does.
  void givenProjectWithWidgets() => _hasWidgets = true;

  static Map<String, Object?> constructor(
    String name, [
    Map<String, String> parameters = const {},
  ]) => operation(
    name,
    parameters: parameters,
    returns: null,
    kind: 'constructor',
  );

  static Map<String, Object?> operation(
    String name, {
    Map<String, String> parameters = const {},
    String? returns = 'void',
    String visibility = 'public',
    String kind = 'command',
    bool isStatic = false,
  }) => {
    'name': name,
    'parameters': [
      for (final MapEntry(:key, :value) in parameters.entries)
        {'name': key, 'type': value},
    ],
    'returns': returns,
    'visibility': visibility,
    'static': isStatic,
    'kind': kind,
  };

  static Map<String, Object?> relation(
    String type,
    String target, {
    String? targetType,
    String? role,
    String? label,
    String? multiplicity,
  }) => {
    'type': type,
    'target': target,
    'targetType': targetType ?? target,
    'role': role,
    'label': label,
    'multiplicity': multiplicity,
  };

  Future<void> whenCompared() async {
    final text = const JsonEncoder.withIndent('  ')
        .convert({'classes': _classes, 'records': _records});
    final code = await CodeReader(
      repository: _repository.resolveSymbolicLinksSync(),
      roots: [
        SourceRoot(package: _package, path: 'lib', hasWidgets: _hasWidgets),
      ],
    ).read();
    _differences = Comparison(
      model: ModelReader.text(text, shownAs: 'model.json').read(),
      code: code,
      exceptions: ModelExceptions(_exceptions),
      exceptionsFile: 'exceptions.json',
    ).differences();
  }

  void thenTheyAgree() => expect(_differences.map((d) => '$d'), isEmpty);

  /// The only difference is [kind], about [subject], and its message names
  /// every text of [saying].
  void thenTheOnlyDifferenceIs(
    String kind,
    String subject, {
    List<String> saying = const [],
  }) {
    expect(_differences.map((d) => (d.kind, d.subject)), [
      (kind, subject),
    ], reason: _differences.join('\n'));
    for (final text in saying) {
      expect('${_differences.single}', contains(text));
    }
  }
}
