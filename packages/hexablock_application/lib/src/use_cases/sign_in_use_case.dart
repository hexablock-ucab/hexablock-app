import '../ports/input/sign_in_use_case.dart';
import '../ports/output/account_gateway.dart';
import '../services/current_player.dart';
import '../services/server_sync.dart';
import '../session/account_view.dart';
import '../session/credentials.dart';

/// Authenticates an existing account, persists the returned session, and
/// triggers an immediate full sync so guest progress merges with the account
/// (FR-11, FR-12, FR-20, ADR-0009 §5, C-22).
class SignInUseCase implements ISignInUseCase {
  /// Creates the use case.
  SignInUseCase(IAccountGateway gateway, CurrentPlayer player, ServerSync sync)
    : _gateway = gateway,
      _player = player,
      _sync = sync;

  final IAccountGateway _gateway;
  final CurrentPlayer _player;
  final ServerSync _sync;

  @override
  Future<AccountView> execute(Credentials credentials) async {
    final session = await _gateway.signIn(credentials);
    await _player.keep(session);
    await _sync.run(includeAllGames: true);
    return AccountView(true, session.username);
  }
}
