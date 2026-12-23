// swift-tools-version: 5.9
import PackageDescription

var products: [Product] = []
var targets: [Target] = [
    .target(name: "BlobhausCore"),
    .target(name: "BlobhausMemory"),
    .target(name: "BlobhausConnections", dependencies: ["BlobhausCore", "BlobhausMemory"]),
    .target(name: "BlobhausTasks", dependencies: ["BlobhausCore", "BlobhausConnections", "BlobhausMemory"]),
    .executableTarget(name: "blobhaus-memory", dependencies: ["BlobhausConnections"]),
    .executableTarget(name: "blobhaus-frames", dependencies: ["BlobhausCore", "BlobhausConnections"]),
    .testTarget(name: "BlobhausCoreTests", dependencies: ["BlobhausCore"]),
    .testTarget(name: "BlobhausMemoryTests", dependencies: ["BlobhausMemory"]),
    .testTarget(name: "BlobhausConnectionsTests", dependencies: ["BlobhausConnections"]),
    .testTarget(name: "BlobhausTasksTests", dependencies: ["BlobhausTasks"]),
]

#if os(macOS)
products.append(.executable(name: "Blobhaus", targets: ["Blobhaus"]))
targets.append(.executableTarget(name: "Blobhaus", dependencies: ["BlobhausCore", "BlobhausConnections", "BlobhausMemory", "BlobhausTasks"]))
#else
// macOS comes with SQLite. Linux, where only the tests run, needs the libsqlite3-dev package.
targets.append(.systemLibrary(name: "CSQLite", providers: [.apt(["libsqlite3-dev"])]))
targets.first { $0.name == "BlobhausMemory" }?.dependencies.append("CSQLite")
#endif

let package = Package(
    name: "Blobhaus",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
