# Views

## Overview

SwiftUI screens for the Sola Reader iOS app. `RootView` is the scene's content
(created in [`../App/SolaReaderApp.swift`](../App/SolaReaderApp.swift),
which injects the `Library` environment object). It either shows the
`WelcomeView` folder picker or a `NavigationStack` that routes between
`FolderView` (an expandable folder tree with favorites, recents, and search)
and `DocumentView` (a single Markdown file rendered through `MarkdownWebView`,
or shown as raw source).

This package holds only presentation and navigation logic. File access,
caching, indexing, search, favorites/recents persistence, and the security-scoped
root bookmark belong to `Library` and `FileSystem` in
[`../Model/`](../Model/Library.swift). HTML rendering and the `mdfile` URL scheme
belong to [`../Web/`](../Web/MarkdownWebView.swift).

## Interface

| Symbol | Kind | Purpose |
| --- | --- | --- |
| `RootView` | `View` | App root. Owns the `Router` state, hosts the `NavigationStack`, handles the folder importer and foreground reload. `[RootView.swift:RootView]` |
| `WelcomeView` | `View` | Shown when no root folder is set, in the layout of the other Sola start screens: `BookIllustration`, a headline, *Choose folder* (sets `library.isPickingFolder`), *Try the sample notes* (`library.openSamples()`), `library.restoreError`, and a read-only note. `[RootView.swift:WelcomeView]` |
| `BigButtonStyle(primary:)` | `ButtonStyle` | The big filled or outlined Sola button. `[Theme.swift:BigButtonStyle]` |
| `Color.bg`, `.surface`, `.ink`, `.muted`, `.line`, `.brand`, `.brandInk`, `.danger` | `Color` | Sola palette, light and dark. `brand` is moss green `#4A7A12` / `#A6D86A`, the same as the `AccentColor` asset and the app icon. `[Theme.swift:Color]` |
| `LineArt(area:width:lineWidth:color:draw:)`, `Path.addFiddlehead(at:heading:radius:turns:left:)` | `View`, `Path` | Slim line drawings in icon coordinates (1024 canvas of `tools/make_icon.py`). `[LineArt.swift:LineArt]` |
| `BookIllustration` | `View` | The app-icon motif (open book, spine curling into a fiddlehead) for the welcome screen. `[LineArt.swift:BookIllustration]` |
| `FolderView(relativePath:)` | `View` | Folder list. `""` is the root, which also shows the favorites and recents sections. Provides name and content search, plus a toolbar menu. `[FolderView.swift:FolderView]` |
| `SearchScope` | `enum` (`names`, `contents`) | Search scope for `FolderView`. `[FolderView.swift:SearchScope]` |
| `FolderChildren(relativePath:showOtherFiles:)` | `View` | Lazily loaded contents of one folder (reads `library.children`, triggers `library.load`). `[FolderView.swift:FolderChildren]` |
| `TreeRow(item:showOtherFiles:)` | `View` | One tree row: folders get a `DisclosureGroup`, Markdown files get a `NavigationLink`, other files get a plain label. `[FolderView.swift:TreeRow]` |
| `FolderLabel`, `FileLabel` | `View` | Row labels. `FolderLabel` shows the folder name and favorite star. `FileLabel` shows the title, favorite star, relative modified date, and iCloud download state. `[FolderView.swift:FolderLabel]`, `[FolderView.swift:FileLabel]` |
| `ShortcutLabel(relativePath:systemImage:)` | `View` | Row label for favorites and recents, which only know a path. `[FolderView.swift:ShortcutLabel]` |
| `SearchResultRow(item:query:snippet:)` | `View` | Search hit with case- and diacritic-insensitive highlighting of the first match. `[FolderView.swift:SearchResultRow]` |
| `DocumentView(relativePath:)` | `View` | Markdown document screen: rendered/source toggle, font scaling, favorite, reload, open containing folder, share, and in-document link handling. `[DocumentView.swift:DocumentView]` |

`SearchKey` is `private` to `FolderView.swift` and is not part of the interface. `[FolderView.swift:SearchKey]`

### Dependencies used by this package

- Environment: `Library` (all views except the row labels; `@Environment(Library.self)`), `Router` (`FolderView`, `TreeRow`, `DocumentView`; `@Environment(Router.self)`), `\.scenePhase` (`RootView`, `DocumentView`), `\.openURL` (`DocumentView`). `[RootView.swift:RootView]`, `[FolderView.swift:FolderView]`, `[FolderView.swift:TreeRow]`, `[DocumentView.swift:DocumentView]`
- Model ([`../Model/Library.swift`](../Model/Library.swift), [`../Model/FileItem.swift`](../Model/FileItem.swift), [`../Model/FileSystem.swift`](../Model/FileSystem.swift), [`../Model/MarkdownPreprocessor.swift`](../Model/MarkdownPreprocessor.swift)): `Library`, `Router`, `Route`, `FileItem`, `ContentMatch`, `FileSystem.readText(at:)`, `FileSystem.itemExists(at:)`, `MarkdownPreprocessor.prepare(_:)`, `MarkdownPreprocessor.Document`, `MarkdownPreprocessor.wikiScheme`.
- Web ([`../Web/MarkdownWebView.swift`](../Web/MarkdownWebView.swift), [`../Web/LocalFileSchemeHandler.swift`](../Web/LocalFileSchemeHandler.swift)): `MarkdownWebView(document:documentPath:rootURL:fontScale:onLink:)`, `LocalFileSchemeHandler.scheme`. `[DocumentView.swift:DocumentView.content]`, `[DocumentView.swift:DocumentView.openLink]`

### `@AppStorage` keys (owned by this package)

| Key | Type / default | Declared in |
| --- | --- | --- |
| `fontScale` | `Double`, `1.0` | `[DocumentView.swift:DocumentView.fontScale]` |
| `showSource` | `Bool`, `false` | `[DocumentView.swift:DocumentView.showSource]` |
| `showOtherFiles` | `Bool`, `false` | `[FolderView.swift:FolderView.showOtherFiles]` |

## Invariants

- `FolderView`, `TreeRow`, and `DocumentView` read `Router` from the environment. `RootView` injects it only on its `NavigationStack` (`.environment(router)`), so these views must be shown inside that stack. Every view except the row labels also needs a `Library` in the environment. `[RootView.swift:RootView.body]`
- The `NavigationStack` is shown only when `library.rootURL != nil`. Otherwise `WelcomeView` is shown. `[RootView.swift:RootView.body]`
- `Route.folder(path)` maps to `FolderView`, and `Route.file(path)` maps to `DocumentView`. The stack root is always `FolderView(relativePath: "")`. `[RootView.swift:RootView.body]`
- The folder importer accepts only `.folder`. On success it calls `router.popToRoot()` before `library.setRoot(url)`. `[RootView.swift:RootView.body]`
- An empty `relativePath` means the root folder (`isRoot`). Favorites and recents appear only at the root. The root's tree section has a "Folders" header only when favorites or recents are non-empty. Below the root, that header shows the folder path instead. The *Pin folder* and *Go to main folder* menu items appear only below the root. `[FolderView.swift:FolderView.isRoot]`, `[FolderView.swift:FolderView.toolbarContent]`
- All visible text is English in code and translated to German in `../Localizable.xcstrings`. Strings built at run time (`searchPrompt`, `linkMessage`) use `String(localized:)`. `[FolderView.swift:FolderView.searchPrompt]`, `[DocumentView.swift:DocumentView.openLink]`
- DEBUG builds only: the launch argument `-debugOpen <path>` opens the sample notes and pushes that file or folder (`-debugOpen /` shows their root). Used for screenshots. `[RootView.swift:RootView.openDebugScreen]`
- The recents section shows at most the first 5 entries of `library.recents`. `[FolderView.swift:FolderView.recentsSection]`
- Favorites navigate through `Route(relativePath:)`, which can be a file or a folder. Recents and search hits always navigate through `Route.file`. `[FolderView.swift:FolderView.favoritesSection]`, `[FolderView.swift:FolderView.recentsSection]`, `[FolderView.swift:FolderView.searchResults]`
- Directories and Markdown files are always listed. Other files appear only when `showOtherFiles` is true, and only as non-navigable labels. `[FolderView.swift:FolderChildren.body]`, `[FolderView.swift:TreeRow.body]`
- Search runs in a `.task` keyed by `SearchKey(query: trimmedQuery, scope:)`. An empty trimmed query clears `contentMatches`. Name search is computed synchronously in `body`. Content search waits 250 ms (debounce) and checks `Task.isCancelled` before and after `library.searchContents`. `isSearchingContents` is reset whenever the query is empty or the scope is `names`, so a cancelled content search cannot leave the spinner showing. `[FolderView.swift:FolderView.runSearch]`, `[FolderView.swift:FolderView.searchResults]`
- `fontScale` changes in steps of 0.1, is clamped to the range [0.7, 2.0], and resets to 1. `[DocumentView.swift:DocumentView.toolbarContent]`
- `DocumentView` renders content only when `text`, `document`, and `library.rootURL` are all non-nil. `[DocumentView.swift:DocumentView.content]`
- `load()` does nothing if `library.url(for:)` returns nil. It replaces `text` and `document` only when the file content changed. It sets `loadError` only when no text has been loaded yet, so a failed reload keeps the content already on screen. `[DocumentView.swift:DocumentView.load]`
- Links are resolved in this order. `[DocumentView.swift:DocumentView.openLink]`
  1. `wiki:` hrefs go to `library.resolveWikiLink`. If nothing matches, an alert is shown.
  2. Any other URL scheme except `mdfile` goes to `openURL`.
  3. Anything else has its `#`/`?` suffix stripped, is percent-decoded, has any `mdfile://<host>` prefix removed, and is resolved against the document's folder with `FileItem.resolve`.
  4. An existing directory opens as a folder route.
  5. A Markdown filename opens as a file route.
  6. A target that doesn't exist is retried with each extension in `FileItem.markdownExtensions`, sorted (`[DocumentView.swift:DocumentView.markdownCandidates]`).
  7. Otherwise an alert is shown.

## Side Effects

- `UserDefaults` writes through `@AppStorage`: `fontScale` and `showSource` in `DocumentView`, and `showOtherFiles` in `FolderView`. `[DocumentView.swift:DocumentView]`, `[FolderView.swift:FolderView]`
- Persisted `Library` state changed by these views: `noteOpened` (on every `DocumentView` task for a new `relativePath`), `toggleFavorite`, `removeFavorites` (swipe to delete), `clearRecents`, `setExpanded`, `collapseAll`, `setRoot`, and `openSamples`. Persistence itself happens in `Library` ([`../Model/Library.swift`](../Model/Library.swift)). `[DocumentView.swift:DocumentView.body]`, `[FolderView.swift:FolderView]`, `[FolderView.swift:TreeRow]`, `[RootView.swift:RootView.body]`
- Disk reads:
  - `FileSystem.readText(at:)` runs in a `Task.detached(priority: .userInitiated)`. `[DocumentView.swift:DocumentView.load]`
  - `FileSystem.itemExists(at:)` is used for link resolution, both for the target and for the fallback candidates with a Markdown extension. These calls run in a `Task.detached(priority: .userInitiated)` and never on the main actor. `[DocumentView.swift:DocumentView.openLink]`, `[DocumentView.swift:DocumentView.markdownCandidates]`
  - `library.load`, `library.reload`, `library.ensureIndex`, and `library.searchContents` are called from the folder views. `[FolderView.swift:FolderChildren.body]`, `[FolderView.swift:FolderView.runSearch]`, `[FolderView.swift:FolderView.body]`
- Reload when the app returns to the foreground (`scenePhase == .active`): `RootView` calls `library.reload()`, and `DocumentView` reloads its file. `[RootView.swift:RootView.body]`, `[DocumentView.swift:DocumentView.body]`
- Navigation state changes go through `router.open(_:)` and `router.popToRoot()`, plus `NavigationLink(value:)` bound to `router.path`. `[RootView.swift:RootView.body]`, `[FolderView.swift:TreeRow]`, `[DocumentView.swift:DocumentView.openLink]`
- External handoff: `openURL` for web and other non-`mdfile` links, and `ShareLink` for the raw document text. `[DocumentView.swift:DocumentView.openLink]`, `[DocumentView.swift:DocumentView.toolbarContent]`
- `library.isPickingFolder = true` (from `WelcomeView` and `FolderView`'s toolbar) shows the system folder importer. `[RootView.swift:WelcomeView.body]`, `[FolderView.swift:FolderView.toolbarContent]`

## Verification

No test target exists. Run the CI build check from the repository root (from `.github/workflows/build.yml`):

```sh
./build.sh --sim
```
