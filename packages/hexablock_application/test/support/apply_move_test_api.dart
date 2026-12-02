/// Testing API of a use case (AGENTS.md §5), one per use case. This one is
/// for `ApplyMoveUseCase`, the use case the assignment names.
///
/// It builds the service under test with a hand-written in-memory double
/// for every output port (repository, clock, random source). A repository
/// double acts as a stub: it returns the data `given...` seeds and keeps
/// what the service saves. `then...` methods assert that saved state, never
/// how many times or in what order a port was called.
///
/// Members arrive with the use case and its first test.
class ApplyMoveTestApi {}
