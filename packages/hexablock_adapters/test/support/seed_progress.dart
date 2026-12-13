import 'package:hexablock_application/hexablock_application.dart';

/// Seeds a stored best in a test, whatever was there.
extension SeedProgress on IProgressRepository {
  Future<void> save(ProgressOwner owner, ProgressRecord record) =>
      saveWhen(owner, record, (_) => true);
}
