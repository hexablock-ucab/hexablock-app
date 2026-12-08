/// A game in progress exported by its variant: the game id, the level id
/// (empty for endless variants) and an opaque payload only that variant's
/// codec reads (FR-16).
typedef SavedGame = ({String gameId, String levelId, String payload});
