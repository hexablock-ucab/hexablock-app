# ADR-0010: Model the client without value objects

- **Status:** Accepted (2026-12-02: merged with app #29 after review; `AGENTS.md` §4 already applies it)
- **Date:** 2026-12-01
- **Proposed by:** Eduard Velasco
- **Deciders:** Eduard Velasco, Ali Dahouk, Valentina Maza
- **Requirements:** C-19a, C-19f, C-27, C-32, C-05, NFR-01, NFR-03
- **Supersedes in part:** ADR-0003 (the generator state "as a value object") and ADR-0004 (the coordinate "is one value object")

## Context

The previous text of C-32 asked the domain and the use cases of both repositories to model every concept as a value object. The class model of the app (D1, D7) followed it: 109 of its 299 classes were value objects, and about 60 of them wrapped a single number or string whose only behavior was a range check (`Score`, `MoveCount`, `StarCount`, `Radius`, `Seed`, `LevelNumber`, `Email`, …).

Three forces push against that rule in the client:

- **The assignment does not ask for it.** §3.1 names the cell contents as `Color`, `PieceId`, `ColorStack` and `int`, and the required abstractions are the generic engine, the rules, the piece source, the scoring and progress policies and the bounded generics (C-19). None of them is a value object.
- **Every class must be explained.** Each member must be able to explain any piece of the code (C-27). A wrapper that only checks a range is one more class to write, test and defend, with no rule of its own; the repository rule "add an abstraction only when a requirement, an ADR or a second real implementation needs it" (`AGENTS.md` §3) applies to it.
- **The client has no rule that a value object protects better than its owner.** Every invariant of the client belongs to an object that already exists: the range of a score to the state that adds points, the range of a level number to the level builder, the length of a password to the registration request. The rules that span several objects and outlive a game (ranking, the merge of progress, accounts) live in the API (C-32, ADR of the API), which is where tactical DDD pays for itself.

The invariants still have to be checked; the question is where.

## Decision

1. **The client uses no value objects.** No class of `hexablock_engine`, `hexablock_application`, `hexablock_adapters` or `app` carries the `«Value Object»` stereotype, and no class exists only to wrap one primitive.
2. **Invariants are checked when an object is created**, by the class that owns the rule: its constructor, its named constructor (factory) or its builder raises `InvalidValueError` when a value is out of range (for a level, it names the failed check of the level format) (`LinesState` refuses a negative score, `FitLevelBuilder` refuses a level number below 1, `Credentials.forRegistration` refuses a password shorter than 12 characters). After creation, the object's own operations keep the invariant, because the state is immutable and every transition returns a new object (`AGENTS.md` §4).
3. **Values are primitives, enums or records.** A single value is a Dart primitive or core type (`int`, `String`, `DateTime`, `Duration`); a closed set is an `enum` (`PhaseKind`, `GameEnd`, `Language`); a small group of values without behavior is a record (`({int moves, int seconds})`).
4. **Immutable classes with behavior stay classes.** `Coordinate`, `Shape`, `Board`, `ColorStack`, the states, the Fit moves and `GameOutcome` keep their operations, now without a stereotype; a group of values without behavior (the moves of Lines, Sort and Merge, `GameResult`) is a named record (amended 2026-12-02, task 0009). A class defines `==` and `hashCode` only where a collection or a rule compares two instances by content (`Coordinate` is a map key of `Board`); that is equality, not a modelling category.
5. **The cell of Hexa Merge is `NumberTile`.** It holds the integer of the table of §1.5 and implements `IMergeable<NumberTile>`, so `SlideMergeRule<TCell extends IMergeable<TCell>>` keeps the bound that §3.1 and C-19f name as the example of a bounded generic. `NumberTile` is not a value object: it exists because the engine needs a capability of the cell content (whether two tiles merge and what they make), which is behavior, not a wrapped range.

### Why `NumberTile` and not `int` with a merge strategy

| | `NumberTile implements IMergeable<NumberTile>` (chosen) | `TCell = int` and an injected `IMergePolicy<int>` |
|---|---|---|
| Bounded generic (§3.1, C-19f) | `SlideMergeRule` bounds `TCell` because it calls `canMergeWith` and `mergedWith` on the content: the case the assignment cites. | No bound: the capability moves to a strategy, and the model loses the example the assignment asks the README to justify. |
| Behavior with its data (`AGENTS.md` §4) | The tile answers whether it merges with another and what it becomes. | The rule asks a third object about two integers. |
| Can Dart express it? | Yes: a class implements the interface. | Yes, but `int` cannot carry the bound: Dart's `int` cannot be implemented, and an extension type may only implement its representation type, a supertype of it or another extension type (Dart language guide, *Extension types*), so `extension type NumberTile(int value) implements IMergeable<NumberTile>` does not compile. |
| Cost | One class with one integer, one check (a power of two, at least 2) and two operations. | One interface and one class, plus the loss of the bound. |

## Alternatives considered

| Option | Why not |
|---|---|
| Keep value objects in the client (the previous C-32) | 109 classes, about 60 of them wrappers of one primitive with no rule of their own; no requirement of the assignment asks for them, and each one must be explained (C-27). |
| Keep the classes and drop only the stereotype | Cosmetic: the same classes stay to be written, tested and explained. |
| `typedef Score = int` for every concept | Adds names without adding any check, so the diagram would promise an invariant that nothing enforces. |
| Extension types as zero-cost wrappers | Still one type per concept to explain, and they cannot implement `IMergeable` (see above). |

## Consequences

- The class model loses its single-primitive wrappers; the class that owns each rule checks it when it creates its object. `docs/domain-model.md` lists, for each invariant, the class that checks it.
- Two integers of different meaning can be confused by the compiler (`moves` and `seconds`). Named parameters, records with named fields and behavior tests through the public API cover it.
- `Board`'s map is still keyed by `Coordinate`, which compares by content; the topology still validates it (ADR-0004).
- The mappers of layer 3 still convert DTO primitives, and the domain still refuses bad values: a mapper calls the constructor, factory or builder that checks them.
- The class diagram draws no `«Value Object»` stereotype; every constructor is stored in `class-model.json` and drawn as an operation named like its class, with its parameters, without return type and without stereotype (`docs/diagrams/README.md`).
- The API keeps value objects where they protect a rule (C-32); the shared catalog says so in both repositories.
- Once this ADR is accepted, the value-object sentence of ADR-0003 (the generator state) and of ADR-0004 (the coordinate) no longer applies; each of those ADRs carries a note that points here.

## References

- Martin, *Clean Architecture* (2017), chapter 20: an entity binds critical business data with the rules that operate on it; the chapter asks for no category of objects below the entity.
- `docs/adr/0001-record-architecture-decisions.md`: an accepted ADR is changed by a new ADR, not by an edit.
