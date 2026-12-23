# Photo_sort

**English** · [Deutsch](README.de.md)

A fast, native macOS app for **importing, culling, rating and organizing large photo archives**, and for picking the best photos for a **photo book or yearly calendar**. It works directly with your folders: no catalog to import into, no cloud, no account.

![Photo_sort in the Cull workspace](docs/bilder-en/hauptfenster.png)

## Highlights

- **Import** from memory cards or folders into dated sessions, with renaming, metadata presets, an optional second copy, and detection of photos you have already imported.
- **Cull** with the keyboard: Grid, Loupe, side-by-side Compare and Survey. Stars and color labels are saved as XMP files next to the photos, readable by Lightroom, Bridge and Capture One.
- **Guided setup:** an assistant asks one question after the other; an expert mode shows all settings. Sliders set the share of people, landscape, birds and more.
- **Photo book preselection:** analyzes thousands of photos on your Mac and sorts them into four tiers (*Must Have, Nice, Additional, Rest*). It groups similar subjects, picks the best shot of each and covers all days of a trip.
- **Yearly calendar:** a cover plus 3 to 6 photos per month, chosen from your edited photos.
- **Timeline** to filter by day or month, and **offline previews** so that you can keep sorting a project while the external drive or NAS is disconnected.
- **Quick develop and export:** non-destructive adjustments, export recipes for TIFF, JPEG, HEIC and PNG.
- **Capture One sessions** are understood as they are; photos can be opened in DxO PhotoLab, Luminar Neo and Landscape Post. None of these apps is required.

**Your originals are safe.** RAW files are never changed, collections are only references, and deleting always means moving to a trash. Almost everything can be undone with `⌘Z`.

| Photo book workspace | Compare |
|---|---|
| ![Photo book workspace with tiers](docs/bilder-en/fotobuch.png) | ![Two photos side by side](docs/bilder-en/vergleich.png) |

## Requirements

- Mac with Apple silicon (M1 or later)
- macOS 26 or later
- Language: English or German. The app follows your Mac; you can change it in *Settings ▸ General*.

## Installation

1. Download `Photo_sort-<version>.zip` from the [latest release](../../releases/latest) and open it.
2. Drag `Photo_sort.app` to your *Applications* folder and open it.
3. macOS blocks the first launch because the app is not notarized by Apple. Click **Done**, then open *System Settings ▸ Privacy & Security*, scroll down and click **Open Anyway**. This is needed only once per version.

You can [verify the download](#security-and-privacy) or build the app yourself (see below).

## Documentation

- [User guide](docs/UserGuide.en.md), also available in the app under *Help*
- [Benutzerhandbuch (German)](docs/Benutzerhandbuch.md)
- The design documents in `docs/` and the comments in the code are in German.

## Keyboard basics

| Key | Function |
|---|---|
| `⌘1` / `⌘2` / `⌘3` | Import / Cull / Photo Book & Calendar |
| `G` / `E` / `C` / `N` | Grid / Loupe / Compare / Survey |
| `Space` | Open or close the Loupe |
| `Z` | 100% zoom in the Loupe |
| `1`–`5`, `0`, `X` | Stars / no stars / reject |
| `6`–`9`, `L` | Color labels |
| `⌥1`–`⌥4` | Move to a tier |
| `⌘Z` | Undo |

The keys for ratings and tiers can be changed in *Settings*, with presets for Lightroom/Bridge and Capture One. The user guide has the full list.

## Security and privacy

An app that moves and deletes photos has to be especially careful. This is what I pay attention to:

- **Everything stays on your Mac.** Photo analysis uses Apple's Vision framework on the Mac. The app uploads nothing, collects no data, has no account and never connects to the internet by itself.
- **Deleting means moving to a trash.** Photos and folders you delete go to the session trash or the macOS Trash, never straight to nowhere. RAW files are never changed.
- **Prepared for files from elsewhere.** Files and file names from other people's folders cannot start programs or inject commands. The source code is reviewed specifically for such gaps; findings are fixed and covered by tests.
- **Open and verifiable.** The complete source code is here. If you don't trust the finished app, you can build it yourself.

**Verify the download (optional):** this shows whether your ZIP is exactly the file from here and was not damaged or replaced on the way.

1. Enter in Terminal: `shasum -a 256 ~/Downloads/Photo_sort-<version>.zip`
2. Compare the long string with the one next to the file on the [Releases](https://github.com/nashxx300/Photo_sort/releases/latest) page (`sha256:…`). If both match, everything is fine. This does not protect against a hijacked GitHub account.

**Found a security issue?** Please don't report it publicly as an issue, but confidentially as described in [SECURITY.md](SECURITY.md).

## Building from source

Needs Xcode with the macOS 26 SDK or later; developed with Swift 6.4.

```bash
swift test                  # run the tests
./scripts/make-app.sh       # build build/Photo_sort.app
open build/Photo_sort.app
```

| Folder | Content |
|---|---|
| `Sources/PhotoSortCore` | Sessions, XMP, import, collections, photo selection |
| `Sources/PhotoSortUI` | SwiftUI interface |
| `Sources/PhotoExport`, `Sources/PhotoExportUI` | Export recipes and dialog |
| `Localization` | Interface texts; `scripts/check-l10n.sh` finds missing translations |

## Feedback

Bug reports and ideas are welcome as [issues](../../issues), in English or German. This is a hobby project, so replies may take a while.

## Support

Photo_sort is free and will stay free. If you would like to say thanks, you are welcome to
[buy me a coffee](https://ko-fi.com/nashxx300) ☕. Ideas and bug reports are just as welcome.

## License

MIT, see [LICENSE](LICENSE).
