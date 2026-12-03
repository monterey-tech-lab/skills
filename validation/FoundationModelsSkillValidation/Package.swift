// swift-tools-version: 6.2
// Compile-checks self-contained "Correct" examples from skills/foundation-models/rules.
// Requires macOS with Xcode 26+ and the FoundationModels framework.
// Run:  cd validation/FoundationModelsSkillValidation && swift build && swift test
import PackageDescription

let approachableConcurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "FoundationModelsSkillValidation",
    platforms: [
        .macOS(.v26),
        .iOS(.v26),
    ],
    products: [
        .library(name: "FMValidationCore", targets: ["FMValidationCore"]),
        .library(name: "FMValidationUI", targets: ["FMValidationUI"]),
    ],
    targets: [
        .target(
            name: "FMValidationCore",
            swiftSettings: approachableConcurrency
        ),
        .target(
            name: "FMValidationUI",
            dependencies: ["FMValidationCore"],
            swiftSettings: approachableConcurrency + [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "FMValidationCoreTests",
            dependencies: ["FMValidationCore"],
            swiftSettings: approachableConcurrency
        ),
        .testTarget(
            name: "FMValidationUITests",
            dependencies: ["FMValidationUI", "FMValidationCore"],
            swiftSettings: approachableConcurrency
        ),
    ],
    swiftLanguageModes: [.v6]
)
