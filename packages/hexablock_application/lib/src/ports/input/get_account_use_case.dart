import '../../session/account_view.dart';

/// Input port: returns the currently active account or signed-out state
/// (FR-11, NFR-06, C-22).
abstract interface class IGetAccountUseCase {
  /// Reads the current account view.
  Future<AccountView> execute();
}
