import 'package:hexablock_application/hexablock_application.dart';

/// A game the home screen lists before its module exists (E3 to E6).
///
/// Scaffolding: each game task replaces its entry in the composition root
/// with the real module; no screen changes.
class ListedGame implements IVariantModule {
  /// Creates the entry.
  const ListedGame({
    required this.gameId,
    required this.nameKey,
    required this.rulesKey,
    required this.hasLevels,
  });

  @override
  final String gameId;

  @override
  final String nameKey;

  @override
  final String rulesKey;

  @override
  final bool hasLevels;
}
