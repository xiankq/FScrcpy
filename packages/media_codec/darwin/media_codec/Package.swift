// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "media_codec",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "media-codec", type: .dynamic, targets: ["media_codec"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "media_codec",
            dependencies: [.product(name: "FlutterFramework", package: "FlutterFramework")],
            linkerSettings: [
                .linkedFramework("FlutterMacOS", .when(platforms: [.macOS])),
                .linkedFramework("Flutter", .when(platforms: [.iOS])),
                .linkedFramework("Foundation"),
                .linkedLibrary("media_codec_native"),
                .linkedLibrary("c++"), .linkedLibrary("z"), .linkedLibrary("bz2"), .linkedLibrary("iconv"),
                .linkedFramework("VideoToolbox"), .linkedFramework("CoreMedia"),
                .linkedFramework("CoreVideo"), .linkedFramework("CoreImage"),
                .linkedFramework("Metal"), .linkedFramework("CoreGraphics"),
                .linkedFramework("AudioToolbox"), .linkedFramework("AVFoundation"),
                .linkedFramework("CoreFoundation"), .linkedFramework("Security")
            ]
        )
    ],
    cxxLanguageStandard: .cxx17
)
