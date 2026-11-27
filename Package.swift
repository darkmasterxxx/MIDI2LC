// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "MIDI2LC",
    platforms: [.macOS(.v13)],
    targets: [.executableTarget(name: "MIDI2LC", path: "Sources/MIDI2LC")]
)
