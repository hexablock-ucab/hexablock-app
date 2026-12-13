import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'view_model.dart';

/// Plain-Dart view model for the Account screen (sign in, create account,
/// sign out, manual sync; FR-11, FR-12, NFR-06, ADR-0007, ADR-0009).
class AccountViewModel extends ViewModel {
  /// Creates the view model over the account and sync use cases.
  AccountViewModel(
    IRegisterUseCase register,
    ISignInUseCase signIn,
    ISignOutUseCase signOut,
    IGetAccountUseCase getAccount, {
    this._sync,
  }) : _register = register,
       _signIn = signIn,
       _signOut = signOut,
       _getAccount = getAccount;

  final IRegisterUseCase _register;
  final ISignInUseCase _signIn;
  final ISignOutUseCase _signOut;
  final IGetAccountUseCase _getAccount;
  final ISyncWithServerUseCase? _sync;

  AccountView _account = const AccountView.signedOut();
  bool _isCreatingAccount = false;
  bool _isBusy = false;
  bool _sessionExpired = false;
  SyncStatus _syncStatus = SyncStatus.synced;
  String? _emailErrorKey;
  String? _usernameErrorKey;
  String? _passwordErrorKey;
  String? _generalErrorKey;

  /// Current account state (signed in with username, or guest).
  AccountView get account => _account;

  /// Whether the form is currently in create-account mode (vs sign-in mode).
  bool get isCreatingAccount => _isCreatingAccount;

  /// Whether an account or sync operation is in progress.
  bool get isBusy => _isBusy;

  /// Whether the previous session expired or was rejected (`401`).
  bool get sessionExpired => _sessionExpired;

  /// Last observed sync status.
  SyncStatus get syncStatus => _syncStatus;

  /// Translation key for an email validation or conflict error, if any.
  String? get emailErrorKey => _emailErrorKey;

  /// Translation key for a username validation or conflict error, if any.
  String? get usernameErrorKey => _usernameErrorKey;

  /// Translation key for a password validation error, if any.
  String? get passwordErrorKey => _passwordErrorKey;

  /// Translation key for a form-level error (wrong credentials, offline, etc.).
  String? get generalErrorKey => _generalErrorKey;

  /// Loads the current account state from layer 2.
  Future<void> load() async {
    final wasSignedIn = _account.isSignedIn;
    _account = await _getAccount.execute();
    if (wasSignedIn && !_account.isSignedIn) {
      _sessionExpired = true;
    }
    notifyListeners();
  }

  /// Switches between Sign in (`createAccount: false`) and Create account
  /// (`createAccount: true`), clearing field errors.
  void selectMode({required bool createAccount}) {
    if (_isCreatingAccount == createAccount) {
      return;
    }
    _isCreatingAccount = createAccount;
    _clearErrors();
    notifyListeners();
  }

  /// Registers a new account and triggers immediate sync. Returns `true` on
  /// success.
  Future<bool> submitRegister(
    String email,
    String username,
    String password,
  ) async {
    _clearErrors();
    final Credentials credentials;
    try {
      credentials = Credentials.forRegistration(email, username, password);
    } on InvalidValueError catch (e) {
      _applyValidationError(e);
      notifyListeners();
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      _account = await _register.execute(credentials);
      _sessionExpired = false;
      _syncStatus = SyncStatus.synced;
      return true;
    } on RemoteError catch (e) {
      _applyRemoteError(e, isSignIn: false);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Signs into an existing account and triggers immediate sync. Returns
  /// `true` on success.
  Future<bool> submitSignIn(String email, String password) async {
    _clearErrors();
    final Credentials credentials;
    try {
      credentials = Credentials.forSignIn(email, password);
    } on InvalidValueError catch (e) {
      _applyValidationError(e);
      notifyListeners();
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      _account = await _signIn.execute(credentials);
      _sessionExpired = false;
      _syncStatus = SyncStatus.synced;
      return true;
    } on RemoteError catch (e) {
      _applyRemoteError(e, isSignIn: true);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Signs out while preserving all local progress.
  Future<void> submitSignOut() async {
    _clearErrors();
    _isBusy = true;
    notifyListeners();
    try {
      await _signOut.execute();
      _account = const AccountView.signedOut();
      _sessionExpired = false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Triggers an on-demand sync and refreshes the account state.
  Future<SyncStatus> syncNow() async {
    final sync = _sync;
    if (sync == null) {
      return _syncStatus;
    }
    _clearErrors();
    _isBusy = true;
    notifyListeners();
    try {
      final wasSignedIn = _account.isSignedIn;
      _syncStatus = await sync.execute(includeAllGames: true);
      _account = await _getAccount.execute();
      if (wasSignedIn && !_account.isSignedIn) {
        _sessionExpired = true;
        _generalErrorKey = 'accountSessionExpired';
      }
      return _syncStatus;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void _clearErrors() {
    _emailErrorKey = null;
    _usernameErrorKey = null;
    _passwordErrorKey = null;
    _generalErrorKey = null;
  }

  void _applyValidationError(InvalidValueError error) {
    switch (error.check) {
      case 'email':
        _emailErrorKey = 'accountEmailInvalid';
      case 'username':
        _usernameErrorKey = 'accountUsernameInvalid';
      case 'password':
        _passwordErrorKey = 'accountPasswordLength';
      default:
        _generalErrorKey = 'accountWrongCredentials';
    }
  }

  void _applyRemoteError(RemoteError error, {required bool isSignIn}) {
    switch (error.kind) {
      case RemoteErrorKind.emailTaken:
        _emailErrorKey = 'accountEmailTaken';
      case RemoteErrorKind.usernameTaken:
        _usernameErrorKey = 'accountUsernameTaken';
      case RemoteErrorKind.invalidCredentials:
        _generalErrorKey = 'accountWrongCredentials';
      case RemoteErrorKind.unauthorized:
        _generalErrorKey = isSignIn
            ? 'accountWrongCredentials'
            : 'accountSessionExpired';
      case RemoteErrorKind.offline:
      case RemoteErrorKind.timeout:
        _generalErrorKey = 'accountOfflineError';
      case RemoteErrorKind.tooManyRequests:
        _generalErrorKey = 'accountTooManyAttempts';
      case RemoteErrorKind.validation:
        for (final detail in error.details) {
          if (detail.field == 'email') {
            _emailErrorKey = 'accountEmailInvalid';
          } else if (detail.field == 'username') {
            _usernameErrorKey = 'accountUsernameInvalid';
          } else if (detail.field == 'password') {
            _passwordErrorKey = 'accountPasswordLength';
          }
        }
        if (_emailErrorKey == null &&
            _usernameErrorKey == null &&
            _passwordErrorKey == null) {
          _generalErrorKey = isSignIn
              ? 'accountWrongCredentials'
              : 'accountOfflineError';
        }
      case RemoteErrorKind.notFound:
      case RemoteErrorKind.conflict:
      case RemoteErrorKind.server:
        _generalErrorKey = 'accountOfflineError';
    }
  }
}
