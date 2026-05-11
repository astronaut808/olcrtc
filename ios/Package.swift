// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "OlcRTC",
    platforms: [
        .iOS(.v14)
    ],
    products: [
        .library(
            name: "OlcRTCApp",
            targets: ["OlcRTCApp"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "OlcRTCApp",
            dependencies: [],
            path: "Sources/OlcRTCApp"
        ),
        .target(
            name: "Services",
            dependencies: [],
            path: "Sources/Services"
        ),
        .target(
            name: "Models",
            dependencies: [],
            path: "Sources/Models"
        ),
        .target(
            name: "Views",
            dependencies: ["OlcRTCApp", "Services", "Models"],
            path: "Sources/Views"
        )
    ]
)
