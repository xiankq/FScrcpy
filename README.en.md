<p align="right"><a href="README.md">简体中文</a> · English</p>

# Fscrcpy · 安卓互联

![Fscrcpy: see and control the Android phone next to you, right from your computer or tablet](docs/assets/readme/hero-en.jpg)

Fscrcpy lets you see and control the Android phone next to you from a computer, a tablet or another phone. Connect over USB or wireless debugging, then open the phone's screen, browse its files and photos, and move files in both directions. Nothing needs to be installed on the phone: Fscrcpy uses Android's built-in debugging authorization.

> The app is available in English and Simplified Chinese and follows your system language by default; change it under Settings › Language.

![Your phone screen, on your computer](docs/assets/readme/screen-en.jpg)

![Files, photos and transfers](docs/assets/readme/files-en.jpg)

![Connected in a few steps](docs/assets/readme/connect-en.jpg)

## What it does

- **Phone screen**: open the whole screen in a window and use keyboard, mouse or touch. You can also give a single app its own window.
- **Files and photos**: browse files and photos on the phone, send and fetch them, and see the progress and result of every transfer.
- **Connecting**: phones on the same network show up on their own. Pair wirelessly with a QR code or pairing code, or just plug in USB.
- **Many hosts**: Windows, macOS, Linux, Android, iOS and iPadOS can all control a phone. What each platform supports is listed in [Platforms and capabilities](designs/prod/compatibility.md) (Chinese).

## Download

Get it from [GitHub Releases](https://github.com/xiankq/scrcpy-connect/releases). Current builds are previews.

| Platform | Which file |
| --- | --- |
| Windows | The x64 or ARM64 installer `.exe`. To skip installing, download the `.zip`, extract all of it and run `Fscrcpy.exe`. The installer is unsigned; if SmartScreen blocks it, click More info › Run anyway |
| macOS | The Apple silicon or Intel `.dmg`; drag Fscrcpy into Applications. The app is not notarized by Apple: before the first launch, run `xattr -dr com.apple.quarantine "/Applications/Fscrcpy.app"` in Terminal, or try to open it once and then click Open Anyway under System Settings › Privacy & Security |
| Linux | x64 or ARM64 AppImage, DEB, RPM or tar.gz |
| Android | The APK for your CPU; if unsure, `android-universal.apk` |
| iOS / iPadOS | Preview builds run in the simulator on an Apple silicon Mac. Installing on a device requires your own signing |

Desktop builds include ADB, so there is nothing else to install.

### Verification

Every release file has a GitHub build provenance attestation: `gh attestation verify <file> --repo xiankq/scrcpy-connect` confirms it was built by this repository's GitHub Actions. You can also check SHA-256 hashes against `SHA256SUMS` on the release page.

## First connection

1. On the Android phone, turn on Developer options.
2. Turn on USB debugging for a cable, or Wireless debugging for Wi-Fi.
3. In Fscrcpy, tap Add device and follow the prompts to plug in, scan the QR code or enter the pairing code.
4. When the phone asks for authorization, only allow computers you trust.

## Run from source

You need Flutter 3.50.1, the Rust toolchain pinned in `rust-toolchain.toml`, Node.js 22 and Python 3. Android builds also need JDK 21 and the Android SDK; desktop builds need the platform's native toolchain.

```sh
export PUB_HOSTED_URL=https://pub.flutter-io.cn   # the lock file pins this mirror
flutter pub get --enforce-lockfile
cd app
flutter run -d <device>
```

Build dependencies, checks and the contribution workflow are in [CONTRIBUTING.md](CONTRIBUTING.md) (Chinese).

## Layout

The Flutter app is in `app/`. Reusable Dart APIs are in `packages/`, backed by Rust in `rust/`. Components that run temporarily on the phone are in `servers/`.

## Feedback

Please [open an issue](https://github.com/xiankq/scrcpy-connect/issues) for bugs and ideas. Report security problems privately as described in [SECURITY.md](SECURITY.md).

## License

The code is under the [MIT License](LICENSE). Third-party components and design assets keep their own licenses; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
