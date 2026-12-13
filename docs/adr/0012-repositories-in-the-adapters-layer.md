# ADR-0012: Every repository lives in the interface adapters layer

- **Status:** Accepted
- **Date:** 2026-12-02
- **Proposed by:** Eduard Velasco
- **Deciders:** Eduard Velasco, Ali Dahouk, Valentina Maza, through the review of the pull request that sets this status
- **Requirements:** C-05, C-24a, FR-09, FR-10, FR-11, FR-18, NFR-02, NFR-03, NFR-06
- **Amends:** ADR-0007 (the sentence that puts the adapters over `shared_preferences` and `flutter_secure_storage` in `app/`)

## Context

ADR-0007, amended on 2026-12-01, put the drift repositories in `hexablock_adapters` and the repositories of the preferences and of the session (`SharedPreferencesRepository`, `SecureSessionStore`) in `app/`, the frameworks layer, because `shared_preferences` and `flutter_secure_storage` are Flutter plugins and `hexablock_adapters` is a plain Dart package.

The assignment places them otherwise (§3.4): layer 3 holds "the implementations of the repositories (they adapt the data layer to the port defined in the use cases)", and layer 4 holds "the local database (SQLite, Hive, Room)". The course notes on Clean Architecture do the same: the repository implementation is an adapter of layer 3, and the database is a driver of layer 4. The assignment overrides the repository's own rules (`AGENTS.md` §2), and the audit of the model (2026-12-02, finding AM-79, decision D-4) asks to follow it.

The model already solves the same problem once: `IAssetReader` is a port declared in layer 3 for the level repository, and `FlutterAssetReader`, in `app/`, implements it over Flutter's asset bundle.

## Decision

1. **Every repository implementation is in `hexablock_adapters`.** Besides the drift repositories, `KeyValuePreferencesRepository` implements `IPreferencesRepository` and `SecureSessionStore` implements `ISessionStore`, both in `hexablock_adapters/persistence`.
2. **They reach the plugins through ports of layer 3.** `IKeyValueStore` (`contains`, `read`, `write`) and `ISecureStorage` (`contains`, `read`, `write`, `delete`) are output ports declared in `hexablock_adapters`, where the repositories use them (`AGENTS.md` §3: a port lives in the layer that uses it).
3. **The plugins stay in `app/` as drivers.** `SharedPreferencesStore` implements `IKeyValueStore` over `SharedPreferencesAsync`, and `FlutterSecureStore` implements `ISecureStorage` over `FlutterSecureStorage`. Each one only forwards to the plugin: what is stored under which key, and how a `Preferences` or an `AuthSession` becomes text, is the repository's.
4. `hexablock_adapters` stays a plain Dart package, as ADR-0007 wants: none of these classes imports Flutter.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep both repositories in `app/` (ADR-0007 as amended on 2026-12-01) | Contradicts §3.4 of the assignment, which overrides the repository's rules, and leaves the mapping of `Preferences` and `AuthSession` in the frameworks layer, where the tests need Flutter. |
| Make `hexablock_adapters` a Flutter package | Breaks ADR-0003 and ADR-0007: the view models and repositories would no longer test without Flutter. |
| Call the plugins from layer 3 through a Dart-only fork | No such maintained package exists for the secure storage of the operating system. |

## Consequences

- Two ports and two drivers more in the model; the drivers are a few lines each.
- The repositories of the preferences and the session are tested in plain Dart with in-memory doubles of `IKeyValueStore` and `ISecureStorage` (`AGENTS.md` §5).
- Swapping `shared_preferences` or `flutter_secure_storage` before the defense (C-31) is a new driver in `app/` and a line in the composition root; the repositories do not change.
- **Affects app #33:** `SharedPreferencesRepository` in `app/lib/platform/` becomes `KeyValuePreferencesRepository` in `hexablock_adapters` plus `SharedPreferencesStore` in `app/`.

## References

- Assignment §3.4, layers 3 and 4.
- Martin, *Clean Architecture* (2017), chapter 22 (The Clean Architecture) and chapter 30 (The Database Is a Detail).
- ADR-0007 (local data and view models), ADR-0003 (one Dart package per layer).
