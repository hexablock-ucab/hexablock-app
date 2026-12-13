import '../errors/invalid_value_error.dart';
import 'piece_source.dart';

/// A refilled tray and the piece source after its draws (FR-31, SORT-6).
typedef TrayRefill<TPiece> = ({Tray<TPiece> tray, IPieceSource<TPiece> source});

/// The slots of pieces a variant offers the player at once (FR-31, SORT-6,
/// NFR-04, C-19d).
///
/// Immutable. A taken slot stays empty until every slot is empty; then
/// [refilled] draws one piece per slot, slot 0 first, so the same source
/// gives the same trays (NFR-05). [TPiece] has no bound: the tray only
/// stores and hands out pieces, as [Board] stores cell contents. Hexa Lines
/// offers `Tray<LinesPiece>` and Hexa Sort `Tray<ColorStack>`; each variant
/// chooses its capacity.
class Tray<TPiece> {
  /// A tray of [slots], null for an empty slot; refuses no slot at all
  /// (check `tray-slots`).
  Tray(List<TPiece?> slots) : _slots = List.unmodifiable(slots) {
    if (_slots.isEmpty) {
      throw InvalidValueError('a tray needs at least one slot', 'tray-slots');
    }
  }

  /// A tray of [capacity] empty slots, ready for its first [refilled];
  /// refuses a capacity below 1 (check `tray-slots`).
  factory Tray.empty(int capacity) {
    if (capacity < 1) {
      throw InvalidValueError(
        'a tray needs at least one slot, not $capacity',
        'tray-slots',
      );
    }
    return Tray(List<TPiece?>.filled(capacity, null));
  }

  final List<TPiece?> _slots;

  /// How many slots the tray has.
  int get capacity => _slots.length;

  /// Whether [slot] is a slot of the tray and holds a piece.
  bool hasPieceAt(int slot) =>
      slot >= 0 && slot < _slots.length && _slots[slot] != null;

  /// The piece at [slot]; only where [hasPieceAt].
  TPiece pieceAt(int slot) {
    if (!hasPieceAt(slot)) {
      throw StateError('slot $slot holds no piece');
    }
    return _slots[slot] as TPiece;
  }

  /// The pieces still in the tray, keyed by slot.
  Map<int, TPiece> get offered => Map.unmodifiable(<int, TPiece>{
    for (var slot = 0; slot < _slots.length; slot++)
      if (_slots[slot] != null) slot: _slots[slot] as TPiece,
  });

  /// This tray with the piece at [slot] taken; only where [hasPieceAt].
  Tray<TPiece> taken(int slot) {
    if (!hasPieceAt(slot)) {
      throw StateError('slot $slot holds no piece');
    }
    return Tray([
      for (var i = 0; i < _slots.length; i++) i == slot ? null : _slots[i],
    ]);
  }

  /// Whether every slot is empty.
  bool get isEmpty => _slots.every((piece) => piece == null);

  /// A full tray of the same capacity, drawn from [source] slot by slot,
  /// and the source after the draws.
  TrayRefill<TPiece> refilled(IPieceSource<TPiece> source) {
    var rest = source;
    final pieces = <TPiece?>[];
    for (var slot = 0; slot < _slots.length; slot++) {
      final draw = rest.next();
      pieces.add(draw.piece);
      rest = draw.rest;
    }
    return (tray: Tray(pieces), source: rest);
  }

  /// A full tray with at least one piece that [fits]: like [refilled], and
  /// the whole tray is drawn again, from where [source] stands, while none
  /// does. The same source and answers give the same tray (NFR-05).
  ///
  /// Only where some piece [source] can give fits: otherwise no draw ends it.
  TrayRefill<TPiece> refilledWithOneThat(
    bool Function(TPiece piece) fits,
    IPieceSource<TPiece> source,
  ) {
    var refill = refilled(source);
    while (!refill.tray.offered.values.any(fits)) {
      refill = refilled(refill.source);
    }
    return refill;
  }
}
