# Model

## Overview

The data and file-access layer of the Sola Reader iOS app. It owns the
user-chosen root folder (a security-scoped bookmark), lists folders and finds
markdown files below that root, including undownloaded iCloud placeholders.
It reads files through `NSFileCoordinator` and keeps the tree state
(expanded folders, favorites, recents) in `UserDefaults`. It also prepares
markdown text for rendering by splitting off YAML front matter and rewriting
Obsidian-style `[[wiki links]]`.

Every file is addressed by a **relative path** from the root folder
(`"Folder/Note.md"`; `""` is the root itself). These types are used by
`SolaReader/App` (creates `Library`), `SolaReader/Views` (`Router`,
search, document loading, link handling), and `SolaReader/Web`
(`MarkdownPreprocessor.Document`, `FileSystem.readData`, `FileItem.resolve`).

The directory has no subdirectories.

## Interface

### `FileItem.swift`

- `struct FileItem: Identifiable, Hashable, Sendable`: one file or folder.
  Stored fields are `relativePath`, `name`, `isDirectory`, `isDownloaded`, and
  `modified: Date?`. `id` is `relativePath`. [FileItem.swift:FileItem]
  - Computed: `isMarkdown`, `title` (the name without its markdown extension),
    and `parentPath`. [FileItem.swift:FileItem.isMarkdown, FileItem.title, FileItem.parentPath]
  - `static let markdownExtensions = ["md", "markdown", "mdown", "mkd", "mkdn"]`
    and `static func isMarkdownName(_:)` (case-insensitive extension check).
    [FileItem.swift:FileItem.markdownExtensions, FileItem.isMarkdownName]
  - `static func parent(of:)` and `static func join(_:_:)`: helpers for
    relative paths. [FileItem.swift:FileItem.parent, FileItem.join]
  - `static func resolve(_ link:, relativeTo base:) -> String`: resolves `.`,
    `..`, and empty path segments against `base`. A leading `/` makes the link
    relative to the root. [FileItem.swift:FileItem.resolve]
- `enum Route: Hashable { case folder(String), file(String) }`.
  `init(relativePath:)` gives `.file` for markdown names and `.folder` for
  everything else. [FileItem.swift:Route]

### `FileSystem.swift`

- `struct ContentMatch: Identifiable, Sendable`: a search hit with an `item`
  and a `snippet`. [FileSystem.swift:ContentMatch]
- `enum FileSystem`: static, blocking file access.
  [FileSystem.swift:FileSystem]
  - `list(directory:relativePath:) throws -> [FileItem]`: one folder level,
    folders first, then by name (`localizedStandardCompare`).
    [FileSystem.swift:FileSystem.list]
  - `markdownFiles(root:) -> [FileItem]`: every markdown file below `root`,
    sorted by relative path. [FileSystem.swift:FileSystem.markdownFiles]
  - `itemExists(at:) -> (exists: Bool, isDirectory: Bool)`: like
    `FileManager.fileExists`, but also finds the `.Name.icloud` placeholder.
    A placeholder hit always reports `isDirectory: false`.
    [FileSystem.swift:FileSystem.itemExists]
  - `readData(at:) throws -> Data` and `readText(at:) throws -> String`:
    coordinated reads. Text is decoded as UTF-8, with invalid bytes replaced
    instead of failing. [FileSystem.swift:FileSystem.readData, FileSystem.readText, FileSystem.decode]
  - `search(_:in:root:limit: Int = 200) async -> [ContentMatch]`: full-text
    search (ignores case and diacritics) with a snippet of about 40 characters
    before and 80 after the first hit. [FileSystem.swift:FileSystem.search, FileSystem.snippet]

### `Library.swift`

- `@MainActor @Observable final class Library`: the root folder, cached
  folder listings, tree state, and the markdown index. [Library.swift:Library]
  - Observable state: `rootURL`, `restoreError`, `isPickingFolder`, `children`
    (keyed by relative path), `loadErrors`, `expanded`, `favorites`,
    `recents`, `index`, `isIndexing`, `isShowingSamples`, and `rootName`
    (the localized "Sample notes" while the samples are open, otherwise the
    folder's name). [Library.swift:Library]
  - Root: `setRoot(_:)`, `openSamples()`, `url(for:) -> URL?`. There is no
    API to clear the root. It can only be replaced, by a chosen folder or by
    the sample notes. [Library.swift:Library.setRoot, Library.openSamples, Library.url]
  - Folders: `load(_:force:) async`, `reload() async`.
    [Library.swift:Library.load, Library.reload]
  - Tree state: `isExpanded(_:)`, `setExpanded(_:_:)`, `collapseAll()`.
    [Library.swift:Library.isExpanded, Library.setExpanded, Library.collapseAll]
  - Favorites and recents: `isFavorite(_:)`, `toggleFavorite(_:)`,
    `removeFavorites(at:)`, `noteOpened(_:)`, `clearRecents()`.
    [Library.swift:Library.toggleFavorite, Library.noteOpened, Library.clearRecents]
  - Index and search: `ensureIndex() async`, `searchNames(_:below:)`,
    `searchContents(_:below:) async`, and `resolveWikiLink(_:from:) async -> String?`.
    [Library.swift:Library.ensureIndex, Library.searchNames, Library.searchContents, Library.resolveWikiLink]
- `@MainActor @Observable final class Router`: a navigation stack
  (`path: [Route]`) with `open(_:)` and `popToRoot()`. [Library.swift:Router]

### `SampleNotes.swift`

- `enum SampleNotes` [SampleNotes.swift:SampleNotes]
  - `install() throws -> URL`: empties and rewrites
    `Application Support/Sample Notes/` with a few notes (headings, links, wiki
    links, a table, a task list, front matter, an SVG image) and returns the
    folder. The set is German when the app runs in German, otherwise English.
    [SampleNotes.swift:SampleNotes.install]
  - `welcomePath` (pinned when the samples open) and `expandedPaths` (folders
    that start expanded), both in the same language.
    [SampleNotes.swift:SampleNotes.welcomePath, SampleNotes.expandedPaths]

### `MarkdownPreprocessor.swift`

- `enum MarkdownPreprocessor` [MarkdownPreprocessor.swift:MarkdownPreprocessor]
  - `struct Document { frontMatter: String?; body: String }`.
    [MarkdownPreprocessor.swift:MarkdownPreprocessor.Document]
  - `static let wikiScheme = "wiki:"`: the URL scheme prefix given to
    converted wiki links. [MarkdownPreprocessor.swift:MarkdownPreprocessor.wikiScheme]
  - `prepare(_:) -> Document`: changes CRLF line endings to LF, splits off
    front matter, then converts wiki links. [MarkdownPreprocessor.swift:MarkdownPreprocessor.prepare]
  - `splitFrontMatter(_:) -> (String?, String)` and `convertWikiLinks(_:) -> String`.
    [MarkdownPreprocessor.swift:MarkdownPreprocessor.splitFrontMatter, MarkdownPreprocessor.convertWikiLinks]

## Invariants

- **Relative paths are the identity.** `FileItem.id` is `relativePath`. The
  root is `""`, and child paths are joined with `/`, with no leading slash.
  `Library.children`, `expanded`, `favorites`, and `recents` all store these
  strings. [FileItem.swift:FileItem.id, FileItem.join; Library.swift:Library.url]
- **`FileItem.resolve` never leaves the root.** A `..` at the root is dropped
  instead of going above it. [FileItem.swift:FileItem.resolve]
- **Run `FileSystem` off the main thread.** The type's doc comment says
  "Call from background tasks only." `Library` calls `list` and
  `markdownFiles` inside `Task.detached(priority: .userInitiated)`.
  `search` is a nonisolated `async` function. Under the target's
  `SWIFT_VERSION = 5.0` it runs off the main actor and stops when the task is
  cancelled. [FileSystem.swift:FileSystem; Library.swift:Library.load, Library.ensureIndex; FileSystem.swift:FileSystem.search]
- **Never list folders through `NSFileCoordinator`.** A coordinated read of an
  iCloud folder can start a download of everything inside it, so `list` uses
  plain `FileManager.contentsOfDirectory`. Only single-file reads
  (`readData`/`readText`) are coordinated. [FileSystem.swift:FileSystem.list, FileSystem.readData]
- **iCloud placeholders are shown under their real name.** A
  `.Name.md.icloud` entry becomes a `FileItem` named `Name.md` with
  `isDownloaded == false`. `isDownloaded` is also `false` for a file whose
  `ubiquitousItemDownloadingStatus` is `.notDownloaded`. If a placeholder and
  the real file both appear in one listing, `list` keeps the downloaded one.
  Other dot-prefixed (hidden) entries are skipped, and `markdownFiles` does
  not walk into hidden folders.
  [FileSystem.swift:FileSystem.item, FileSystem.list, FileSystem.markdownFiles]
- **`markdownFiles` stays inside the root.** It compares symlink-resolved,
  standardized path components and skips any URL that is not below `root`.
  Enumerator errors are ignored. [FileSystem.swift:FileSystem.markdownFiles]
- **Content search reads only downloaded files.** `search` skips files with
  `isDownloaded == false`, reads them with `Data(contentsOf:)` (no
  coordination), and stops after `limit` (default 200) matches.
  [FileSystem.swift:FileSystem.search]
- **`Library` and `Router` run on the main actor.** All state changes happen
  there. [Library.swift:Library, Router]
- **One load per folder at a time.** `load` returns early if the folder is
  already loading, or is already cached and `force` is false. If loading fails,
  the error goes into `loadErrors[path]` and `children[path]` is set to `[]` if
  it was not cached. [Library.swift:Library.load]
- **Searches use the index as it is.** `searchNames` and `searchContents` do
  not build the index. Call `ensureIndex()` first, as
  `SolaReader/Views/FolderView.swift` does. `ensureIndex` waits while
  another build runs, checking every 100 ms, and does nothing if the index is
  current. `reload()` and a root change mark the index stale.
  [Library.swift:Library.searchNames, Library.searchContents, Library.ensureIndex, Library.reload, Library.resetState]
- **`searchNames` puts title matches first.** Files whose title contains the
  query come before files that match only on their relative path.
  [Library.swift:Library.searchNames]
- **Wiki-link resolution.** `resolveWikiLink` builds the index first. It
  matches without regard to case and ignores a markdown extension on the
  target. A candidate's title must equal the last path segment of the target,
  and its path must equal the target or end with `/target`. If several match,
  the one closest in the folder tree to the linking file wins.
  [Library.swift:Library.resolveWikiLink, Library.distance]
- **Changing the root resets per-root state.** `setRoot` clears `children`,
  `loadErrors`, and `index`, and empties `expanded`, `favorites`, and
  `recents`. `openSamples` does the same, then pins `SampleNotes.welcomePath`
  and expands `SampleNotes.expandedPaths`. [Library.swift:Library.setRoot, Library.openSamples, Library.resetState]
- **The sample folder has no bookmark.** It lives in the app's own container,
  whose path can change with app updates. So `openSamples` deletes the
  bookmark and sets the `rootIsSampleNotes` flag instead, and `restoreRoot`
  reinstalls the samples on every launch while the flag is set. `setRoot`
  clears the flag. [Library.swift:Library.openSamples, Library.restoreRoot, Library.setRoot]
- **`recents` holds at most 8 entries**, newest first, with no duplicates.
  [Library.swift:Library.maxRecents, Library.noteOpened]
- **`Router.open` skips a repeat.** It does not push a route equal to the one
  already on top. [Library.swift:Router.open]
- **Front matter** is recognized only when the first line is `---`. It ends at
  the next `---` or `...` line. Front matter that is empty or only whitespace
  becomes `nil`. With no closing line, the whole text stays in the body.
  [MarkdownPreprocessor.swift:MarkdownPreprocessor.splitFrontMatter]
- **Wiki-link rewriting.** Lines inside fenced code blocks (```` ``` ```` or
  `~~~`) are left unchanged. Inline code spans are not detected, so a
  `[[...]]` inside backticks is still rewritten. `![[x.png]]` (`png`, `jpg`,
  `jpeg`, `gif`, `webp`, `heic`, `svg`) becomes a normal markdown image.
  Every other `[[Target#Heading|Alias]]`, including non-image embeds, becomes
  `[label](<wiki:Target>)`. The `#Heading` part never appears in the link
  target. The label is the alias if there is one. Otherwise it is
  `Target › Heading`. `[` and `]` in labels are escaped. [MarkdownPreprocessor.swift:MarkdownPreprocessor.convertWikiLinks, MarkdownPreprocessor.convertLine, MarkdownPreprocessor.escape]

## Side Effects

- **Security-scoped access:**
  - `setRoot` calls `startAccessingSecurityScopedResource()` on the new URL.
    After the bookmark is saved, it calls `stopAccessingSecurityScopedResource()`
    on the previous root. If saving the bookmark fails, it stops access to the
    new URL and sets `restoreError` (a localized message).
  - `restoreRoot`, called from `init`, resolves the saved bookmark and starts
    access. It writes a fresh bookmark if the saved one is stale, and deletes
    it if it cannot be resolved.

  [Library.swift:Library.setRoot, Library.restoreRoot]
- **`UserDefaults.standard` keys:**
  - `rootBookmark` (`Data`): bookmark of the chosen root folder.
  - `expandedFolders` (`[String]`): expanded folder paths.
  - `favorites` (`[String]`): favorite paths.
  - `recents` (`[String]`): recently opened paths.
  - `rootIsSampleNotes` (`Bool`): the root is the sample folder.

  `persist()` writes `expandedFolders`, `favorites` and `recents` after every
  change to them, and in `setRoot` and `openSamples`. `init` reads all five.
- **Sample notes:** `SampleNotes.install()` deletes and rewrites
  `Application Support/Sample Notes/`, from `openSamples` and from
  `restoreRoot` on every launch in sample mode. It touches nothing else.
  [SampleNotes.swift:SampleNotes.install]
  [Library.swift:Library.Key, Library.init, Library.persist]
- **iCloud download and coordinated read:** `readData` calls
  `FileManager.startDownloadingUbiquitousItem(at:)` and ignores any error. It
  then reads through `NSFileCoordinator().coordinate(readingItemAt:options: [.withoutChanges])`,
  which blocks until the file is available. [FileSystem.swift:FileSystem.readData]
- **Blocking disk access:** `list` and `markdownFiles` read the file system
  with `FileManager` (`contentsOfDirectory`, `enumerator`, resource values),
  and `search` reads file contents. None of them write to disk.
  [FileSystem.swift:FileSystem.list, FileSystem.markdownFiles, FileSystem.search]
- **Detached tasks:** `Library.load` and `Library.ensureIndex` start
  `Task.detached(priority: .userInitiated)` work and wait for it.
  [Library.swift:Library.load, Library.ensureIndex]
- `FileItem` and `MarkdownPreprocessor` have no side effects: they only
  transform strings. [FileItem.swift:FileItem; MarkdownPreprocessor.swift:MarkdownPreprocessor]

## Verification

There is no test target. Run the CI build check (from
`.github/workflows/build.yml`) from the repository root:

- Run: `./build.sh --sim`
