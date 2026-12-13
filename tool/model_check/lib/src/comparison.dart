import 'difference.dart';
import 'exceptions.dart';
import 'facts.dart';

/// Compares the facts of the model with the facts of the code, both ways.
class Comparison {
  Comparison({
    required Iterable<DeclarationFact> model,
    required Iterable<DeclarationFact> code,
    required this._exceptions,
    required this.exceptionsFile,
  }) : _model = {for (final d in model) d.name: d},
       _code = {for (final d in code) d.name: d};

  final Map<String, DeclarationFact> _model;
  final Map<String, DeclarationFact> _code;
  final ModelExceptions _exceptions;

  /// The file to name when an exception is out of date.
  final String exceptionsFile;

  List<Difference> differences() {
    final out = <Difference>[
      for (final m in _model.values)
        if (_code[m.name] case final c?)
          ..._declaration(m, c)
        else
          _difference(
            'missing-in-code',
            m.name,
            'the model has it and no file of ${m.package} declares it',
            m.place,
          ),
      for (final c in _code.values)
        if (c.isRequired &&
            !_model.containsKey(c.name) &&
            !_exceptions.covers(c.name))
          _difference(
            'missing-in-model',
            c.name,
            'the code declares it and the model does not have it; add it, or add it to $exceptionsFile with the reason',
            c.place,
          ),
      for (final name in _exceptions.names)
        if (_model.containsKey(name) || !_code.containsKey(name))
          _difference(
            'stale-exception',
            name,
            _model.containsKey(name)
                ? 'the model has it now; remove the exception'
                : 'no class of the code has this name; remove the exception',
            Place(exceptionsFile, 1),
          ),
    ]..sort();
    return out;
  }

  Iterable<Difference> _declaration(
    DeclarationFact m,
    DeclarationFact c,
  ) sync* {
    if (m.package != c.package || m.folder != c.folder) {
      yield _difference(
        'place',
        m.name,
        'the model puts it in ${m.package}/${m.folder}; the code is in ${c.package}/${c.folder}',
        c.place,
      );
    }
    if (m.kind != c.kind) {
      yield _difference(
        'kind',
        m.name,
        'the model says ${_kindName(m.kind)}; the code says ${_kindName(c.kind)}',
        c.place,
      );
      return;
    }
    yield* _typeParameters(m, c);
    if (m.boundType != c.boundType) {
      yield _difference(
        'bind',
        m.name,
        'the model binds ${m.boundType}; the code binds ${c.boundType}',
        c.place,
      );
    }
    yield* _lists('literals', m, c, m.literals, c.literals);
    // The named fields of a Dart record have no order.
    yield* _lists(
      'fields',
      m,
      c,
      [for (final f in m.fields) '$f']..sort(),
      [for (final f in c.fields) '$f']..sort(),
    );
    yield* _supertypes(m, c);
    yield* _attributes(m, c);
    yield* _operations(m, c);
    for (final link in m.links) {
      yield* _link(link, m, c);
    }
  }

  Iterable<Difference> _typeParameters(
    DeclarationFact m,
    DeclarationFact c,
  ) sync* {
    final inModel = [for (final t in m.typeParameters) '$t'];
    // The name of a record in the model has no place for a bound.
    final inCode = [
      for (final t in c.typeParameters)
        m.kind == DeclarationKind.recordKind ? t.name : '$t',
    ];
    if (!_same(inModel, inCode)) {
      yield _difference(
        'type-parameters',
        m.name,
        'the model has <${inModel.join(', ')}>; the code has <${inCode.join(', ')}>',
        c.place,
      );
    }
  }

  Iterable<Difference> _lists(
    String kind,
    DeclarationFact m,
    DeclarationFact c,
    List<String> inModel,
    List<String> inCode,
  ) sync* {
    if (!_same(inModel, inCode)) {
      yield _difference(
        kind,
        m.name,
        'the model has ${_list(inModel)}; the code has ${_list(inCode)}',
        c.place,
      );
    }
  }

  Iterable<Difference> _supertypes(DeclarationFact m, DeclarationFact c) sync* {
    final inModel = {for (final s in m.supertypes) '$s'};
    final inCode = {for (final s in c.supertypes) '$s'};
    for (final s in inModel.difference(inCode)) {
      yield _difference(
        'supertype',
        m.name,
        'the model says it $s; the code does not',
        c.place,
      );
    }
    for (final s in inCode.difference(inModel)) {
      yield _difference(
        'supertype',
        m.name,
        'the code says it $s; the model does not',
        m.place,
      );
    }
  }

  Iterable<Difference> _attributes(DeclarationFact m, DeclarationFact c) sync* {
    final inModel = {for (final a in m.attributes) a.name: a};
    // The State of a screen may keep a field named like one of the screen:
    // the one the model must have counts.
    final inCode = {
      for (final a in c.attributes)
        if (!a.isRequired) a.name: a,
      for (final a in c.attributes)
        if (a.isRequired) a.name: a,
    };
    for (final a in inModel.values) {
      final other = inCode[a.name];
      final subject = '${m.name}.${a.name}';
      if (other == null) {
        yield _difference(
          'attribute-missing-in-code',
          subject,
          'the model has the attribute ${a.name} : ${a.type}; ${c.place} has no such field',
          a.place,
        );
        continue;
      }
      if (a.type != other.type) {
        yield _difference(
          'attribute-type',
          subject,
          'the model says ${a.type}; the code says ${other.type}',
          other.place,
        );
      }
      if (a.isStatic != other.isStatic) {
        yield _difference(
          'attribute-static',
          subject,
          '${a.isStatic ? 'static' : 'not static'} in the model; the opposite in the code',
          other.place,
        );
      }
    }
    for (final a in inCode.values) {
      final subject = '${m.name}.${a.name}';
      if (a.isWritable) {
        yield _difference(
          'attribute-writable',
          subject,
          'a public field that is not final: another class can change it. Make it private and give it a query',
          a.place,
        );
      }
      if (a.isRequired && !inModel.containsKey(a.name)) {
        yield _difference(
          'attribute-missing-in-model',
          subject,
          'the code has the field ${a.name} : ${a.type}; the model does not',
          a.place,
        );
      }
    }
  }

  Iterable<Difference> _operations(DeclarationFact m, DeclarationFact c) sync* {
    final inModel = {for (final o in m.operations) o.name: o};
    // A private helper may share its name, without the underscore, with a
    // public operation: the public one counts.
    final inCode = {
      for (final o in c.operations)
        if (!o.visibilities.contains(Visibility.public)) o.name: o,
      for (final o in c.operations)
        if (o.visibilities.contains(Visibility.public)) o.name: o,
    };
    for (final o in inModel.values) {
      final other = inCode[o.name];
      final subject = '${m.name}.${o.name}';
      if (other == null) {
        yield _difference(
          'operation-missing-in-code',
          subject,
          'the model has ${o.signature}; ${c.place} does not declare it',
          o.place,
        );
        continue;
      }
      if (o.signature != other.signature) {
        yield _difference(
          'signature',
          subject,
          'the model says ${o.signature}; the code says ${other.signature}',
          other.place,
        );
      }
      if (o.isStatic != other.isStatic) {
        yield _difference(
          'operation-static',
          subject,
          '${o.isStatic ? 'static' : 'not static'} in the model; the opposite in the code',
          other.place,
        );
      }
      if (o.visibilities.intersection(other.visibilities).isEmpty) {
        yield _difference(
          'visibility',
          subject,
          'the model says ${o.visibilities.single.name}; the code says ${other.visibilities.map((v) => v.name).join(' or ')}',
          other.place,
        );
      }
    }
    for (final o in inCode.values) {
      if (o.isRequired && !inModel.containsKey(o.name)) {
        yield _difference(
          'operation-missing-in-model',
          '${m.name}.${o.name}',
          'the code has ${o.signature}; the model does not',
          o.place,
        );
      }
    }
  }

  /// A relation with a role is a field of that name whose type names the
  /// target. One with a label is a use: the code creates the target or
  /// refers to it.
  Iterable<Difference> _link(
    LinkFact link,
    DeclarationFact m,
    DeclarationFact c,
  ) sync* {
    final subject = '${m.name} → ${link.target}';
    if (link.role case final role?) {
      final field = c.attributes.where((a) => a.name == role).firstOrNull;
      if (field == null) {
        yield _difference(
          'relation',
          subject,
          'the model has the role $role; the code has no field with that name',
          link.place,
        );
      } else if (!_names(field.type).contains(link.target)) {
        yield _difference(
          'relation',
          subject,
          'the field $role is ${field.type}, which does not name ${link.target}',
          field.place,
        );
      } else if (link.isMany case final isMany?
          when isMany != _isCollection(field.type)) {
        yield _difference(
          'multiplicity',
          subject,
          'the model says ${isMany ? 'many' : 'one'} for $role; the code has ${field.type}',
          field.place,
        );
      }
    } else if (link.label == 'creates') {
      if (!c.creates.contains(link.target)) {
        yield _difference(
          'relation',
          subject,
          'the model says it creates ${link.target}; the code calls no constructor of it',
          link.place,
        );
      }
    } else if (!c.uses.contains(link.target)) {
      yield _difference(
        'relation',
        subject,
        'the model says it ${link.label ?? 'knows'} ${link.target}; the code never refers to it',
        link.place,
      );
    }
  }

  static Set<String> _names(String type) => {
    for (final match in RegExp(r'\w+').allMatches(type)) match.group(0)!,
  };

  static bool _isCollection(String type) =>
      RegExp(r'^(List|Set|Iterable|Map|Queue)<').hasMatch(type);

  static bool _same(List<String> a, List<String> b) =>
      a.length == b.length && a.indexed.every((e) => b[e.$1] == e.$2);

  static String _list(List<String> values) =>
      values.isEmpty ? 'none' : values.join(', ');

  static String _kindName(DeclarationKind kind) => switch (kind) {
    DeclarationKind.classKind => 'class',
    DeclarationKind.interfaceKind => 'interface',
    DeclarationKind.abstractKind => 'abstract class',
    DeclarationKind.sealedKind => 'sealed class',
    DeclarationKind.enumKind => 'enum',
    DeclarationKind.bindKind => 'typedef («bind»)',
    DeclarationKind.recordKind => 'record',
  };

  static Difference _difference(
    String kind,
    String subject,
    String message,
    Place place,
  ) => Difference(kind: kind, subject: subject, message: message, place: place);
}
