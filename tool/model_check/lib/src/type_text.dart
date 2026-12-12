import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Writes a type as the model does: without `?` (the summary of the class
/// says when a value may be absent) and with the name of its typedef.
String typeText(DartType type) {
  final alias = type.alias;
  // A typedef of a function only shortens it: the model writes it whole.
  if (alias != null && type is! FunctionType) {
    return _withArguments(alias.element.name!, alias.typeArguments);
  }
  return _expanded(type);
}

/// The type a typedef stands for, without the name of the typedef.
String expandedTypeText(DartType type) => _expanded(type);

String _expanded(DartType type) => switch (type) {
  InterfaceType() => _withArguments(type.element.name!, type.typeArguments),
  TypeParameterType() => type.element.name!,
  RecordType() => _record(type),
  FunctionType() =>
    '${typeText(type.returnType)} Function(${type.formalParameters.map((p) => typeText(p.type)).join(', ')})',
  VoidType() => 'void',
  DynamicType() => 'dynamic',
  _ => type.getDisplayString().replaceAll('?', ''),
};

String _withArguments(String name, List<DartType> arguments) =>
    arguments.isEmpty ? name : '$name<${arguments.map(typeText).join(', ')}>';

String _record(RecordType type) {
  final positional = type.positionalFields.map((f) => typeText(f.type));
  final named = type.namedFields.map((f) => '${typeText(f.type)} ${f.name}');
  return '(${[...positional, if (named.isNotEmpty) '{${named.join(', ')}}'].join(', ')})';
}

/// The elements a type names, its arguments included.
Iterable<Element> elementsOf(DartType? type) sync* {
  if (type == null) return;
  final alias = type.alias;
  if (alias != null) {
    yield alias.element;
    yield* alias.typeArguments.expand(elementsOf);
  }
  switch (type) {
    case InterfaceType():
      yield type.element;
      yield* type.typeArguments.expand(elementsOf);
    case RecordType():
      yield* type.positionalFields.expand((f) => elementsOf(f.type));
      yield* type.namedFields.expand((f) => elementsOf(f.type));
    case FunctionType():
      yield* elementsOf(type.returnType);
      yield* type.formalParameters.expand((p) => elementsOf(p.type));
  }
}
