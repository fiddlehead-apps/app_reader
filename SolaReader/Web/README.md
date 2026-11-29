# Web

## Overview

The `Web` package renders a preprocessed markdown document inside a `WKWebView`
for SwiftUI. `MarkdownWebView` embeds the document as a JSON payload in a small
HTML shell and injects `marked.umd.js` and `render.js` from the app bundle
(source: [`../Resources/render.js`](../Resources/render.js)). The JavaScript
renders the page. Link taps go back to SwiftUI through a script message handler.
`LocalFileSchemeHandler` serves files from the user's chosen root folder under
the custom `mdfile://root/` scheme, so relative image paths in markdown resolve
to local files.

All symbols are module-internal. Nothing is declared `public`.

## Interface

- `MarkdownWebView` (`UIViewRepresentable`): takes `document: MarkdownPreprocessor.Document`, `documentPath: String`, `rootURL: URL`, `fontScale: Double` and `onLink: (String) -> Void`. Used by `Views/DocumentView.swift`. `[MarkdownWebView.swift:MarkdownWebView]`
- `MarkdownWebView.html(for:scale:) -> String`: a static builder that returns the HTML shell. It contains a `Content-Security-Policy` meta tag (`MarkdownWebView.contentSecurityPolicy`), `<article id="content">` and `<script type="application/json" id="payload">` with the keys `markdown`, `frontMatter`, `scale` and `metadataLabel` (the localized title of the front-matter box). `<html lang>` is the app's current localization (`Bundle.main.preferredLocalizations`). `[MarkdownWebView.swift:MarkdownWebView.html(for:scale:)]`
- `MarkdownWebView.Coordinator` (`WKScriptMessageHandler`, `WKNavigationDelegate`): `load(into:html:baseURL:)`, `onLink`, `loadedKey`, `scale`. `[MarkdownWebView.swift:Coordinator]`
- `MarkdownWebView.Coordinator.linkMessage = "link"`: the script message handler name. JavaScript calls it as `window.webkit.messageHandlers.link.postMessage(href)`. `[MarkdownWebView.swift:Coordinator.linkMessage]`
- JavaScript entry point called from Swift: `window.setScale(<fontScale>)`, which `render.js` defines. `[MarkdownWebView.swift:updateUIView]`
- `LocalFileSchemeHandler` (`WKURLSchemeHandler`): `init(rootURL:)`, `webView(_:start:)`, `webView(_:stop:)`. `[LocalFileSchemeHandler.swift:LocalFileSchemeHandler]`
- `LocalFileSchemeHandler.scheme = "mdfile"` and `LocalFileSchemeHandler.host = "root"`: URLs take the form `mdfile://root/<relative path>`. `DocumentView` also reads `scheme` to classify and strip link hrefs. `[LocalFileSchemeHandler.swift:scheme]` `[LocalFileSchemeHandler.swift:host]`
- Subdirectories: none.

## Invariants

- **File-access scoping:** the scheme handler serves only requests whose host equals `root`. It normalizes the URL path lexically with `FileItem.resolve(_:relativeTo: "")`, which drops `.` and empty segments and stops `..` at the root. It rejects an empty result. Any other request fails with `URLError(.fileDoesNotExist)`. This is path-string normalization only. It does not resolve symbolic links, and it applies only to `mdfile://` requests. `[LocalFileSchemeHandler.swift:fileURL(for:)]` `[LocalFileSchemeHandler.swift:webView(_:start:)]`
- **Stopped tasks receive no callbacks:** `activeTasks` tracks in-flight tasks by `ObjectIdentifier`. The completion on the main queue does nothing if `webView(_:stop:)` already removed the task, because WebKit raises an exception if a stopped task receives data. `[LocalFileSchemeHandler.swift:activeTasks]` `[LocalFileSchemeHandler.swift:webView(_:stop:)]`
- **MIME type:** the handler derives it from the file extension through `UTType(filenameExtension:)?.preferredMIMEType`. If none exists, it falls back to `application/octet-stream`. `[LocalFileSchemeHandler.swift:webView(_:start:)]`
- **Base URL:** the base URL is `mdfile://root/<parent folder of documentPath>/`, or `mdfile://root/` for documents at the root. Relative `src` attributes therefore resolve inside the root folder. `[MarkdownWebView.swift:baseURL]`
- **Root binding:** `makeUIView` binds the scheme handler, and with it `rootURL`, once. Later changes to `rootURL` do not reach an existing `WKWebView`. `[MarkdownWebView.swift:makeUIView(context:)]`
- **Script injection order:** `marked.umd.js` is injected at `.atDocumentStart` and `render.js` at `.atDocumentEnd`, both main-frame only. `[MarkdownWebView.swift:makeUIView(context:)]`
- **Reload key:** the view reloads HTML only when `documentPath`, `document.frontMatter` and `document.body`, joined with `\u{0}`, change. A change to `fontScale` alone calls `window.setScale(...)` without a reload. `[MarkdownWebView.swift:updateUIView(_:context:)]`
- **Payload escaping:** the payload is encoded with `JSONEncoder`, which escapes `/`, so it cannot close its `<script>` element. If encoding fails, the payload is `{}`. `[MarkdownWebView.swift:html(for:scale:)]`
- **Message handling:** the handler accepts only messages named `link` with a `String` body. It ignores all others. `[MarkdownWebView.swift:Coordinator.userContentController(_:didReceive:)]`
- **Content Security Policy:** the shell sets `script-src 'none'; object-src 'none'; frame-src 'none'; base-uri 'none'; form-action 'none'`. This blocks any script that comes from the document, including inline event handlers. It does not affect the injected `WKUserScript`s or `evaluateJavaScript`. It backs up the sanitizer in `render.js` ([`../Resources/README.md`](../Resources/README.md)). `[MarkdownWebView.swift:contentSecurityPolicy]`
- **Navigation policy:** navigations of type `.linkActivated` are cancelled and forwarded to `onLink`. `render.js` normally intercepts clicks first, so this is a fallback. Any other navigation is allowed only when its URL scheme is `mdfile`, which covers the document load itself. Everything else is cancelled, for example a `<meta http-equiv="refresh">` redirect to a remote page or an `about:srcdoc` subframe. `[MarkdownWebView.swift:Coordinator.webView(_:decidePolicyFor:decisionHandler:)]`
- **`onLink` input forms:** the `link` message passes the raw `href` attribute. The navigation fallback passes `url.absoluteString`, which may start with `mdfile://`. Callers must handle both forms. `[MarkdownWebView.swift:Coordinator]`
- **Link previews:** `allowsLinkPreview` is set to `false`. `[MarkdownWebView.swift:makeUIView(context:)]`

## Side Effects

- **Disk and iCloud reads:** the handler reads each requested file on `DispatchQueue.global(qos: .userInitiated)` through `FileSystem.readData(at:)`. That call starts an iCloud download if needed and reads through `NSFileCoordinator`. Results are delivered to WebKit on the main queue. `[LocalFileSchemeHandler.swift:webView(_:start:)]`
- **Bundle resources:** the private `WebResources` enum loads `marked.umd.js`, `render.js` and `style.css` from `Bundle.main`, or from its `Resources` subdirectory, once as static properties. If a resource is missing, it calls `assertionFailure` and substitutes `""`. `[MarkdownWebView.swift:WebResources.load(_:_:)]`
- **JavaScript evaluation:** `updateUIView` evaluates `window.setScale(...)` in the page when only the scale changes. `[MarkdownWebView.swift:updateUIView(_:context:)]`
- **Crash recovery:** if the web content process terminates, the coordinator reloads the last HTML and base URL. `[MarkdownWebView.swift:Coordinator.webViewWebContentProcessDidTerminate(_:)]`
- **Cleanup:** `dismantleUIView` removes the `link` script message handler. `[MarkdownWebView.swift:dismantleUIView(_:coordinator:)]`

## Verification

The project has no test target. Run the CI build check (from `.github/workflows/build.yml`) from the repository root:

```sh
./build.sh --sim
```
