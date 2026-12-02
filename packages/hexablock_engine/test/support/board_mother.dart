/// Object Mother of boards (AGENTS.md §5).
///
/// Static factory methods with optional parameters build valid boards in
/// named states (an empty board of a given radius, a board with one line
/// left to complete), using the domain's own builder (ADR-0006). When a
/// constructor of the domain changes, only this file changes.
///
/// Factories arrive with the first test that needs a board.
abstract final class BoardMother {}
