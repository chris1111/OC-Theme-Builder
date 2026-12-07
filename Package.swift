// swift-tools-version:5.5
// Used to open and edit the sources in Xcode (File > Open > Package.swift).
// To build the localized .app, use ./Build.tool.
import PackageDescription

let package = Package(
    name: "OC-Theme-Builder",
    platforms: [.macOS(.v11)],
    targets: [
        .executableTarget(name: "OCThemeBuilder", path: "Sources/OCThemeBuilder")
    ]
)
