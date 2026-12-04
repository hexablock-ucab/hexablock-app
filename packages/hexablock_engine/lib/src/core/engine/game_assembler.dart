import '../capabilities/capability_set.dart';
import '../progress/progress_model.dart';
import 'game_engine.dart';
import 'game_factory.dart';

/// A game put together from a factory: its engine, the capabilities that
/// observe it and its progress model (C-20, C-21).
typedef AssembledGame<TCell, TMove, TState> = ({
  GameEngine<TCell, TMove, TState> engine,
  CapabilitySet capabilities,
  IProgressModel progressModel,
});

/// Puts a game together from a factory (GoF Abstract Factory: client;
/// C-20, C-22, FR-16). It never names a variant.
class GameAssembler {
  /// Creates the assembler.
  const GameAssembler();

  /// A new game: board, rules and initial state from [factory], the engine,
  /// then the capabilities that observe it and the progress model.
  AssembledGame<TCell, TMove, TState> newGame<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
  ) => _assemble(factory, factory.createInitialState(factory.createBoard()));

  /// A resumed game: the same as [newGame], but from a saved [state].
  AssembledGame<TCell, TMove, TState> resumeGame<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
    TState state,
  ) => _assemble(factory, state);

  AssembledGame<TCell, TMove, TState> _assemble<TCell, TMove, TState>(
    IGameFactory<TCell, TMove, TState> factory,
    TState state,
  ) {
    final engine = GameEngine(factory.createRules(), state);
    return (
      engine: engine,
      capabilities: factory.createCapabilities(engine),
      progressModel: factory.createProgressModel(),
    );
  }
}
