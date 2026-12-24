// swift-tools-version: 5.9
import PackageDescription

var products: [Product] = []
var targets: [Target] = [
    .target(name: "BlobhausCore"),
    .target(name: "BlobhausMemory"),
    .target(name: "BlobhausConnections", dependencies: ["BlobhausCore", "BlobhausMemory"]),
    .target(name: "BlobhausTasks", dependencies: ["BlobhausCore", "BlobhausConnections", "BlobhausMemory"]),
    .target(name: "BlobhausChat", dependencies: ["BlobhausCore", "BlobhausConnections", "BlobhausMemory", "BlobhausTasks"]),
    .executableTarget(name: "blobhaus-memory", dependencies: ["BlobhausConnections"]),
    .executableTarget(name: "blobhaus-frames", dependencies: ["BlobhausCore", "BlobhausConnections"]),
    .executableTarget(name: "BlobhausWeb", dependencies: ["BlobhausCore"]),
    .testTarget(name: "BlobhausCoreTests", dependencies: ["BlobhausCore"]),
    .testTarget(name: "BlobhausMemoryTests", dependencies: ["BlobhausMemory"]),
    .testTarget(name: "BlobhausConnectionsTests", dependencies: ["BlobhausConnections"]),
    .testTarget(name: "BlobhausTasksTests", dependencies: ["BlobhausTasks"]),
    .testTarget(name: "BlobhausChatTests", dependencies: ["BlobhausChat"]),
]

#if os(macOS)
products.append(.executable(name: "Blobhaus", targets: ["Blobhaus"]))
targets.append(.executableTarget(name: "Blobhaus", dependencies: ["BlobhausCore", "BlobhausConnections", "BlobhausMemory", "BlobhausTasks", "BlobhausChat"]))
#else
// macOS comes with SQLite and fast matrix math. Linux, where only the tests run, needs libsqlite3-dev and libopenblas-dev.
targets.append(.systemLibrary(name: "CSQLite", providers: [.apt(["libsqlite3-dev"])]))
targets.append(.systemLibrary(name: "CBLAS", providers: [.apt(["libopenblas-dev"])]))
targets.first { $0.name == "BlobhausMemory" }?.dependencies += ["CSQLite", "CBLAS"]
#endif

let package = Package(
    name: "Blobhaus",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
