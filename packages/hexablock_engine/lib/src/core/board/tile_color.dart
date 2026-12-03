/// The palette shared by every variant whose pieces or tiles have a color:
/// the closed set of colors of the API level format (`$defs/color`; FR-31,
/// FR-50, LINES-7, ADR-0010).
///
/// Presenters and painters map each value to a screen color and a symbol.
enum TileColor { red, orange, yellow, green, cyan, violet }
