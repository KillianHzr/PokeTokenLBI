// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tokedex",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Tokedex",
            path: "Sources/Tokedex",
            linkerSettings: [.linkedLibrary("sqlite3")]
        ),
        .testTarget(
            name: "TokedexTests",
            dependencies: ["Tokedex"],
            path: "Tests/TokedexTests",
            resources: [
                .copy("Fixtures/CodexFork"),
                .copy("Fixtures/CodexSubagent"),
            ]
        ),
    ]
)
