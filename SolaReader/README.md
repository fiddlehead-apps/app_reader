# SolaReader

## Overview

Source root of the Sola Reader iOS/iPadOS app target. Xcode treats this folder
as a file-system-synchronized group (`PBXFileSystemSynchronizedRootGroup` in
`../SolaReader.xcodeproj/project.pbxproj`), so every file placed here becomes
target content automatically. The `README.md` contracts in this tree are the
exception: they are listed in the group's `membershipExceptions` and are not
bundled. A new contract file must be added to that list, or Xcode copies it
into the app and duplicate `README.md` names can collide.

The five packages form one read-only pipeline: App creates the model, Views
navigate it, Model reads the user's folder (or the sample notes), and
Web/Resources render Markdown.

Files directly in this folder, without code:

| File | Contents |
| --- | --- |
| `Localizable.xcstrings` | Every UI string. English is the source language, German the translation. |
| `InfoPlist.xcstrings` | The app name ("Sola Reader") in both languages. |
| `PrivacyInfo.xcprivacy` | Privacy manifest: no tracking, no collected data, and the reasons for the two "required reason" APIs: `UserDefaults` (`CA92.1`) and file timestamps of user-picked files (`3B52.1`). |
| `Assets.xcassets` | App icon (`icon-1024.png`, drawn by `../tools/make_icon.py`), `AccentColor` (moss green `#4A7A12` / `#A6D86A`) and `LaunchBackground`. |

## Subdirectories & Boundaries

- App: [`./App/README.md`](./App/README.md) - `@main` `SolaReaderApp`. Owns
  the single `Library` in `@State` and injects it into `RootView` with
  `.environment(library)`. Creating `Library` restores the security-scoped
  root bookmark (or the sample notes) and the persisted tree state.
- Model: [`./Model/README.md`](./Model/README.md) - Data and file-access
  layer. Defines `FileItem`/`Route` (root-relative path identity and
  `FileItem.resolve`), `FileSystem` (blocking, off-main-thread listing,
  coordinated single-file reads, iCloud placeholders, content search),
  `Library` and `Router` (`@MainActor @Observable`: root bookmark, cached
  listings, favorites/recents/expanded in `UserDefaults`, index, wiki-link
  resolution), `SampleNotes` (sample folder in Application Support) and
  `MarkdownPreprocessor` (front-matter split, `[[wiki]]` → `wiki:` links).
- Views: [`./Views/README.md`](./Views/README.md) - SwiftUI screens and the
  Sola look. `RootView` (welcome screen or `NavigationStack` that maps `Route`
  to a screen), `FolderView` (tree, favorites, recents, name/content search),
  `DocumentView` (rendered/source view, font scale, link resolution),
  `Theme.swift` (palette, `BigButtonStyle`) and `LineArt.swift` (line
  drawings, `BookIllustration`). Owns the `@AppStorage` keys `fontScale`,
  `showSource` and `showOtherFiles`.
- Web: [`./Web/README.md`](./Web/README.md) - `MarkdownWebView`
  (`UIViewRepresentable` around `WKWebView`; JSON payload in an HTML shell,
  `link` script message handler, `window.setScale`, CSP, and a navigation
  policy that allows only `mdfile://`) and `LocalFileSchemeHandler` (serves
  `mdfile://root/<relative path>` from the root folder, lexically confined by
  `FileItem.resolve`).
- Resources: [`./Resources/README.md`](./Resources/README.md) - In-page
  assets injected by Web. `render.js` (first-party: payload → `marked.parse` →
  sanitize in an inert template → DOM post-processing → link messages on tap),
  vendored `marked.umd.js` (v15.0.12, MIT, do not edit), and `style.css`.
