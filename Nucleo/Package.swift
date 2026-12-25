// swift-tools-version: 6.0
import PackageDescription

// Núcleo de Parapeto: modelo de datos, carga del catálogo de contenido (JSON es/en) y motor
// de reglas (perfil, condiciones, plan). Solo Foundation: sin UIKit, sin SwiftUI y sin red.
let package = Package(
    name: "Nucleo",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Nucleo", targets: ["Nucleo"])
    ],
    targets: [
        .target(
            name: "Nucleo",
            resources: [.process("Recursos")],
            swiftSettings: [.enableExperimentalFeature("StrictConcurrency")]
        ),
        .testTarget(
            name: "NucleoTests",
            dependencies: ["Nucleo"],
            swiftSettings: [.enableExperimentalFeature("StrictConcurrency")]
        )
    ],
    swiftLanguageModes: [.v5]
)
