# ADR-0011: The seeded generator's implementation is an adapter

- **Status:** Accepted
- **Date:** 2026-12-01
- **Proposed by:** Eduard Velasco
- **Deciders:** Eduard Velasco, Ali Dahouk, Valentina Maza, through the review of the pull request that sets this status
- **Requirements:** C-05, C-14, NFR-02, NFR-05, SORT-6, SORT-8
- **Supersedes in part:** ADR-0003 (the sentence "The domain holds its own pure random algorithm")

## Context

The game needs reproducible randomness: the same seed must give the same pieces on every device and in every test (NFR-05), a saved game and Merge's undo must restore the sequence (FR-16, MERGE-4), and the stacks of a Sort level are fixed by the level's seed (SORT-6, SORT-8).

ADR-0003 put the algorithm itself (Mulberry32) in `hexablock_engine`, behind the interface `IRandomSource`. Assignment §3.2 gives the example of DIP as use cases that depend on `IPieceSource` "and not on concrete implementations of random generators". A named algorithm is such an implementation: a technical detail of how numbers are produced, not a rule of any game.

What keeps two clients (this app, a level designer, a future client) in step is not the layer where the algorithm lives but a written definition of the sequence that both can check.

## Decision

1. The domain keeps the abstraction: `IRandomSource` (immutable; each draw returns the value and the next source; `state` is a 32-bit integer; `seeded(seed)` and `atState(state)` create sources of the same algorithm, so no factory names it).
2. The implementation, `Mulberry32`, lives in `hexablock_adapters` (`random/`). The composition root creates one instance as the prototype and injects it; no class of the domain or of the use cases names it.
3. The sequence is a contract between the repositories: `docs/domain-model.md` §9 defines `nextBelow` and the stack recipe (SORT-8) and gives a test vector (outputs for seeds 0 and 1001, and the first stacks of the example level `hexa-sort-001`). A test of the app checks it, and the API's level format quotes it.
4. The domain still never uses the platform generator (`dart:math` `Random`); the architecture check keeps forbidding it.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep `Mulberry32` in the domain (ADR-0003) | The domain would name a concrete generator, which §3.2 gives as the example of what high-level code must not depend on. It does not make testing easier either way: tests inject a fake source. |
| An opaque generator state (a memento only the implementation reads) | The state is already part of the contract: Sort's thresholds were tuned on this exact sequence, so another algorithm is a change of the level data, not of a detail. An opaque state would add an abstraction without a second implementation (`AGENTS.md` §3). |
| `dart:math` `Random` with a seed | Its sequence is not specified across Dart versions and platforms, and its state cannot be saved, so undo and saved games could not restore it (NFR-05, FR-16). |

## Consequences

- `hexablock_engine` has no concrete generator; `Mulberry32` and its test vector live in `hexablock_adapters`.
- Changing the algorithm is a new `IRandomSource` and a line in the composition root, but it changes every Sort level's stacks, so the levels' thresholds must be checked again; `docs/EXTENSIBILITY.md` §3 says so.
- The rule "the domain holds its own pure random algorithm" in `AGENTS.md` changes to "the domain depends on `IRandomSource`; the algorithm is an adapter".

## References

- Martin, *Clean Architecture* (2017), chapter 22: the inner circles name no class of the outer ones; details are plugged in.
- Ettinger, *Mulberry32* (2017, CC0): <https://gist.github.com/tommyettinger/46a874533244883189143505d203312c>.
