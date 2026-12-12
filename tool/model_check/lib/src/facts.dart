/// What the model and the code both say about a class. `ModelReader` and
/// `CodeReader` build the same facts, so one comparison reads both sides.
library;

/// A place a person can open: a file, relative to the repository, and a line.
class Place {
  const Place(this.file, this.line);

  final String file;
  final int line;

  @override
  String toString() => '$file:$line';
}

/// The kinds of declaration the class model knows.
enum DeclarationKind {
  classKind,
  interfaceKind,
  abstractKind,
  sealedKind,
  enumKind,
  bindKind,
  recordKind,
}

/// UML visibility. Dart only tells public from library-private, so
/// [allows] says which UML visibilities a Dart member can carry.
enum Visibility { public, protected, package, private }

/// A type parameter and its bound, both written without `?`.
class TypeParameterFact {
  const TypeParameterFact(this.name, this.bound);

  final String name;
  final String? bound;

  @override
  String toString() => bound == null ? name : '$name extends $bound';
}

/// A parameter, or a field of a record.
class ParameterFact {
  const ParameterFact(this.name, this.type);

  final String name;
  final String type;

  @override
  String toString() => '$name : $type';
}

class AttributeFact {
  const AttributeFact({
    required this.name,
    required this.type,
    required this.isStatic,
    required this.place,
    this.isRequired = true,
    this.isWritable = false,
  });

  final String name;
  final String type;
  final bool isStatic;
  final Place place;

  /// Whether the other side must have it too. The code has attributes the
  /// model may leave out: the private constants of a class.
  final bool isRequired;

  /// Whether another class could assign it: a public field that is not final.
  final bool isWritable;
}

class OperationFact {
  const OperationFact({
    required this.name,
    required this.parameters,
    required this.returns,
    required this.visibilities,
    required this.isStatic,
    required this.place,
    this.typeParameters = const [],
    this.isConstructor = false,
    this.isRequired = true,
  });

  /// The name of the operation; for an unnamed constructor, the class's.
  final String name;
  final List<ParameterFact> parameters;

  /// The return type, or null for a constructor without a name.
  final String? returns;

  /// The UML visibilities that fit: one in the model, several in the code.
  final Set<Visibility> visibilities;
  final bool isStatic;
  final bool isConstructor;
  final List<String> typeParameters;
  final Place place;

  /// Whether the other side must have it too: not a private helper, nor an
  /// override of a member that Dart or Flutter declares.
  final bool isRequired;

  String get signature {
    final generic = typeParameters.isEmpty
        ? ''
        : '<${typeParameters.join(', ')}>';
    final result = returns == null ? '' : ' : $returns';
    return '$name$generic(${parameters.join(', ')})$result';
  }
}

/// A supertype: `extends` when [isExtends], `implements` otherwise.
class SupertypeFact {
  const SupertypeFact(this.type, {required this.isExtends});

  final String type;
  final bool isExtends;

  @override
  String toString() => '${isExtends ? 'extends' : 'implements'} $type';
}

/// A relation of the model that the code must back with a field or a use.
class LinkFact {
  const LinkFact({
    required this.target,
    required this.role,
    required this.label,
    required this.isMany,
    required this.place,
  });

  final String target;

  /// The attribute that holds the reference, or null when none does.
  final String? role;

  /// How the class works with the target when it holds no reference.
  final String? label;

  /// Whether the multiplicity allows more than one.
  final bool? isMany;
  final Place place;
}

class DeclarationFact {
  const DeclarationFact({
    required this.name,
    required this.kind,
    required this.package,
    required this.folder,
    required this.place,
    this.typeParameters = const [],
    this.supertypes = const [],
    this.attributes = const [],
    this.operations = const [],
    this.literals = const [],
    this.fields = const [],
    this.links = const [],
    this.boundType,
    this.uses = const {},
    this.creates = const {},
    this.isRequired = true,
  });

  final String name;
  final DeclarationKind kind;
  final String package;
  final String folder;
  final Place place;
  final List<TypeParameterFact> typeParameters;
  final List<SupertypeFact> supertypes;
  final List<AttributeFact> attributes;
  final List<OperationFact> operations;

  /// The values of an enum.
  final List<String> literals;

  /// The fields of a record.
  final List<ParameterFact> fields;

  /// The associations, aggregations and compositions (model only).
  final List<LinkFact> links;

  /// The type a typedef binds (`GameEngine<TileColor, …>`).
  final String? boundType;

  /// The names of the types its code refers to (code only).
  final Set<String> uses;

  /// The names of the classes its code calls a constructor of (code only).
  final Set<String> creates;

  /// Whether the model must have it (code only): every class of the three
  /// packages, and the classes of the app that play a role in the design.
  final bool isRequired;
}
