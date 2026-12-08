import '../../core/errors/invalid_value_error.dart';
import '../../core/pieces/piece_source.dart';
import 'lines_piece.dart';

/// A refilled tray and the piece source after its three draws (FR-31).
typedef TrayRefill = ({Tray tray, IPieceSource<LinesPiece> source});

/// The three slots of offered pieces in Hexa Lines (FR-31).
///
/// A taken slot stays empty until all three slots are empty; [refilled] draws
/// three fresh pieces and returns the updated source.
class Tray {
  /// A tray of [slots]; refuses a list whose length is not 3 (check
  /// `tray-slots`).
  Tray(List<LinesPiece?> slots) : _slots = List.unmodifiable(slots) {
    if (_slots.length != _slotCount) {
      throw InvalidValueError(
        'a tray has $_slotCount slots, not ${_slots.length}',
        'tray-slots',
      );
    }
  }

  static const int _slotCount = 3;

  final List<LinesPiece?> _slots;

  /// Whether [slot] is within `0 .. 2` and holds a piece.
  bool hasPieceAt(int slot) =>
      slot >= 0 && slot < _slots.length && _slots[slot] != null;

  /// The piece at [slot]; only where [hasPieceAt].
  LinesPiece pieceAt(int slot) {
    if (!hasPieceAt(slot)) {
      throw StateError('slot $slot holds no piece');
    }
    return _slots[slot]!;
  }

  /// The pieces still in the tray, keyed by slot.
  Map<int, LinesPiece> get offered => Map.unmodifiable(<int, LinesPiece>{
    for (var slot = 0; slot < _slots.length; slot++)
      if (_slots[slot] != null) slot: _slots[slot]!,
  });

  /// This tray with the piece at [slot] taken; only where [hasPieceAt].
  Tray taken(int slot) {
    if (!hasPieceAt(slot)) {
      throw StateError('slot $slot holds no piece');
    }
    return Tray([
      for (var i = 0; i < _slots.length; i++) i == slot ? null : _slots[i],
    ]);
  }

  /// Whether all three slots are empty.
  bool get isEmpty => _slots.every((piece) => piece == null);

  /// Draws three pieces from [source] and returns the new tray and source.
  TrayRefill refilled(IPieceSource<LinesPiece> source) {
    final first = source.next();
    final second = first.rest.next();
    final third = second.rest.next();
    return (
      tray: Tray([first.piece, second.piece, third.piece]),
      source: third.rest,
    );
  }
}
