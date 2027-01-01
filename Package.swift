// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "LucidShot",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "LucidShotCore", targets: ["LucidShotCore"]),
        .executable(name: "LucidShot", targets: ["LucidShot"])
    ],
    targets: [
        .target(
            name: "LucidShotCore",
            path: "Sources/LucidShotCore",
            resources: [
                .copy("Resources/Locales")
            ],
            linkerSettings: [
                .linkedFramework("Foundation"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreImage"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("ImageIO"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("IOKit"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        ),
        .executableTarget(
            name: "LucidShot",
            dependencies: ["LucidShotCore"],
            path: "Sources/LucidShot",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("Carbon"),
                .linkedFramework("CoreImage"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("ImageIO"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AVKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        ),
        .testTarget(
            name: "LucidShotTests",
            dependencies: ["LucidShotCore"],
            path: "Tests/LucidShotTests"
        )
    ]
)
