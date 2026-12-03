import '../errors/invalid_value_error.dart';
import 'topology.dart';

/// The topologies the app knows, keyed by id (ADR-0004, C-31, NFR-02, FR-04).
///
/// The composition root registers them and the level builders resolve the
/// topology a level declares here: the lookup through which ADR-0004
/// resolves a level's topology, because a topology has no per-level state.
class TopologyRegistry {
  /// Creates an empty registry.
  TopologyRegistry();

  final Map<String, ITopology> _topologies = {};

  /// Adds [topology]; an id is registered once (check `topology-repeated`).
  void register(ITopology topology) {
    if (isRegistered(topology.id)) {
      throw InvalidValueError(
        'topology "${topology.id}" is already registered',
        'topology-repeated',
      );
    }
    _topologies[topology.id] = topology;
  }

  /// Whether a topology with [id] is registered.
  bool isRegistered(String id) => _topologies.containsKey(id);

  /// The topology registered with [id] (check `board.topology` otherwise).
  ITopology resolve(String id) {
    final topology = _topologies[id];
    if (topology == null) {
      throw InvalidValueError(
        'topology "$id" is not registered',
        'board.topology',
      );
    }
    return topology;
  }
}
