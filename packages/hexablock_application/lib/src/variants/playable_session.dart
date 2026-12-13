import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/session_listener.dart';
import '../session/player_intent.dart';
import '../session/saved_game.dart';
import '../session/session_view.dart';

/// Which game a session plays.
abstract interface class ISessionIdentity {
  /// The id of the variant being played.
  String get gameId;

  /// The id of the level being played, or empty for an endless game.
  String get levelId;
}

/// What keeping a game for later needs.
abstract interface class ISavableSession extends ISessionIdentity {
  /// Whether the game has ended (won or lost).
  bool get isOver;

  /// Whether the player made a move since the session opened, undone or not.
  bool get hasMoves;

  /// Whether this variant supports saving a game in progress (FR-16).
  bool get canBeSaved;

  /// Exports the state in progress; only where [canBeSaved].
  SavedGame save();
}

/// What recording the outcome of a game needs.
abstract interface class IScoredSession extends ISessionIdentity {
  /// How the game ended, or that it is still going.
  GameEnd get end;

  /// Whether the current outcome earns a progress result (SORT-7, LEVEL-1).
  bool get earnsResult;

  /// The result of the current outcome reached [at] (UTC).
  GameResult resultAt(DateTime at);

  /// Whether the current outcome beats [best] under the variant's RANK-1 order.
  bool beats(GameResult best);
}

/// A running game seen without its type parameters (GoF Adapter target; C-20,
/// C-22): what a player does with it, plus what keeping it and scoring it
/// need, which callers can ask for on their own.
///
/// The use cases tell the session what to do and never inspect its engine,
/// rules or variant.
abstract interface class IPlayableSession
    implements ISavableSession, IScoredSession {
  /// The current neutral view of the game.
  SessionView get view;

  /// Answers whether [intent] would be accepted right now without applying it.
  bool accepts(PlayerIntent intent);

  /// The rows that occupying [cells] would clear right now, without doing it.
  List<List<List<int>>> rowsFilledBy(List<List<int>> cells);

  /// Submits a player [intent]; answers whether a valid move was applied.
  bool submit(PlayerIntent intent);

  /// Undoes the last move while playing; answers whether state was restored.
  bool undo();

  /// Redoes an undone move while playing; answers whether state was restored.
  bool redo();

  /// Pauses the game.
  void pause();

  /// Resumes a paused game.
  void resume();

  /// Attaches [listener] to receive every subsequent [SessionUpdate].
  void addListener(ISessionListener listener);
}
