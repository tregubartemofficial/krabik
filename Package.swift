// swift-tools-version: 5.9
// Only for `swift test`. The app itself is built by build.sh.
import PackageDescription

let package = Package(
  name: "ClaudePet",
  platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "ClaudePet", path: "Sources"),
    .testTarget(name: "ClaudePetTests", dependencies: ["ClaudePet"], path: "Tests"),
  ]
)
