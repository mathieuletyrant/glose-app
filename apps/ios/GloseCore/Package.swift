// swift-tools-version: 6.2
import PackageDescription

// Everything Glose does with a passage, shared by the app and its extensions. The parts that need no Apple framework
// build and test on Linux (`swift test`); the Apple translator and the iPhone's own model compile on Apple's SDKs only.
let package = Package(
    name: "GloseCore",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "GloseCore", targets: ["GloseCore"])],
    targets: [
        .target(name: "GloseCore"),
        .testTarget(name: "GloseCoreTests", dependencies: ["GloseCore"], resources: [.copy("Fixtures")]),
    ]
)
