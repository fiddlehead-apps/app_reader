# App

## Overview

The SwiftUI application entry point for Sola Reader. It defines the `@main`
`App` type, creates the shared `Library` model, and shows `RootView` in a
`WindowGroup` with that `Library` injected into the SwiftUI environment. This
directory has no subdirectories.

## Interface

- `SolaReaderApp` (`@main struct`, conforms to `App`): the process entry
  point. [SolaReaderApp.swift:SolaReaderApp]
- `SolaReaderApp.body: some Scene`: returns a `WindowGroup` that shows
  `RootView()` with `.environment(library)` applied.
  [SolaReaderApp.swift:SolaReaderApp.body]
- Cross-package dependencies:
  - `Library` (`@MainActor @Observable final class`), defined in
    [`../Model/Library.swift`](../Model/Library.swift).
  - `RootView` (`View`), defined in
    [`../Views/RootView.swift`](../Views/RootView.swift).

## Invariants

- `SolaReaderApp` creates one `Library` and holds it in a private `@State`
  property. It lasts as long as the `App` value and is not recreated when
  `body` is evaluated again. [SolaReaderApp.swift:SolaReaderApp.library]
- `RootView.swift` reads the model through `@Environment(Library.self)`, so the
  `.environment(library)` modifier on `RootView()` must stay in place. Without
  it, that environment lookup fails at runtime.
  [SolaReaderApp.swift:SolaReaderApp.body] [../Views/RootView.swift:RootView]

## Side Effects

- Creating `Library()` at launch runs `Library.init`. That initializer:
  - reads the `expanded`, `favorites`, and `recents` string arrays from
    `UserDefaults.standard`.
  - calls `restoreRoot()`. If saved `rootBookmark` data exists, `restoreRoot()`
    resolves it to a URL, calls `startAccessingSecurityScopedResource()` on
    that URL, and sets `rootURL`. If the bookmark is stale, it writes a fresh
    one to `UserDefaults`. If resolving fails, it sets `restoreError` and
    removes the bookmark from `UserDefaults`.

  [SolaReaderApp.swift:SolaReaderApp.library]
  [../Model/Library.swift:Library.init] [../Model/Library.swift:Library.restoreRoot]

## Verification

There is no test target. This is the CI build check from
`.github/workflows/build.yml`, run from the repository root:

- Run: `./build.sh --sim`
