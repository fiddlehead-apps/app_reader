# Sola Reader (iOS) Blueprint

## System Overview

Sola Reader shows a folder of Markdown notes as a tree and renders every
note. It only reads: it never changes a file. It is one of the Sola apps by
Fiddlehead ([fiddlehead.eu](https://fiddlehead.eu)). The app uses SwiftUI and
has no package dependencies. Rendering uses the vendored
[marked](https://github.com/markedjs/marked) v15.0.12 (MIT, see
`THIRD_PARTY_LICENSE_marked.md`). It runs on iPhone and iPad with iOS 17 or
later, in English and German.

- There is no server and no account. Notes are read from the folder you pick,
  in place.
- It shares its look with the other Sola apps. The accent color is moss green
  (`Color.brand`, `#4A7A12`, dark `#A6D86A`).

### What the app does

- **Pick a folder once.** *Choose folder* opens the Files picker. The app
  remembers access as a security-scoped bookmark and reopens the folder on the
  next launch. *Try the sample notes* opens a small built-in folder of notes
  instead, for a first look.
- **Tree.** Folders expand in place, and the expanded state is remembered. A
  folder can also be opened on its own (swipe or context menu). Other files
  are hidden unless *Show other files* is on.
- **Read.** GitHub-flavored Markdown: tables, task lists, code blocks, light
  and dark mode, adjustable font size. YAML front matter becomes a folding
  *Metadata* box. *Show source* shows the plain text, and *Share text* shares
  it.
- **Follow links.** Relative links (`[Plan](../Projects/Plan.md)`), links
  without an extension, Obsidian wiki links (`[[Note]]`, `[[Note|Alias]]`),
  anchors (`#heading`) and relative images work inside the app. Web links open
  in Safari.
- **Search** file names or contents, in the whole folder or in the open
  subfolder.
- **Pinned and recent** notes on the start screen.
- **iCloud.** Files that aren't downloaded yet show a cloud and download when
  opened. Everything is reread when the app comes back to the foreground.

## Local Interface & Invariants

- `build.sh`: builds Sola Reader and installs it on the iPhone.

  | Command | What it does |
  | --- | --- |
  | `./build.sh` | Release build for the device, then install |
  | `./build.sh --no-install` | Release build for the device, no install |
  | `./build.sh --install-only` | Install the last build without building |
  | `./build.sh --sim` | Debug build for the simulator without signing, as a quick compile check |
  | `./build.sh --archive` | Release archive in `~/Library/Developer/Xcode/Archives/`, for uploading from the Organizer |
  | `./build.sh --testflight` | Release archive, then upload to App Store Connect with `Config/ExportOptions-TestFlight.plist` |
  | `./build.sh -h` | Show help |

  - Environment: `DEVICE_ID` (default: the one paired physical iPhone),
    `TEAM_ID` (passed as `SOLA_TEAM`) and `BUILD_DIR` (default
    `/tmp/sola-build`). For `--archive` and `--testflight`: `BUILD_NUMBER`
    (default: date and time as `YYYYMMDD.HHMM`, passed as
    `CURRENT_PROJECT_VERSION`) and, optionally, an App Store Connect API key in
    `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_PATH`. Without the key, the
    upload uses the account signed in to Xcode.
  - `--install-only` and `--no-install` can't be combined (exit code 2), and
    an unknown argument exits with code 2. The exit code is 1 if any step
    failed.
  - Builds go outside `~/Documents`, because iCloud file attributes break code
    signing.
  - Side effects: writes builds and logs (`reader-*.log`) to `$BUILD_DIR`, and
    installs the app with `xcrun devicectl device install app`.
- `Config/Config.xcconfig`: `BUNDLE_ID_PREFIX = eu.fiddlehead.sola` (the app
  is `$(BUNDLE_ID_PREFIX).reader`) and `SOLA_TEAM`, which becomes
  `DEVELOPMENT_TEAM`. It optionally includes `../../sola-local.xcconfig` (next
  to the repositories, not in git) for local overrides.
- `Config/SolaReader-Info.plist` holds only three keys:
  `ITSAppUsesNonExemptEncryption` (`NO`, so App Store Connect skips the export
  compliance question), `LSHasLocalizedDisplayName` and `UILaunchScreen`. All
  other Info.plist keys are generated from `INFOPLIST_KEY_*` build settings
  (`GENERATE_INFOPLIST_FILE = YES`).
- `SolaReader.xcodeproj`: one target and one scheme, both named `SolaReader`;
  the product is `Sola Reader.app`. The `SolaReader/` folder is a synchronized
  group, so new files there join the target automatically. The six
  `README.md` contracts are excluded through `membershipExceptions`.

## Subdirectories & System Boundaries

- SolaReader: [`./SolaReader/README.md`](./SolaReader/README.md) - the app
  source. Groups five packages:
  - App: [`./SolaReader/App/README.md`](./SolaReader/App/README.md) -
    `@main SolaReaderApp`. Owns the single `Library` and injects it into
    `RootView`.
  - Model: [`./SolaReader/Model/README.md`](./SolaReader/Model/README.md) -
    `FileItem`/`Route`, `FileSystem`, `Library`/`Router`, `SampleNotes`,
    `MarkdownPreprocessor`. Covers the root bookmark, folder listing, iCloud
    placeholders, coordinated reads, persisted tree state, search index, and
    wiki links.
  - Views: [`./SolaReader/Views/README.md`](./SolaReader/Views/README.md) -
    `RootView`, `WelcomeView`, `FolderView`, `DocumentView`, theme and line
    art. Handles navigation, search UI, document display, and link
    resolution.
  - Web: [`./SolaReader/Web/README.md`](./SolaReader/Web/README.md) -
    `MarkdownWebView` (`WKWebView` bridge) and `LocalFileSchemeHandler`
    (`mdfile://root/`).
  - Resources:
    [`./SolaReader/Resources/README.md`](./SolaReader/Resources/README.md) -
    `render.js`, vendored `marked.umd.js`, and `style.css`.
- tools: [`./tools/README.md`](./tools/README.md) - `make_icon.py` draws the
  app icon. It needs Pillow.
- TestFlight: [`./TestFlight/GUIDE.md`](./TestFlight/GUIDE.md) - from this
  repository to testers and the App Store, step by step.
- appstore: [`./appstore/metadata.md`](./appstore/metadata.md) - every text
  App Store Connect asks for, in German and English, plus screenshots in
  `appstore/screenshots/`.

## Global Invariants

- **Read-only toward user files.** No component writes into the chosen folder.
  `FileSystem` only reads (`list`, `markdownFiles`, `readData`/`readText`,
  `search`), and `LocalFileSchemeHandler` serves reads only. Persistent writes
  go only to `UserDefaults` and to the app's own sample folder (see Global
  Side Effects).
- **Root-relative paths are the shared identity.** `FileItem.relativePath`
  (`""` = root, `/`-joined, no leading slash) keys `Library` state, `Route`
  values, and `mdfile://root/<path>` URLs. Both `DocumentView.openLink` and
  `LocalFileSchemeHandler` normalize through `FileItem.resolve`, which never
  goes above the root.
- **Environment wiring.** `SolaReaderApp` must inject `Library`. `RootView`
  injects `Router` only on its `NavigationStack`, so `FolderView`, `TreeRow`,
  and `DocumentView` must be shown inside that stack.
- **Threading.** `Library` and `Router` are `@MainActor`. `FileSystem` calls
  block and must run off the main thread (`Task.detached` or a global queue).
  This includes `FileSystem.itemExists` during link resolution in
  `DocumentView`.
- **Document content never runs script.** Markdown files are untrusted input.
  Three independent layers enforce this. `render.js` sanitizes the rendered
  HTML in an inert `<template>`. The HTML shell sets a `script-src 'none'`
  CSP. `MarkdownWebView` allows only `mdfile://` navigations. As a result,
  every `link` message, and so every `openURL` handoff, comes from a user tap.
- **iCloud folders are never read through coordination.** Only single-file
  reads go through `NSFileCoordinator`. A coordinated folder read could
  download the entire folder.
- **Swift/JS bridge names must match on both sides.** These are: the message
  handler `link`, the function `window.setScale`, the payload keys `markdown`,
  `frontMatter`, `scale` and `metadataLabel`, and the DOM ids `#payload` and
  `#content` (`MarkdownWebView.swift` ↔ `render.js`). `marked.umd.js` must
  load before `render.js`.
- **Two languages.** Every visible string is English in code and German in
  `SolaReader/Localizable.xcstrings`. A new string needs a German entry there.
- **Synchronized folder membership.** Every file under `SolaReader/` becomes
  target content automatically. The `README.md` contracts are excluded through
  `membershipExceptions` in `SolaReader.xcodeproj/project.pbxproj`. Add any
  new contract file to that list.

## Global Side Effects

- **Security-scoped access** to the user-chosen folder. A bookmark is stored
  under the `UserDefaults` key `rootBookmark` and is restored at launch,
  refreshed when stale, and removed when it cannot be resolved (`Library`).
- **`UserDefaults.standard` keys:**
  - `Library`: `rootBookmark`, `rootIsSampleNotes`, `expandedFolders`,
    `favorites`, `recents`.
  - `@AppStorage` in Views: `fontScale`, `showSource`, `showOtherFiles`.
- **Sample notes.** `SampleNotes.install()` empties and rewrites
  `Application Support/Sample Notes/` when the samples are opened, and on every
  launch while they are the root.
- **iCloud downloads.** `FileSystem.readData` calls
  `startDownloadingUbiquitousItem` when a document is opened (`DocumentView`)
  and when an embedded image is requested (`LocalFileSchemeHandler`).
- **Network.** The app makes no requests of its own. A note that embeds an
  image from the web (`![](https://…)`) makes the web view load it from that
  server, as a browser would. The CSP does not block images.
- **External handoff.** A tapped link with another scheme, such as a web
  link, goes to `openURL`. `ShareLink` shares the raw document text.

## Building

`./build.sh` builds for the iPhone and installs the app. `./build.sh --sim`
only builds for the simulator, as a quick check. `../build-sola-apps.sh
reader` builds it together with the other Sola apps.

The free Personal Team may create only 10 new App IDs in 7 days. If the first
iPhone build fails because of that, wait, or sign with the paid team
(`SOLA_TEAM` in `../sola-local.xcconfig`).

Debug builds accept `-debugOpen <path>`: it opens the sample notes and shows
that file or folder, for example `-debugOpen Welcome.md` or `-debugOpen /`.
The screenshots in `appstore/screenshots/` were made this way, on an iPhone
6.9″ and an iPad 13″ simulator.

To rebuild the icon, run `python3 tools/make_icon.py`.

To ship a beta or a release, follow [TestFlight/GUIDE.md](./TestFlight/GUIDE.md).

## System Verification

- Run: `./build.sh --sim` (compile check; the project has no test target). CI
  runs the same simulator build (`.github/workflows/build.yml`).
