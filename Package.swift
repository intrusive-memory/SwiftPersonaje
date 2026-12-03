// swift-tools-version: 6.2

import PackageDescription

// Three targets, one rule each (REQUIREMENTS §1):
//   * SwiftPersonaje   — the library the `personaje` CLI and the Personaje app
//                        both link. No ArgumentParser here.
//   * PersonajeCLICore — command logic, unit-testable in-process. Not a product.
//   * personaje        — the executable: a thin `@main` over PersonajeCLICore.
//
// SP-1: every CAST.md byte goes through SwiftReparto; screenplays are read
// through SwiftCompartido; PROJECT.md is read through SwiftProyecto (Q3: its
// library target links no LLM layer).
//
// SwiftReparto 0.2.0 carries `canonicalName`, which the discovery writer
// needs (RP-P9); 0.4.0 carries `CastMember.lineCount`, which `merging(_:)`
// replaces rather than gap-fills (RP-P10), and `CastDocument.castVersion`;
// 0.5.0 carries `CastRole.isPrincipal` (UD32), which the tier rule uses.

let package = Package(
  name: "SwiftPersonaje",
  platforms: [
    .macOS(.v26),
    .iOS(.v26),
  ],
  products: [
    .library(
      name: "SwiftPersonaje",
      targets: ["SwiftPersonaje"]
    ),
    .executable(
      name: "personaje",
      targets: ["personaje"]
    ),
  ],
  dependencies: [
    .package(
      url: "https://github.com/intrusive-memory/SwiftReparto.git", .upToNextMajor(from: "0.5.0")),
    .package(
      url: "https://github.com/intrusive-memory/SwiftCompartido.git", .upToNextMajor(from: "7.4.0")),
    .package(
      url: "https://github.com/intrusive-memory/SwiftProyecto.git", .upToNextMajor(from: "5.5.2")),
    .package(url: "https://github.com/apple/swift-argument-parser", .upToNextMajor(from: "1.8.2")),
  ],
  targets: [
    .target(
      name: "SwiftPersonaje",
      dependencies: [
        .product(name: "SwiftReparto", package: "SwiftReparto"),
        .product(name: "SwiftCompartido", package: "SwiftCompartido"),
        .product(name: "SwiftProyecto", package: "SwiftProyecto"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("StrictConcurrency")
      ]
    ),
    .target(
      name: "PersonajeCLICore",
      dependencies: [
        "SwiftPersonaje",
        .product(name: "SwiftReparto", package: "SwiftReparto"),
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("StrictConcurrency")
      ]
    ),
    .executableTarget(
      name: "personaje",
      dependencies: [
        "PersonajeCLICore",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("StrictConcurrency")
      ]
    ),
    .testTarget(
      name: "SwiftPersonajeTests",
      dependencies: [
        "SwiftPersonaje",
        "PersonajeCLICore",
        .product(name: "SwiftReparto", package: "SwiftReparto"),
        .product(name: "SwiftCompartido", package: "SwiftCompartido"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("StrictConcurrency")
      ]
    ),
  ],
  swiftLanguageModes: [.v6]
)
