import '../ports/input/sign_out_use_case.dart';
import '../services/current_player.dart';

/// Clears the stored session while keeping all local progress untouched
/// (FR-11, FR-15, ADR-0009 §5, C-22).
class SignOutUseCase implements ISignOutUseCase {
  /// Creates the use case.
  SignOutUseCase(CurrentPlayer player) : _player = player;

  final CurrentPlayer _player;

  @override
  Future<void> execute() => _player.forget();
}
