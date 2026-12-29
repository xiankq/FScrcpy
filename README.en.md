<p align="right"><a href="README.md">简体中文</a> · English</p>

# FScrcpy

See and control your Android phone from a computer, tablet or another phone. Once you authorize a USB or wireless debugging connection, you can open the phone's screen, browse its files and photos, and transfer files in both directions. The Android phone you control needs no extra app.

![Workbench and Pixel 8 Pro remote screen](docs/assets/readme/workbench-en.jpg)

*Left, a workbench screenshot with sample data. Right, an illustration of the phone screen.*

[Download FScrcpy](https://github.com/xiankq/FScrcpy/releases) · [Project website](https://xiankq.github.io/FScrcpy/?lang=en) · [Changelog](CHANGELOG.md)

## Download and update

| Host platform | GitHub Releases download |
| --- | --- |
| Windows | Choose the x64 or ARM64 `.exe` installer, or extract the entire portable `.zip` and run `FScrcpy.exe`. |
| macOS | Choose arm64 for Apple silicon or x64 for Intel. Open the DMG and drag FScrcpy into Applications. |
| Linux | Choose an AppImage, DEB, RPM or tar.gz for your distribution and architecture. |
| Android | Choose an APK for your architecture, or use the universal file ending in `-android-universal.apk`. |
| iOS / iPadOS | GitHub releases include a simulator build for Apple silicon Macs, an unsigned IPA and an unsigned device archive. Sign the device build before installing it on an iPhone or iPad. |

Desktop builds include ADB. The Windows installer is unsigned, and the macOS app is not notarized. Verify downloads against `SHA256SUMS` on the release page or run `gh attestation verify <file> --repo xiankq/FScrcpy` for builds with a GitHub provenance attestation. See the [package and installation guide](docs/releasing.md#怎么选下载包) for platform-specific instructions (in Chinese).

In stable builds and previews with an update source, go to **Settings › About and updates** to check for updates. Download and install the new build from its release page. For Preview 13 or earlier, check GitHub Releases directly.

## First connection

1. Connect both devices to the same Wi-Fi network. On the device running FScrcpy, choose **Add device** and leave the QR code on screen.
2. On the Android phone you want to control, open **Developer options › Wireless debugging**, tap **Pair device with QR code** and scan the code shown in FScrcpy.
3. Approve the request only if you recognize the device. Once the phone is connected, choose **Open screen**.

Use wireless pairing on an iPhone or iPad. See [platforms and capabilities](designs/prod/compatibility.md) for feature requirements and the [user guide](docs/interaction-flow-manual.md) for more workflows (in Chinese).

## Product preview

- Control the phone with your keyboard, mouse, trackpad or touch. Open individual Android apps in separate windows on supported devices.
- Launch an app from **Favorite apps**. To return to an open window, choose the row marked **Resume** under **Running**.
- Drag a file over the phone screen to see the destination before you drop it. Get files and photos from the phone in **Files** or **Gallery**. Open **Transfers** to check progress or handle files with the same name.
- The interface follows your system language by default. Change it under **Settings › Language**.

![Phone screen and a separate Android app window on the desktop](docs/assets/readme/screen-en.jpg)

<details>
<summary>See file transfers and device pairing</summary>

![Files, photos and transfer progress](docs/assets/readme/files-en.jpg)

![QR pairing and nearby phones, six-digit pairing, and the device list](docs/assets/readme/connect-en.jpg)

</details>

## Run from source

Install Flutter, Rust and the tools for your platform. The [contribution guide](CONTRIBUTING.md#准备开发环境) lists the requirements (in Chinese). From the repository root, run:

```sh
export PUB_HOSTED_URL=https://pub.flutter-io.cn
flutter pub get --enforce-lockfile
cd app
flutter run
```

See the [app development guide](app/README.md) for the code layout, window hosts and localization. The [product specs](designs/prod/README.md), [design guidelines](designs/design.md), [build scripts](scripts/README.md) and [release guide](docs/releasing.md) cover their respective areas. These guides are in Chinese.

## Feedback and contributions

[Report a bug or suggest an improvement](https://github.com/xiankq/FScrcpy/issues/new/choose) in English or Chinese. For security issues involving device authorization or private data, follow the [security policy](SECURITY.md). See the [contribution guide](CONTRIBUTING.md) and [code of conduct](CODE_OF_CONDUCT.md) before contributing.

The code is licensed under the [MIT License](LICENSE). Bundled components and assets retain their own licenses, listed in the [third-party notices](THIRD_PARTY_NOTICES.md).
