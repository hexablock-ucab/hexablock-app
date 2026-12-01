# ADR-0002: Flutter and Dart for the game client

- **Status:** Accepted
- **Date:** 2026-11-25 (proposed 2026-10-28)
- **Proposed by:** Eduard Velasco
- **Deciders:** Eduard Velasco, Ali Dahouk, Valentina Maza
- **Requirements:** C-01, C-02, C-16d, C-19, C-25, C-30

## Context

The assignment leaves the technology open (Flutter, React Native, Unity, Godot, Kotlin and others) but requires generic programming with bounded generics (C-02, C-19), widget tests (C-25) and an Android or iOS executable (C-16d).

## Decision

Use Flutter (stable channel) and Dart 3 for the client.

Amended on 2026-12-01 (task 0001, PR #25):

- Flutter is pinned to 3.47.8 (Dart 3.13.7) until the defense: in CI, in the README and in the `environment` of `app/pubspec.yaml`. A version change in the last weeks could break the build the professor tests.
- Material widgets come from the `material_ui` package, not from `package:flutter/material.dart`. The SDK copy is frozen since Flutter 3.44 and deprecated in 3.50; `material_ui` is maintained by the Flutter team and works with 3.47.8. Migrating while the app has two screens costs minutes; every screen added on the old import would have to migrate later.

## Alternatives considered

| Option | Why not |
|---|---|
| Unity / Godot | Strong for real-time games, but heavy for turn-based puzzles; the engine framework tends to invade the domain, and generic programming and unit testing are less natural. |
| React Native | Viable, but TypeScript generics are erased at runtime and mobile canvas rendering needs extra libraries. |
| Kotlin (Android only) | Good generics, but locks the app to Android. |

## Consequences

- Dart generics are reified and support bounds (`T extends Mergeable<T>`), which fits C-19f.
- `flutter_test` gives unit and widget tests out of the box; `integration_test` covers navigation.
- The board is drawn with `CustomPainter`; no game engine (such as Flame) is needed for turn-based puzzles, which keeps dependencies few.
- The official `dart-flutter` Claude Code plugin and the Dart MCP server support AI-assisted work.
- The app must also be installable on iOS (C-30). An iOS build needs a Mac with Xcode; two team members have one. Distribution through TestFlight needs a paid Apple Developer Program membership; direct installation from a Mac works with a free account but must be repeated after a few days. The team chooses the route in a follow-up ADR.
