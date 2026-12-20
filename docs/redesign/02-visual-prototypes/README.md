# Steady 3 visual prototypes

Interactive HTML prototypes of the three concepts (A Organic pearl, B Orbit, C Editorial) in six light palettes.
Open `index.html` through a local server (`python3 -m http.server`) so `tokens.json` and `icons.json` load.

- `tokens.json` is the single source of design tokens (palettes, type scale, spacing, radii, motion). The SwiftUI
  token files will be generated from it, so the prototype and the app share the same values.
- `icons.json` holds Solar icon SVG bodies from `@iconify-json/solar` (Solar by 480 Design, CC BY 4.0).
- Fonts: Pally (Fontshare, ITF Free Font License) for display, Nunito (SIL OFL) for text. The font files are not
  committed: this repository is public and the FFL restricts redistributing the files. Download them from
  fontshare.com into `fonts/` as `Pally-400/500/700.woff2` and `Nunito-400/500/700.woff2`.
