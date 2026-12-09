import '../ports/input/register_use_case.dart';
import '../ports/input/sync_with_server_use_case.dart';
import '../ports/output/account_gateway.dart';
import '../services/current_player.dart';
import '../session/account_view.dart';
import '../session/credentials.dart';

/// Registers a new player account, persists the returned session, and triggers
/// an immediate full sync so offline guest progress merges into the account
/// (FR-11, FR-12, FR-20, NFR-06, ADR-0009 §5, C-22).
class RegisterUseCase implements IRegisterUseCase {
  /// Creates the use case.
  RegisterUseCase(
    IAccountGateway gateway,
    CurrentPlayer player,
    ISyncWithServerUseCase sync,
  ) : _gateway = gateway,
      _player = player,
      _sync = sync;

  final IAccountGateway _gateway;
  final CurrentPlayer _player;
  final ISyncWithServerUseCase _sync;

  @override
  Future<AccountView> execute(Credentials credentials) async {
    final session = await _gateway.register(credentials);
    await _player.keep(session);
    await _sync.execute(includeAllGames: true);
    return AccountView(true, session.username);
  }
}
