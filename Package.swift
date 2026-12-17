// swift-tools-version: 5.9
// Only for `swift test`. The app itself is built by build.sh.
import PackageDescription

let package = Package(
  name: "Krabik",
  platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "Krabik", path: "Sources"),
    .testTarget(name: "KrabikTests", dependencies: ["Krabik"], path: "Tests"),
  ]
)
