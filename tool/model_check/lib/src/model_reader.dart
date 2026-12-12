import 'dart:convert';
import 'dart:io';

import 'facts.dart';

/// Reads the facts of `docs/diagrams/class-model.json`.
class ModelReader {
  ModelReader(File file, {required String shownAs})
    : this.text(file.readAsStringSync(), shownAs: shownAs);

  ModelReader.text(String text, {required String shownAs})
    : _json = jsonDecode(text) as Map<String, Object?>,
      _lines = _LineFinder(const LineSplitter().convert(text), shownAs);

  final Map<String, Object?> _json;
  final _LineFinder _lines;

  List<DeclarationFact> read() => [
    for (final c in _maps(_json['classes'])) _class(c),
    for (final r in _maps(_json['records'])) _record(r),
  ];

  DeclarationFact _class(Map<String, Object?> c) {
    final name = c['name']! as String;
    final relations = _maps(c['relations']);
    final bind = relations.where((r) => r['type'] == 'bind').firstOrNull;
    return DeclarationFact(
      name: name,
      kind: bind == null
          ? _kind(c['kind']! as String)
          : DeclarationKind.bindKind,
      package: c['package']! as String,
      folder: c['folder']! as String,
      place: _lines.declaration(name),
      typeParameters: [
        for (final p in _maps(c['typeParameters']))
          TypeParameterFact(p['name']! as String, p['bound'] as String?),
      ],
      supertypes: [
        for (final r in relations)
          if (r['type'] case 'generalization' || 'realization')
            SupertypeFact(
              (r['targetType'] ?? r['target'])! as String,
              isExtends: r['type'] == 'generalization',
            ),
      ],
      attributes: [
        for (final a in _maps(c['attributes']))
          AttributeFact(
            name: a['name']! as String,
            type: a['type']! as String,
            isStatic: a['static'] == true,
            place: _lines.member(name, a['name']! as String),
          ),
      ],
      operations: [
        for (final o in _maps(c['operations']))
          OperationFact(
            name: o['name']! as String,
            parameters: [
              for (final p in _maps(o['parameters']))
                ParameterFact(p['name']! as String, p['type']! as String),
            ],
            returns: o['returns'] as String?,
            visibilities: {
              Visibility.values.byName(o['visibility']! as String),
            },
            isStatic: o['static'] == true,
            isConstructor: o['kind'] == 'constructor' || o['kind'] == 'factory',
            typeParameters: [
              for (final p
                  in (o['typeParameters'] as List<Object?>?) ??
                      const <Object?>[])
                p is Map<String, Object?> ? p['name']! as String : p! as String,
            ],
            place: _lines.member(name, o['name']! as String),
          ),
      ],
      literals: ((c['literals'] as List<Object?>?) ?? const <Object?>[])
          .cast<String>(),
      links: [
        for (final r in relations)
          if (r['type'] case 'association' || 'aggregation' || 'composition')
            LinkFact(
              target: r['target']! as String,
              role: r['role'] as String?,
              label: r['label'] as String?,
              isMany: switch (r['multiplicity']) {
                final String m => m.contains('*'),
                _ => null,
              },
              place: _lines.relation(name, r['target']! as String),
            ),
      ],
      boundType: bind?['targetType'] as String?,
    );
  }

  DeclarationFact _record(Map<String, Object?> r) {
    final written = r['name']! as String;
    final open = written.indexOf('<');
    final name = open < 0 ? written : written.substring(0, open);
    return DeclarationFact(
      name: name,
      kind: DeclarationKind.recordKind,
      package: r['package'] as String? ?? '(no package)',
      folder: r['folder']! as String,
      place: _lines.declaration(written),
      typeParameters: [
        if (open >= 0)
          for (final p in splitTypes(
            written.substring(open + 1, written.length - 1),
          ))
            TypeParameterFact(p, null),
      ],
      fields: _fields(r['fields']! as String),
    );
  }

  /// The fields of `({int slot, Coordinate at})`.
  static List<ParameterFact> _fields(String written) {
    final inner = written.replaceAll(RegExp(r'^\(\{?|\}?\)$'), '');
    return [
      for (final field in splitTypes(inner))
        ParameterFact(
          field.substring(field.lastIndexOf(' ') + 1),
          field.substring(0, field.lastIndexOf(' ')),
        ),
    ];
  }

  static DeclarationKind _kind(String kind) => switch (kind) {
    'interface' => DeclarationKind.interfaceKind,
    'abstract' => DeclarationKind.abstractKind,
    'sealed' => DeclarationKind.sealedKind,
    'enum' => DeclarationKind.enumKind,
    _ => DeclarationKind.classKind,
  };

  static Iterable<Map<String, Object?>> _maps(Object? list) =>
      ((list as List<Object?>?) ?? const <Object?>[])
          .cast<Map<String, Object?>>();
}

/// Splits `A, Map<B, C>, D` at the commas outside any bracket.
List<String> splitTypes(String text) {
  final out = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if ('<({['.contains(ch)) depth++;
    if ('>)}]'.contains(ch)) depth--;
    if (ch == ',' && depth == 0) {
      out.add(text.substring(start, i).trim());
      start = i + 1;
    }
  }
  final last = text.substring(start).trim();
  if (last.isNotEmpty) out.add(last);
  return out;
}

/// Finds the line of a class, a member or a relation in the JSON file, which
/// is written with two spaces per level.
class _LineFinder {
  _LineFinder(this._lines, this._file);

  final List<String> _lines;
  final String _file;
  late final Map<String, int> _declarations = {
    for (var i = _lines.length - 1; i >= 0; i--)
      if (RegExp(r'^ {6}"name": "(.*)",?$').firstMatch(_lines[i])
          case final match?)
        match.group(1)!: i,
  };

  Place declaration(String name) =>
      Place(_file, (_declarations[name] ?? 0) + 1);

  Place member(String declaration, String name) =>
      _within(declaration, RegExp('^ {10}"name": "${RegExp.escape(name)}"'));

  Place relation(String declaration, String target) => _within(
    declaration,
    RegExp('^ {10}"target": "${RegExp.escape(target)}"'),
  );

  Place _within(String declaration, RegExp pattern) {
    final start = _declarations[declaration] ?? 0;
    for (
      var i = start + 1;
      i < _lines.length && _lines[i] != '    },' && _lines[i] != '    }';
      i++
    ) {
      if (pattern.hasMatch(_lines[i])) return Place(_file, i + 1);
    }
    return Place(_file, start + 1);
  }
}
