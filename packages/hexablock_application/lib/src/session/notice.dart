/// A message the variant tells the player once, after a move: the
/// translation key and the values of its placeholders (an empty key means
/// none; FR-64, C-20).
typedef Notice = ({String key, Map<String, Object> args});
