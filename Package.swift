// swift-tools-version: 5.9
import PackageDescription

var products: [Product] = []
var targets: [Target] = [
    .target(name: "BlobhausCore"),
    .target(name: "BlobhausConnections", dependencies: ["BlobhausCore"]),
    .executableTarget(name: "blobhaus-frames", dependencies: ["BlobhausCore", "BlobhausConnections"]),
    .testTarget(name: "BlobhausCoreTests", dependencies: ["BlobhausCore"]),
    .testTarget(name: "BlobhausConnectionsTests", dependencies: ["BlobhausConnections"]),
]

#if os(macOS)
products.append(.executable(name: "Blobhaus", targets: ["Blobhaus"]))
targets.append(.executableTarget(name: "Blobhaus", dependencies: ["BlobhausCore", "BlobhausConnections"]))
#endif

let package = Package(
    name: "Blobhaus",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
