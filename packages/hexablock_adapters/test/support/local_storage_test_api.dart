/// Testing API of the integration tests of local storage (AGENTS.md §5).
///
/// It opens the real drift repositories on an in-memory SQLite database
/// (`NativeDatabase.memory()` as the `QueryExecutor`), runs a use case
/// through them and reads back what was stored: the save-and-recover flow
/// of each variant (assignment §3.6, C-24a, C-24c). Repositories are not
/// tested on their own.
///
/// Members arrive with the first drift repository.
class LocalStorageTestApi {}
