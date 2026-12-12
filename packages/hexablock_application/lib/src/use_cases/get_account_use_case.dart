import '../ports/input/get_account_use_case.dart';
import '../services/current_player.dart';
import '../session/account_view.dart';

/// Reads the currently signed-in account, treating expired tokens as signed
/// out (FR-11, NFR-06, ADR-0009 §5, C-22).
class GetAccountUseCase implements IGetAccountUseCase {
  /// Creates the use case.
  GetAccountUseCase(CurrentPlayer player) : _player = player;

  final CurrentPlayer _player;

  @override
  Future<AccountView> execute() async {
    if (!await _player.isSignedIn()) {
      return const AccountView.signedOut();
    }
    final session = await _player.session();
    return AccountView(true, session.username);
  }
}
