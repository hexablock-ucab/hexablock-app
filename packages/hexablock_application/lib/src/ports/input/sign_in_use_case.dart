import '../../session/account_view.dart';
import '../../session/credentials.dart';

/// Input port: signs into an existing account, persists the session and syncs
/// local progress (FR-11, FR-12, FR-20, C-22).
abstract interface class ISignInUseCase {
  /// Signs in with [credentials] and returns the active account view.
  Future<AccountView> execute(Credentials credentials);
}
