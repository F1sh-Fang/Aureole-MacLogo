// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Aureole",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Aureole", targets: ["Aureole"]),
    ],
    targets: [
        // Hardware access and logo animation. Based on the MIT-licensed LogoLightCore.
        .target(
            name: "AureoleCore",
            linkerSettings: [.linkedFramework("IOKit")]
        ),
        .executableTarget(
            name: "Aureole",
            dependencies: ["AureoleCore"]
        ),
    ]
)
