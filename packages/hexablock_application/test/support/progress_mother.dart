/// Object Mother of the player's progress (AGENTS.md §5).
///
/// Static factory methods with optional parameters build valid progress in
/// named states (nothing played, first level completed, a best score of a
/// given value) for the stubs of the use-case tests. When a constructor of
/// the domain changes, only this file changes.
///
/// Factories arrive with the first test that needs saved progress.
abstract final class ProgressMother {}
