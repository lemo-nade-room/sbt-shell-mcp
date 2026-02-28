// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "sbt-shell-mcp",
  platforms: [.macOS(.v13)],
  products: [
    .executable(name: "sbt-shell-mcp", targets: ["SbtShellMCP"])
  ],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.2.0"),
    .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "0.11.0"),
    .package(url: "https://github.com/swiftlang/swift-subprocess.git", from: "0.3.0"),
  ],
  targets: [
    .executableTarget(
      name: "SbtShellMCP",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "Subprocess", package: "swift-subprocess"),
        .product(name: "MCP", package: "swift-sdk"),
      ],
      swiftSettings: swiftSettings,
    ),
    .testTarget(
      name: "SbtShellMCPTests",
      dependencies: [.target(name: "SbtShellMCP")],
      swiftSettings: swiftSettings,
    ),
  ],
  swiftLanguageModes: [.v6],
)

var swiftSettings: [SwiftSetting] {
  [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("NonescapableTypes"),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
  ]
}
