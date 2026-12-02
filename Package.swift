// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PianoKeys",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "PianoKeys", targets: ["PianoKeys"])],
    targets: [.executableTarget(name: "PianoKeys")]
)
