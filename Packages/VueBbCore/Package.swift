// swift-tools-version:5.7
import PackageDescription

// Cœur « métier » de VueBb : le modèle de vision du nourrisson.
// Swift pur (Foundation uniquement) : testable avec `swift test`, sans simulateur.
let package = Package(
    name: "VueBbCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "VueBbCore", targets: ["VueBbCore"])
    ],
    targets: [
        .target(name: "VueBbCore"),
        .testTarget(name: "VueBbCoreTests", dependencies: ["VueBbCore"])
    ]
)
