# tools

## Overview

Developer scripts that are not part of the app build. The only script so far,
`make_icon.py`, draws the Sola Reader app icon: a slim white line drawing on
the brand color. It shows an open book whose spine grows on below it as a fern
stem and curls into a fern spiral (fiddlehead), the shared mark of the Sola
apps. The lines on the right page are indented like a folder tree. The welcome
screen draws the same motif (`SolaReader/Views/LineArt.swift`,
`BookIllustration`); change both together.

## Interface

- `python3 tools/make_icon.py`: renders the icon for every path in `OUTS`.
  With two arguments, `<png> <px>`, it also writes a copy of that size, for
  example `python3 tools/make_icon.py ../fiddlehead.eu/assets/icons/sola-reader.png 256`
  for the website [make_icon.py:`__main__`].
- `render(motif, background, out, size=1024)`: draws the polylines from a `Pen`
  and saves a PNG [make_icon.py:render].
- `motif(p)`: the icon drawing, in 1024 × 1024 coordinates [make_icon.py:motif].
- `Pen`: collects polylines. Its methods `move`, `line`, `curve` (cubic Bézier),
  `quad` (quadratic Bézier), `close` and `spiral` (fern spiral) return `self`, so
  calls chain [make_icon.py:Pen].
- `heading(dx, dy)`: a helper that returns a direction in degrees. Nothing in the
  file calls it [make_icon.py:heading].
- Constants:
  - `BRAND = '#4A7A12'`: background (moss green).
  - `INK = '#FFFFFF'`: line color.
  - `SW = 30`: stroke width on the 1024 canvas.
  - `SS = 4`: supersampling factor.
  - `ROOT`: the repository root.
  - `OUTS`: the output paths.

  [make_icon.py:constants]
- Dependency: Pillow (`PIL.Image`, `PIL.ImageDraw`).

## Invariants

- The output is a 1024 × 1024 RGB image with no alpha channel ("kein Alpha
  erlaubt"). iOS rounds the corners itself
  [make_icon.py:render `Image.new('RGB', ...)`].
- `AppIcon.appiconset/Contents.json` expects exactly one universal 1024 × 1024
  image named `icon-1024.png`. `OUTS` and the default `size` must keep matching
  it [../SolaReader/Assets.xcassets/AppIcon.appiconset/Contents.json].
- The drawing is made at `size * SS` and scaled down with LANCZOS. Each segment
  is drawn on its own, with round joints, because Pillow's `joint='curve'` frays
  on thick lines [make_icon.py:render].

## Side Effects

- Overwrites `SolaReader/Assets.xcassets/AppIcon.appiconset/icon-1024.png`
  (and the optional copy) without asking or making a backup [make_icon.py:OUTS, render].
- Prints `Icon geschrieben nach <path>` to stdout for each icon it writes
  [make_icon.py:render].
- Does not change `Contents.json`.

## Verification

- Run: `python3 tools/make_icon.py`, then check that `git diff --stat` shows a
  change only to `icon-1024.png`.
