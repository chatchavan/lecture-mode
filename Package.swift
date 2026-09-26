// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LectureMode",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure logic, no AppKit: unit-testable on any Mac.
        .target(name: "LectureModeCore"),
        // The menu bar app itself (AppKit).
        .executableTarget(name: "LectureMode", dependencies: ["LectureModeCore"]),
        .testTarget(name: "LectureModeCoreTests", dependencies: ["LectureModeCore"]),
    ]
)
