// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "MOVA",
    platforms: [.iOS("17.0")],
    products: [.iOSApplication(
        name: "MOVA", targets: ["AppModule"],
        bundleIdentifier: "design.xihe.mova",
        displayVersion: "0.1.0", bundleVersion: "1",
        appIcon: .asset("AppIcon"), accentColor: .presetColor(.orange),
        supportedDeviceFamilies: [.pad, .phone],
        supportedInterfaceOrientations: [.portrait, .landscapeLeft, .landscapeRight,
            .portraitUpsideDown(.when(deviceFamilies: [.pad]))]
    )],
    targets: [.executableTarget(name: "AppModule", resources: [.process("Resources")])],
    swiftLanguageVersions: [.v5]
)
