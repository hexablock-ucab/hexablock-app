/// Testing API of the generic engine (AGENTS.md §5).
///
/// It holds the engine under test, instantiated with a test cell type that
/// belongs to no variant, so the tests show that the engine depends on no
/// concrete variant (assignment §3.6, C-23c). It exposes `given...` methods
/// that return `this`, one `when...` method per player action and `then...`
/// methods that assert the resulting state. The tests never see a
/// constructor; when one changes, only this file changes.
///
/// Members arrive with the first engine behavior and its test.
class GameEngineTestApi {}
