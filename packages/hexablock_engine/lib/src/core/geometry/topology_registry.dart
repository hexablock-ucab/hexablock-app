import '../errors/invalid_value_error.dart';
import 'topology.dart';

/// The topologies the app knows, keyed by id (ADR-0004).
///
/// The composition root registers them, and the level builders resolve the
/// topology a level declares here. A level that names a topology not
/// registered is refused with the check `board.topology`.
class TopologyRegistry {
  /// Creates an empty registry.
  TopologyRegistry();

  final Map<String, ITopology> _topologies = {};

  /// Adds [topology]; an id can be registered only once.
  void register(ITopology topology) {
    if (_topologies.containsKey(topology.id)) {
      throw InvalidValueError(
        'topology "${topology.id}" is already registered',
      );
    }
    _topologies[topology.id] = topology;
  }

  /// Whether a topology with [id] is registered.
  bool isRegistered(String id) => _topologies.containsKey(id);

  /// The topology registered with [id].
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
