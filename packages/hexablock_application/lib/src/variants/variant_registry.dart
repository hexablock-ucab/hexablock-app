import 'variant_module.dart';

/// The registered games, keyed by game id (C-20, C-22).
///
/// The composition root registers them; nothing switches on the game.
class VariantRegistry {
  /// Creates an empty registry.
  VariantRegistry();

  final Map<String, VariantModule> _modules = {};

  /// Adds [module]; a game id can be registered only once.
  void register(VariantModule module) {
    if (_modules.containsKey(module.gameId)) {
      throw ArgumentError.value(
        module.gameId,
        'module',
        'is already registered',
      );
    }
    _modules[module.gameId] = module;
  }

  /// The module of [gameId].
  VariantModule moduleFor(String gameId) =>
      _modules[gameId] ??
      (throw ArgumentError.value(gameId, 'gameId', 'is not registered'));

  /// Every module, in registration order.
  List<VariantModule> all() => List.unmodifiable(_modules.values);
}
