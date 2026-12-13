import 'package:drift/drift.dart';

/// A storage that, once it [isSlow], answers each statement after a while, as
/// the database of a phone does. The tests run without it otherwise.
class SlowStorage extends QueryInterceptor {
  /// Whether it answers late.
  bool isSlow = false;

  static const Duration _delay = Duration(milliseconds: 80);

  Future<T> _late<T>(Future<T> Function() answer) async {
    if (isSlow) {
      await Future<void>.delayed(_delay);
    }
    return answer();
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _late(() => executor.runSelect(statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _late(() => executor.runInsert(statement, args));

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _late(() => executor.runDelete(statement, args));
}
