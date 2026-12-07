# OC-Theme-Builder

Native macOS app (SwiftUI, macOS 11 or later) that creates complete OpenCanopy themes for OpenCore, with content flavour icons.

Project page: ➤ [OC-Theme-Builder](https://chris1111.github.io/OC-Theme-Builder/) with full explanations in pictures.

Everything is drawn by the app itself (Core Graphics): no SVG, no external tools.

## Features

- Live preview of the OpenCanopy picker and of every icon.
- Style: corner radius (square to circle), gloss, shadow, border.
- Colours: one gradient for every icon, or a custom gradient per family (macOS, Windows, Linux, tools), or the default colours of each icon.
- Text: any installed font, small captions and names on or off, text colour.
- Picker kit: accent colour, buttons colour, selection highlight.
- Flavours: choose the groups to export (macOS 10.x, macOS 11+, Windows, Linux distributions, other OS, tools, external variants).
- Custom icons: drop a PNG on any icon of the preview to replace it; right-click to reset.
- Background: aurora colours and intensity, or your own image; size from 25 presets (1280x800 to 8K), the current screen, or a custom size.
- Build: asks where to save the theme and writes it to `<Pack>/<Name>/` in that folder, with the config.plist settings to copy.
- 27 interface languages, including Arabic and Hebrew (right-to-left). The app follows the macOS language (a different language per app can be set in System Settings > General > Language & Region).

## Build

# universal app (arm64 + x86_64), macOS 11 or later
```
git clone https://github.com/chris1111/OC-Theme-Builder.git && cd $HOME/OC-Theme-Builder && ./Build.tool
```
# → build/OC-Theme-Builder.app

Anytime you can Double-click `Build.tool` in the Finder (it opens in Terminal), or run it from Terminal. The app is created in `build/OC-Theme-Builder.app` (universal arm64 + x86_64, ad hoc signed).

## Generated files

- Every `.icns` holds `ic07` (1x) and `ic13` (2x) PNG records, the two records OpenCanopy reads.
- Sizes follow OpenCanopy (`GuiApp.h`): boot entry icons 128x128, `Selected` 144x144, `Left`/`Right` 40x40, `Selector`/`SetDefault` same width, etc. The export checks them before writing.
- `Background` uses the same image for 1x and 2x: OpenCanopy centres it and does not scale it.

## config.plist

| Key | Value |
|---|---|
| `PickerMode` | `External` |
| `PickerVariant` | `<Pack>\<Name>` |
| `PickerAttributes` | must include `0x0080` (`OC_ATTR_USE_FLAVOUR_ICON`), for example `145` |

Windows versions and Linux distributions need a `.contentFlavour` file on the volume, for example `Windows11:Windows` or `Ubuntu:Linux`.
