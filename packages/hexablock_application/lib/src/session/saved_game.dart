/// A game in progress exported by its variant: the game id and an opaque
/// payload only that variant's codec reads (FR-16).
typedef SavedGame = ({String gameId, String payload});
