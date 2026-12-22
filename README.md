# NotchFox

NotchFox turns the MacBook notch into a dashboard with a file shelf and a converter. Drag files onto the notch to
park them, or drop them on a format tile to convert them on the spot: images (HEIC, JPG, PNG, TIFF, GIF, BMP, SVG),
video, audio and PDF. Results land right next to the originals.

It also keeps everything you know from Boring Notch: music controls with a visualizer, calendar and reminders,
a camera mirror, battery and HUD replacements.

## Install

1. Download the latest `NotchFox.dmg` from [Releases](https://github.com/Pilzkoma/NotchFox/releases).
2. Drag NotchFox into Applications and open it. The app is signed and notarized by Apple.

Requires macOS 15.6 or later.

## Privacy

NotchFox converts files locally and uploads nothing. See the
[privacy policy](https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/privacy-policy-en.md)
([Deutsch](https://github.com/Pilzkoma/App-Legals/blob/main/NotchFox/privacy-policy.md)).

## Credits and license

NotchFox is a fork of [Boring Notch](https://github.com/TheBoredTeam/boring.notch) by TheBoredTeam and its
contributors, modified since October 2026 (see the commit history for dates and changes), and like the original it is licensed under the **GPL-3.0** (see [LICENSE](LICENSE)). The shelf
converter and the NotchFox additions live in `DraglyKit/`. If you like the notch features, please consider
[supporting Boring Notch](https://buymeacoffee.com/jfxh67wvfxq).

Media control uses [MediaRemoteAdapter](https://github.com/ungive/mediaremote-adapter) (BSD 3-Clause, see
[THIRD_PARTY_LICENSES](THIRD_PARTY_LICENSES)).

## Building

Open `boringNotch.xcodeproj`, select the `NotchFox` scheme and run. The converter package has its own tests:
`cd DraglyKit && swift test`. Releases: see [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).
