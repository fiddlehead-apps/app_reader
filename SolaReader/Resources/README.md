# Resources (Web Renderer Assets)

## Overview

This folder holds the in-page JavaScript and CSS that the `WKWebView` in
[`../Web/MarkdownWebView.swift`](../Web/MarkdownWebView.swift) injects to turn
a markdown document into HTML. It contains no Swift code. Swift reads each file
as a string from the app bundle (`WebResources.load`) and injects it into the
page. There is no direct `<script src>` reference.

| File | Origin | Role |
| --- | --- | --- |
| `render.js` | First-party (90 lines) | Reads the JSON payload, calls marked, post-processes the DOM, and routes link clicks back to Swift. |
| `marked.umd.js` | Vendored, marked v15.0.12, MIT ([license](../../THIRD_PARTY_LICENSE_marked.md)) | Markdown-to-HTML parser. Exposes the `marked` global. |
| `style.css` | First-party | Page stylesheet, inlined into `<style>` by Swift. Not scanned for this contract. |

Load order inside the page (from `MarkdownWebView.makeUIView` and
`MarkdownWebView.html(for:scale:)`):

1. `marked.umd.js` is injected as a `WKUserScript` at `.atDocumentStart`.
2. Swift loads the HTML shell. The shell contains `<article id="content">`, a
   `<script type="application/json" id="payload">` block, and `style.css`
   inlined in `<style>`.
3. `render.js` is injected as a `WKUserScript` at `.atDocumentEnd`. It runs
   once per page load.

## Interface

### Swift-to-JS boundary (inputs to `render.js`)

- **`#payload` JSON element**: `render.js` parses `document.getElementById("payload").textContent` and reads `payload.markdown`, `payload.frontMatter`, `payload.scale` and `payload.metadataLabel` `[render.js:payloadElement]`. Invalid JSON or a missing or non-string `markdown` is treated as empty markdown, so nothing throws. Swift produces this object from `MarkdownWebView.Payload { markdown: String, frontMatter: String?, scale: Double, metadataLabel: String }` `[MarkdownWebView.swift:Payload]`, `[MarkdownWebView.swift:html(for:scale:)]`.
- **`#content` element**: the render target. Its children are replaced with the sanitized fragment (`content.replaceChildren`) `[render.js:content]`.
- **`window.setScale(scale)`**: a global function. It sets the CSS custom property `--scale` on `document.documentElement` `[render.js:window.setScale]`. Swift calls it via `evaluateJavaScript("window.setScale(...)")` when only the font scale changes `[MarkdownWebView.swift:updateUIView]`. `style.css` consumes it as `var(--scale)`.

### JS-to-Swift boundary (outputs of `render.js`)

- **`window.webkit.messageHandlers.link.postMessage(href)`**: sends the raw `href` attribute string of a clicked non-fragment link `[render.js:click listener]`. This is the only sender: document content cannot run script (see **Untrusted document HTML** under Invariants), so a message always means a user tap. Swift registers the handler under `Coordinator.linkMessage = "link"`. `Coordinator.userContentController(_:didReceive:)` forwards it to `onLink` `[MarkdownWebView.swift:Coordinator.linkMessage]`.

### Vendored marked API used

- **Global `marked`**: the UMD wrapper assigns `g["marked"] = f()` when neither CommonJS `module`/`exports` nor AMD `define` is present, with `g = globalThis` (or `self`/`this`) `[marked.umd.js:UMD wrapper, line 11]`. The value is the module's exports object, which includes `parse`, `marked`, `use`, `setOptions`, `Marked`, `Lexer`, `Parser`, `Renderer`, and related names `[marked.umd.js:marked_exports]`.
- **`marked.parse(src, { gfm: true, breaks: false })`**: the only marked call in this folder `[render.js:marked.parse]`. In this build, `parse` is the `marked(src, opt)` function `[marked.umd.js:parse]`. Both options passed equal the library defaults `[marked.umd.js:_getDefaults]`.

### Internal helpers in `render.js` (not exported)

- `escapeHTML(text)`: escapes `&`, `<`, `>`, and `"` `[render.js:escapeHTML]`.
- `slug(text)`: builds a GitHub-style anchor. It trims and lowercases the text, removes everything except Unicode letters and digits, whitespace, `_`, and `-`, then joins whitespace runs with `-` `[render.js:slug]`.
- `frontMatterHTML(frontMatter, label)`: renders front matter inside `<details class="front-matter"><summary>label</summary>…</details>`. The label is `payload.metadataLabel` ("Metadata"/"Metadaten", localized by Swift), escaped, with "Metadata" as the fallback. If every non-empty line matches `key: value` (key chars `[\w .-]`), it uses a two-column `<table>`. Otherwise it uses an escaped `<pre>` `[render.js:frontMatterHTML]`.

### Subdirectories

- None.

## Invariants

- **Script order**: `render.js` calls the global `marked`, so `marked.umd.js` must be injected first. Swift guarantees this with `.atDocumentStart` versus `.atDocumentEnd` `[MarkdownWebView.swift:makeUIView]`, `[render.js:header comment]`.
- **Required DOM IDs**: if `#payload` or `#content` is missing, `render.js` returns silently and renders nothing `[render.js:payloadElement guard]`. The IDs must stay in sync with `MarkdownWebView.html(for:scale:)`.
- **Cross-boundary names must match on both sides**:
  - the message handler `link` `[render.js:click listener]` / `[MarkdownWebView.swift:Coordinator.linkMessage]`
  - the global `window.setScale` `[render.js:window.setScale]` / `[MarkdownWebView.swift:updateUIView]`
  - the payload keys `markdown`, `frontMatter`, `scale`, and `metadataLabel` `[MarkdownWebView.swift:Payload]`
- **Scale fallback**: a falsy `payload.scale` falls back to `1` `[render.js:window.setScale(payload.scale || 1)]`.
- **Parse failure fallback**: if `marked.parse` throws, the markdown is shown as escaped text in a `<pre>` `[render.js:try/catch around marked.parse]`.
- **Untrusted document HTML**: Markdown can contain raw HTML, and none of it may run script. `render.js` parses the HTML into an inert `<template>`, runs `sanitize()`, and only then moves it into `#content` `[render.js:sanitize]`. `sanitize()` removes `script`, `iframe`, `frame`, `frameset`, `object`, `embed`, `applet`, `base`, `meta`, `link`, `form` and `portal` elements (`BLOCKED_ELEMENTS`). It also removes every `on*` and `srcdoc` attribute, and any attribute whose value, with whitespace and control characters stripped, starts with `javascript:`, `vbscript:` or `data:text/html` (`UNSAFE_URL`). Other HTML, including `style` attributes, is kept. Swift adds two backup layers: a CSP that blocks page script, and a navigation policy that only allows `mdfile://` loads. See [`../Web/README.md`](../Web/README.md). `escapeHTML` is still applied to front matter and to the parse-failure fallback.
- **Heading IDs**: every `h1`–`h6` in `#content` gets an id from `slug(textContent)`. An empty slug becomes `"section"`. If an id is already taken, `-1`, `-2`, and so on are appended until it is free, so ids are always unique. For example, `Intro`, `Intro`, `Intro 1` become `intro`, `intro-1`, `intro-1-1` `[render.js:used]`. In-page `#fragment` links depend on this.
- **Task lists**: each `li > input[type=checkbox]` is set to `disabled`, and its parent `li` gets the class `task` `[render.js:querySelectorAll("li > input[type=checkbox]")]`. The checkboxes are read-only.
- **Tables**: every `<table>` outside `.front-matter` is wrapped in `<div class="table-scroll">` `[render.js:querySelectorAll("table")]`. The class names `task`, `table-scroll`, and `front-matter` are styled by `style.css`.
- **Link handling**: every click on an `a[href]` calls `preventDefault()`. If the href starts with `#`, the page scrolls smoothly to `getElementById(decodeURIComponent(fragment))`, and does nothing if that element is not found. Every other href is posted to Swift unchanged and is not resolved in JS `[render.js:click listener]`. Swift's `decidePolicyFor` also cancels `.linkActivated` navigations as a backstop `[MarkdownWebView.swift:Coordinator.webView(_:decidePolicyFor:decisionHandler:)]`.
- **Vendored file is not edited in place**: `marked.umd.js` carries the generated-file header `DO NOT EDIT THIS FILE` `[marked.umd.js:header]`. Upgrade it by replacing the whole file and updating [`THIRD_PARTY_LICENSE_marked.md`](../../THIRD_PARTY_LICENSE_marked.md). Its trailing `//# sourceMappingURL=marked.umd.js.map` points to a map file that is not in this folder `[marked.umd.js:sourceMappingURL]`.
- **Bundle lookup**: Swift looks up `marked.umd.js`, `render.js`, and `style.css` by name in the bundle root, then in a `Resources` subdirectory. If a file is missing, `assertionFailure` fires and an empty string is used instead `[MarkdownWebView.swift:WebResources.load]`. Renaming any of these files means updating `WebResources`.
- **This README is not bundled**: the Xcode project uses a file-system-synchronized group. `Resources/README.md` is listed in `membershipExceptions`, so it is not copied into the app `[project.pbxproj:PBXFileSystemSynchronizedBuildFileExceptionSet]`. Any other new file in this folder becomes target content automatically.

## Side Effects

- **`marked.umd.js`**: defines the global `marked` on `globalThis` when loaded `[marked.umd.js:UMD wrapper]`.
- **`render.js`**, on load:
  - defines the global `window.setScale` `[render.js:window.setScale]`
  - sets the `--scale` CSS custom property on `<html>` `[render.js:window.setScale]`
  - replaces the children of `#content` with the sanitized fragment `[render.js:content.replaceChildren]`
  - mutates heading `id`s, checkbox `disabled` state, `li` classes, and table wrappers `[render.js:querySelectorAll blocks]`
- **`render.js` click listener**: registers one `click` listener on `document` `[render.js:document.addEventListener]`. That listener cancels default link navigation, may call `scrollIntoView`, and posts link hrefs to the native `link` message handler `[render.js:click listener]`.
- **No network, storage, or timers**: neither first-party file makes network requests, uses storage, or starts timers. Images and other relative URLs in the rendered HTML resolve against the `mdfile://` base URL. Swift's `LocalFileSchemeHandler` serves them, not this folder `[MarkdownWebView.swift:baseURL]`.

## Verification

There is no test target. This command is the CI build check from
`.github/workflows/build.yml`. Run it from the repository root. It confirms that
the app, including these bundled resources, compiles. It does not exercise the
JavaScript.

- Run: `./build.sh --sim`
