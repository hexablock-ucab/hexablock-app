/// The account as the UI shows it: signed in or not and the username (FR-11,
/// NFR-06). The bearer token never leaves layer 2.
class AccountView {
  /// Creates an account view.
  const AccountView(bool isSignedIn, String username)
    : _isSignedIn = isSignedIn,
      _username = username;

  /// A signed-out (guest) account view.
  const AccountView.signedOut() : this(false, '');

  final bool _isSignedIn;
  final String _username;

  /// Whether a valid session is active.
  bool get isSignedIn => _isSignedIn;

  /// The signed-in player's display name, or empty when signed out.
  String get username => _username;
}
