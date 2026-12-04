import 'package:hexablock_engine/hexablock_engine.dart';

/// Who owns a local result: the guest or one account (ADR-0009 §5), so
/// accounts sharing a device never mix their progress.
class ProgressOwner {
  const ProgressOwner._(this._userId);

  /// The guest owner, used when no account is signed in.
  static const ProgressOwner _guest = ProgressOwner._('');

  /// Returns the guest owner.
  factory ProgressOwner.guest() => _guest;

  /// Returns the owner for account [userId] (non-empty, check `owner-id`).
  factory ProgressOwner.account(String userId) {
    if (userId.isEmpty) {
      throw InvalidValueError(
        'account owner userId cannot be empty',
        'owner-id',
      );
    }
    return ProgressOwner._(userId);
  }

  final String _userId;

  /// Whether this owner is the guest.
  bool get isGuest => _userId.isEmpty;

  /// The account user id; only when [isGuest] is false.
  String get userId {
    if (isGuest) {
      throw StateError('guest owner has no userId');
    }
    return _userId;
  }

  @override
  bool operator ==(Object other) =>
      other is ProgressOwner && _userId == other._userId;

  @override
  int get hashCode => _userId.hashCode;
}
