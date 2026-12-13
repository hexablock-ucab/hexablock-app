import 'package:hexablock_engine/hexablock_engine.dart';

import 'variant_module.dart';

/// The registered variant modules, keyed by game id (C-20, C-22, NFR-01).
///
/// The composition root registers them; nothing switches on the variant.
class VariantRegistry {
  /// An empty registry.
  VariantRegistry();

  final Map<String, IVariantModule> _modules = {};

  /// Registers [module]; refuses a repeated game id (check
  /// `variant-repeated`).
  void register(IVariantModule module) {
    if (_modules.containsKey(module.gameId)) {
      throw InvalidValueError(
        'game "${module.gameId}" is already registered',
        'variant-repeated',
      );
    }
    _modules[module.gameId] = module;
  }

  /// Whether a module of [gameId] is registered.
  bool has(String gameId) => _modules.containsKey(gameId);

  /// The module of [gameId].
  IVariantModule moduleFor(String gameId) =>
      _modules[gameId] ??
      (throw StateError('game "$gameId" is not registered'));

  /// Every module, in registration order.
  List<IVariantModule> all() => List.unmodifiable(_modules.values);
}
