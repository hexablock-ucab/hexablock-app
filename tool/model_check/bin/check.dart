/// Quality gate: `docs/diagrams/class-model.json` and the Dart code say the
/// same (C-11). Reads the code with the official Dart analyzer and compares
/// it with the model both ways; what each side must have is in
/// `docs/diagrams/README.md`.
///
/// Usage, from the root of the repository and after `flutter pub get`:
///   dart run tool/model_check/bin/check.dart
///
/// Exit code 1 lists every difference with its file and line.
library;

import 'dart:io';

import 'package:hexablock_model_check/model_check.dart';

const _model = 'docs/diagrams/class-model.json';
const _exceptions = 'tool/model_check/exceptions.json';
const _roots = [
  SourceRoot(
    package: 'hexablock_engine',
    path: 'packages/hexablock_engine/lib',
  ),
  SourceRoot(
    package: 'hexablock_application',
    path: 'packages/hexablock_application/lib',
  ),
  SourceRoot(
    package: 'hexablock_adapters',
    path: 'packages/hexablock_adapters/lib',
  ),
  SourceRoot(package: 'app', path: 'app/lib', hasWidgets: true),
];

Future<void> main() async {
  if (!File('.dart_tool/package_config.json').existsSync()) {
    stderr.writeln(
      'Run `flutter pub get` first: the analyzer needs the resolved packages.',
    );
    exit(2);
  }
  final model = ModelReader(File(_model), shownAs: _model).read();
  final code = await CodeReader(
    repository: Directory.current.path,
    roots: _roots,
  ).read();
  final differences = Comparison(
    model: model,
    code: code,
    exceptions: ModelExceptions.read(File(_exceptions)),
    exceptionsFile: _exceptions,
  ).differences();

  if (differences.isEmpty) {
    stdout.writeln(
      'Model and code agree (${model.length} classes and records of the model, ${code.length} of the code).',
    );
    return;
  }
  stderr.writeln('The class model and the code do not agree:\n');
  for (final d in differences) {
    stderr.writeln('  $d');
  }
  stderr.writeln(
    '\n${differences.length} difference(s). Fix the side that is wrong; after a change in the model run `node tool/class-model/generate.mjs`.',
  );
  exit(1);
}
