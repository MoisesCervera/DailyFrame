# Contributing to Daily Frame

Thanks for your interest! Daily Frame is a small, deliberately minimal macOS menu
bar app, and contributions are welcome — bug fixes, source providers, and quality
improvements especially.

## Getting set up

You only need the Swift toolchain from Apple's Command Line Tools (full Xcode is
optional):

```bash
xcode-select --install     # if you don't already have it
git clone https://github.com/amalik99/DailyFrame.git
cd DailyFrame
./build.sh                 # compiles + packages DailyFrame.app
open ./DailyFrame.app
```

- `./release.sh` builds the app **and** the styled `dist/DailyFrame.dmg`.
- `./Tools/make-icon.sh` regenerates the app icon from `Tools/RenderIcon.swift`.

There is no `.xcodeproj` — the app builds with Swift Package Manager and is
bundled into a `.app` by `build.sh`. See the README's *Project layout* for where
things live.

## Guidelines

- **Keep it minimal.** The point of Daily Frame is to do one thing well. Prefer
  small, focused changes over new surface area. If a feature adds a setting, make
  sure it earns its place.
- **Match the style.** Swift API Design Guidelines, clear names, and comments that
  explain *why* (the existing files are a good reference). The project builds in
  Swift 5 language mode.
- **One change per PR**, with a short description of what and why. Screenshots are
  appreciated for any UI change.
- **Test on a real Mac.** Build the app, confirm the wallpaper actually changes,
  and check the menu/settings behave. Note your macOS version in the PR.
- **Be a good API citizen.** If you touch the image sources, don't increase how
  often the app hits Bing or the Bonjourr proxy without good reason. New providers
  that bring their own API key are very welcome.

## Adding a wallpaper source

Implement the `WallpaperSource` protocol (`Sources/DailyFrame/WallpaperSource.swift`),
add a case to `SourceKind`, and wire it up in `AppState.makeSource()`. Keep
attribution intact — every photo should credit its creator.

## Reporting bugs

Open an issue with your macOS version, which source you were using, and the steps
to reproduce. If the menu showed an error message, include it.

## License

By contributing, you agree that your contributions are licensed under the
project's [MIT License](LICENSE).
