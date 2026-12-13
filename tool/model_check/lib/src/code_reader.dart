import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:path/path.dart' as p;

import 'facts.dart';
import 'type_text.dart';

/// The `lib` folder of one package, and the folder its classes hang from in
/// the model (`lib/src` in the packages, `lib` in the app).
class SourceRoot {
  const SourceRoot({
    required this.package,
    required this.path,
    this.hasWidgets = false,
  });

  final String package;

  /// Relative to the repository.
  final String path;

  /// Whether the package also holds low-level widgets, painters and themes,
  /// which the model leaves out (C-11). Only its screens, its interfaces and
  /// what implements one, its plugin drivers (`platform/`) and the files next
  /// to `main.dart` must then be in the model.
  final bool hasWidgets;
}

/// Reads the facts of the Dart code with the resolved AST of the official
/// analyzer, so a type is the one the compiler sees and not a text match.
class CodeReader {
  CodeReader({required String repository, required this.roots})
    : repository = p.normalize(p.absolute(repository));

  final String repository;
  final List<SourceRoot> roots;

  /// Every public class, enum and typedef of the roots. Generated files
  /// (`*.g.dart`) are left out: nobody writes them.
  Future<List<DeclarationFact>> read() async {
    final paths = [
      for (final r in roots) p.normalize(p.join(repository, r.path)),
    ];
    final contexts = AnalysisContextCollection(
      includedPaths: paths,
      sdkPath: _sdkPath(),
    );
    final out = <DeclarationFact>[];
    try {
      for (final (i, root) in roots.indexed) {
        final session = contexts.contextFor(paths[i]).currentSession;
        for (final file in _dartFiles(paths[i])) {
          final library = await session.getResolvedLibrary(file);
          // A part file belongs to its library, which is read on its own.
          if (library is! ResolvedLibraryResult) continue;
          out.addAll(
            _LibraryReader(repository, paths[i], root, library).read(),
          );
        }
      }
    } finally {
      await contexts.dispose();
    }
    return out;
  }

  /// The Dart SDK next to this program, except under `flutter test`, whose
  /// program is not inside an SDK and which says where Flutter is.
  static String? _sdkPath() {
    final flutter = Platform.environment['FLUTTER_ROOT'];
    if (flutter == null) return null;
    final sdk = p.normalize(p.join(flutter, 'bin', 'cache', 'dart-sdk'));
    return Directory(sdk).existsSync() ? sdk : null;
  }

  static List<String> _dartFiles(String root) =>
      Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => p.normalize(f.path))
          .where((f) => f.endsWith('.dart') && !f.endsWith('.g.dart'))
          .toList()
        ..sort();
}

class _LibraryReader {
  _LibraryReader(this._repository, this._root, this._source, this._result);

  final String _repository;
  final String _root;
  final SourceRoot _source;
  final ResolvedLibraryResult _result;

  late final Map<String, _Uses> _usesByDeclaration = _readUses();

  Iterable<DeclarationFact> read() sync* {
    final library = _result.element;
    for (final c in [...library.classes, ...library.enums, ...library.mixins]) {
      if (c.isPrivate || _isGenerated(c.firstFragment)) continue;
      yield _class(c);
    }
    for (final t in library.typeAliases) {
      if (t.isPrivate || _isGenerated(t.firstFragment)) continue;
      yield _alias(t);
    }
  }

  DeclarationFact _class(InterfaceElement c) {
    final name = c.name!;
    // Flutter splits a screen in two: the widget and its private State, which
    // holds build and the fields. The model draws them as one class.
    final state = _stateOf(c);
    final members = [c, ?state];
    final uses = _allUses(name);
    return DeclarationFact(
      name: name,
      kind: _kind(c),
      package: _source.package,
      folder: _folder(c.firstFragment),
      place: _place(c.firstFragment),
      typeParameters: _typeParameters(c.typeParameters),
      supertypes: [
        if (c.supertype case final s? when _isOurs(s.element))
          SupertypeFact(typeText(s), isExtends: true),
        for (final i in [...c.interfaces, ...c.mixins])
          // An interface that implements another one specializes it: UML draws
          // a generalization, although Dart writes `implements`.
          if (_isOurs(i.element))
            SupertypeFact(
              typeText(i),
              isExtends: _kind(c) == DeclarationKind.interfaceKind,
            ),
        // What the State of a screen realizes, the screen realizes.
        for (final i in state?.interfaces ?? const <InterfaceType>[])
          if (_isOurs(i.element)) SupertypeFact(typeText(i), isExtends: false),
      ],
      attributes: [
        for (final m in members) ..._attributes(m, inState: m == state),
      ],
      operations: [
        ..._constructors(
          c.constructors,
          name,
          isInterface: _kind(c) == DeclarationKind.interfaceKind,
        ),
        for (final m in members) ..._operations(m),
      ],
      literals: [
        for (final f in c.fields)
          if (f.isEnumConstant) f.name!,
      ],
      uses: uses.types,
      creates: uses.created,
      isRequired: _playsARole(c),
    );
  }

  bool _playsARole(InterfaceElement c) {
    if (!_source.hasWidgets) return true;
    return c.name!.endsWith('Screen') ||
        _kind(c) == DeclarationKind.interfaceKind ||
        c.allSupertypes.any(
          (s) =>
              _isOurs(s.element) &&
              _kind(s.element) == DeclarationKind.interfaceKind,
        ) ||
        _folder(c.firstFragment) == 'platform' ||
        (_folder(c.firstFragment) == 'lib' &&
            (_isWidget(c) || c.name == 'CompositionRoot'));
  }

  DeclarationFact _alias(TypeAliasElement t) {
    final type = t.aliasedType;
    final bound = type is InterfaceType ? type : null;
    return DeclarationFact(
      name: t.name!,
      kind: type is RecordType
          ? DeclarationKind.recordKind
          : DeclarationKind.bindKind,
      package: _source.package,
      folder: _folder(t.firstFragment),
      place: _place(t.firstFragment),
      typeParameters: _typeParameters(t.typeParameters),
      fields: [
        if (type is RecordType) ...[
          for (final (i, f) in type.positionalFields.indexed)
            ParameterFact('\$${i + 1}', typeText(f.type)),
          for (final f in type.namedFields)
            ParameterFact(f.name, typeText(f.type)),
        ],
      ],
      // The constructor of a bound class is the one of its template, with
      // the arguments in place.
      operations: bound == null
          ? const []
          : _constructors(
              bound.constructors,
              t.name!,
              place: _place(t.firstFragment),
            ).toList(),
      isRequired: !_source.hasWidgets,
      boundType: type is RecordType ? null : expandedTypeText(type),
    );
  }

  Iterable<AttributeFact> _attributes(
    InstanceElement c, {
    required bool inState,
  }) sync* {
    for (final f in c.fields) {
      if (f.isEnumConstant ||
          f.isOriginEnumValues ||
          !(f.isOriginDeclaration || f.isOriginDeclaringFormalParameter)) {
        continue;
      }
      yield AttributeFact(
        name: _bare(f.name!),
        type: typeText(f.type),
        isStatic: f.isStatic,
        place: _place(f.firstFragment),
        // The constants of a class, and what a screen keeps between two
        // frames, are details of its code.
        isRequired: !inState && !f.isStatic,
        isWritable: f.isPublic && f.setter != null && !f.isStatic,
      );
    }
  }

  Iterable<OperationFact> _constructors(
    List<ConstructorElement> constructors,
    String className, {
    bool isInterface = false,
    Place? place,
  }) sync* {
    for (final c in constructors) {
      final name = c.name ?? 'new';
      if (isInterface) continue;
      // `Board._(…)` is how Dart writes a constructor only its library calls.
      final isUnnamed = name == 'new' || name == '_';
      final enclosing = c.enclosingElement;
      final isAbstract = enclosing is ClassElement && enclosing.isAbstract;
      yield OperationFact(
        name: isUnnamed ? className : _bare(name),
        parameters: _parameters(c.formalParameters),
        returns: isUnnamed ? null : typeText(c.returnType),
        visibilities: c.isPrivate
            ? const {Visibility.package, Visibility.private}
            : {Visibility.public, if (isAbstract) Visibility.protected},
        isStatic: !isUnnamed,
        isConstructor: true,
        // An abstract class that takes nothing has no constructor to show.
        isRequired:
            c.isPublic &&
            enclosing is! EnumElement &&
            !(isAbstract && c.formalParameters.isEmpty),
        place:
            place ??
            (c.isOriginImplicitDefault
                ? _place(enclosing.firstFragment)
                : _place(c.firstFragment)),
      );
    }
  }

  Iterable<OperationFact> _operations(InstanceElement c) sync* {
    for (final e in <ExecutableElement>[...c.getters, ...c.methods]) {
      if (c is EnumElement && e.name == 'values') continue;
      final field = e is GetterElement && e.variable.isOriginDeclaration
          ? e.variable
          : null;
      if (field is FieldElement && field.isEnumConstant) continue;
      final isConstant = e.isStatic && field != null;
      // The fields of a widget are the arguments of its constructor, which
      // its State reads: Dart cannot make them private, the model does.
      final isArgument = field != null && _isWidget(c);
      yield OperationFact(
        name: e is MethodElement && e.isOperator
            ? 'operator ${e.name}'
            : _bare(e.name!),
        parameters: _parameters(e.formalParameters),
        returns: typeText(e.returnType),
        visibilities: switch (e) {
          // Private to its file, where its subclasses and its package can be.
          _ when e.isPrivate => const {
            Visibility.package,
            Visibility.private,
            Visibility.protected,
          },
          _ when e.metadata.hasProtected => const {Visibility.protected},
          _ when e.metadata.hasInternal => const {Visibility.package},
          _ => const {Visibility.public},
        },
        isStatic: e.isStatic,
        typeParameters: [for (final t in e.typeParameters) t.name!],
        isRequired:
            e.isPublic &&
            !isConstant &&
            !isArgument &&
            !_overridesForeign(c, e),
        place: _place(e.firstFragment),
      );
    }
  }

  List<ParameterFact> _parameters(List<FormalParameterElement> parameters) => [
    for (final q in parameters)
      // Every widget takes a key; it says nothing about the design.
      if (!(q.name == 'key' && typeText(q.type) == 'Key'))
        ParameterFact(_bare(q.name ?? ''), typeText(q.type)),
  ];

  List<TypeParameterFact> _typeParameters(
    List<TypeParameterElement> parameters,
  ) => [
    for (final t in parameters)
      TypeParameterFact(t.name!, t.bound == null ? null : typeText(t.bound!)),
  ];

  /// Whether [e] overrides a member of a type that this repository does not
  /// write, such as `toString` or `dispose`.
  bool _overridesForeign(InstanceElement c, ExecutableElement e) {
    if (c is! InterfaceElement || e.isStatic) return false;
    return c.allSupertypes.any(
      (s) =>
          !_isOurs(s.element) &&
          (s.element.getMethod(e.name!) != null ||
              s.element.getGetter(e.name!) != null),
    );
  }

  InterfaceElement? _stateOf(InterfaceElement widget) {
    for (final c in widget.library.classes) {
      final parent = c.supertype;
      if (c.isPrivate &&
          parent?.element.name == 'State' &&
          parent!.typeArguments.firstOrNull?.element == widget) {
        return c;
      }
    }
    return null;
  }

  static bool _isWidget(InstanceElement c) =>
      c is InterfaceElement &&
      c.allSupertypes.any((s) => s.element.name == 'Widget');

  static DeclarationKind _kind(InterfaceElement c) => switch (c) {
    EnumElement() => DeclarationKind.enumKind,
    ClassElement(isInterface: true, isAbstract: true) =>
      DeclarationKind.interfaceKind,
    ClassElement(isSealed: true) => DeclarationKind.sealedKind,
    // `abstract final class` only groups static members.
    ClassElement(isAbstract: true, isFinal: false) =>
      DeclarationKind.abstractKind,
    _ => DeclarationKind.classKind,
  };

  /// Whether the source of [e] is in this repository and a person wrote it.
  bool _isOurs(Element e) {
    final fragment = e.firstFragment;
    final file = fragment.libraryFragment?.source.fullName;
    return file != null &&
        p.isWithin(_repository, file) &&
        !file.endsWith('.g.dart') &&
        e.isPublic;
  }

  bool _isGenerated(Fragment f) =>
      f.libraryFragment!.source.fullName.endsWith('.g.dart');

  String _folder(Fragment f) {
    final folder = p.relative(
      p.dirname(f.libraryFragment!.source.fullName),
      from: _root,
    );
    final parts = p.split(folder).where((s) => s != '.').toList();
    if (parts.firstOrNull == 'src') parts.removeAt(0);
    // A file next to main.dart hangs from lib itself.
    return parts.isEmpty ? 'lib' : parts.join('/');
  }

  Place _place(Fragment f) {
    final unit = f.libraryFragment!;
    final line = unit.lineInfo.getLocation(f.nameOffset ?? f.offset).lineNumber;
    return Place(
      p.split(p.relative(unit.source.fullName, from: _repository)).join('/'),
      line,
    );
  }

  static String _bare(String name) =>
      name.startsWith('_') ? name.substring(1) : name;

  /// What [name] uses, together with the private helpers of its file that it
  /// reaches: they are part of how the class works.
  _Uses _allUses(String name) {
    final seen = <String>{};
    final pending = [name];
    final all = _Uses();
    while (pending.isNotEmpty) {
      final next = pending.removeLast();
      if (!seen.add(next)) continue;
      final uses = _usesByDeclaration[next];
      if (uses == null) continue;
      all.types.addAll(uses.types);
      all.created.addAll(uses.created);
      pending.addAll(uses.helpers);
    }
    return all;
  }

  Map<String, _Uses> _readUses() {
    final out = <String, _Uses>{};
    for (final unit in _result.units) {
      for (final d in unit.unit.declarations) {
        for (final element in _declared(d)) {
          final uses = _Uses();
          d.accept(_UseCollector(uses, _result.element));
          out[element] = uses;
        }
      }
    }
    return out;
  }

  static Iterable<String> _declared(CompilationUnitMember d) => switch (d) {
    TopLevelVariableDeclaration() => [
      for (final v in d.variables.variables) v.name.lexeme,
    ],
    _ => [?d.declaredFragment?.name],
  };
}

class _Uses {
  final Set<String> types = {};
  final Set<String> created = {};

  /// The private declarations of the same file that the code refers to.
  final Set<String> helpers = {};
}

/// Collects every type the code of a declaration refers to: the names it
/// writes, the types of what it calls and the classes it creates.
class _UseCollector extends GeneralizingAstVisitor<void> {
  _UseCollector(this._uses, this._library);

  final _Uses _uses;
  final LibraryElement _library;

  @override
  void visitNamedType(NamedType node) {
    _add(node.element);
    super.visitNamedType(node);
  }

  @override
  void visitExpression(Expression node) {
    elementsOf(node.staticType).forEach(_add);
    super.visitExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    _add(element);
    _add(element?.enclosingElement);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _create(node.constructorName);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitConstructorReference(ConstructorReference node) {
    _create(node.constructorName);
    super.visitConstructorReference(node);
  }

  /// A static operation that returns its own class creates it, as a named
  /// constructor does: `LinesState.start(…)`.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final method = node.methodName.element;
    if (method is MethodElement && method.isStatic) {
      final owner = method.enclosingElement;
      if (method.returnType.element == owner && owner?.name != null) {
        _uses.created.add(owner!.name!);
      }
    }
    super.visitMethodInvocation(node);
  }

  void _create(ConstructorName name) {
    // The name written may be a typedef of the class it creates.
    for (final e in [name.type.element, name.element?.enclosingElement]) {
      if (e?.name case final created?) _uses.created.add(created);
    }
  }

  void _add(Element? e) {
    final name = e?.name;
    if (name == null) return;
    if (e is InterfaceElement || e is TypeAliasElement) _uses.types.add(name);
    if (e!.isPrivate &&
        e.library == _library &&
        e.enclosingElement is LibraryElement) {
      _uses.helpers.add(name);
    }
  }
}
