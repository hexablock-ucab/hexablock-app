/// Object Mother of level files (AGENTS.md §5).
///
/// Static factory methods build level documents in the format of
/// `hexablock-api` in named states (valid, with an unknown field, with a
/// color outside the palette) for the tests where a mapper decides
/// something, such as discarding an invalid downloaded level. Tests of
/// level loading also read the real level files.
///
/// Factories arrive with the level mapper and its first test.
abstract final class LevelFileMother {}
