// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FocusPetCore",
    platforms: [.macOS(.v13), .iOS("18.0")],
    products: [.library(name: "FocusPetCore", targets: ["FocusPetCore"])],
    targets: [
        .target(name: "FocusPetCore"),
        .testTarget(name: "FocusPetCoreTests", dependencies: ["FocusPetCore"])
    ]
)
