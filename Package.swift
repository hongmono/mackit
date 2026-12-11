// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MacKit",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MacKit", targets: ["MacKit"]),
        .executable(name: "mackit-selftest", targets: ["mackit-selftest"]),
    ],
    targets: [
        .target(name: "MacKitCore"),
        .executableTarget(
            name: "MacKit",
            dependencies: ["MacKitCore"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Carbon"),
                .linkedFramework("IOKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .executableTarget(name: "mackit-selftest", dependencies: ["MacKitCore"]),
    ],
    swiftLanguageModes: [.v5]
)
