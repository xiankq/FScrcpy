<p align="right"><a href="README.md">简体中文</a> · English</p>

# FScrcpy

Control an authorized Android phone from a computer, tablet or phone. Browse photos, transfer files both ways and open individual apps in separate windows on supported devices. The Android phone needs no extra app.

![Workbench and Pixel 8 Pro remote screen](docs/assets/readme/workbench-en.jpg)

*Left, a workbench screenshot with sample data. Right, an illustration of the phone screen.*

[Download FScrcpy](https://github.com/xiankq/FScrcpy/releases) · [Project website](https://xiankq.github.io/FScrcpy/?lang=en) · [Changelog](CHANGELOG.md)

## Get started

[Choose a build](docs/releasing.md#怎么选下载包) for your platform and check it against `SHA256SUMS`. The Windows installer is unsigned and the macOS app is unnotarized. Sign the IPA yourself for iPhone or iPad.

1. Join the same Wi-Fi network on both devices. Choose **Add device** in FScrcpy.
2. On the Android phone, open **Developer options › Wireless debugging › Pair device with QR code** and scan the code.
3. Approve only a device you trust, then choose **Open screen** in FScrcpy.

[User guide](docs/interaction-flow-manual.md) · [Platform support](designs/prod/compatibility.md) · [Build from source](CONTRIBUTING.md#准备开发环境) (in Chinese)

![Phone screen and a separate Android app window on the desktop](docs/assets/readme/screen-en.jpg)

<details>
<summary>See file transfers and device pairing</summary>

![Files, photos and transfer progress](docs/assets/readme/files-en.jpg)

![QR pairing and nearby phones, six-digit pairing, and the device list](docs/assets/readme/connect-en.jpg)

</details>

[Issues](https://github.com/xiankq/FScrcpy/issues/new/choose) · [Security](SECURITY.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [MIT License](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
