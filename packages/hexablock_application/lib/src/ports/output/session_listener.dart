import '../../session/session_update.dart';

/// Output port of the game session (Martin, ch. 22; GoF Observer; C-06).
///
/// The game screen and the audio output implement it to react to each change.
abstract interface class ISessionListener {
  /// Receives [update] after a change in the active session.
  void onSessionUpdated(SessionUpdate update);
}
