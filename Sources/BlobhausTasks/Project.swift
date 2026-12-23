import Foundation

/// The folder a task is about, as it was when the task began.
struct Project: Codable, Equatable, Sendable {
    /// The top of the repository, or the chosen folder itself when it isn't in one.
    let root: URL
    /// From the root to the folder the person chose. Usually empty.
    let subfolder: String
    /// Where git keeps this project's files. Nil without a repository.
    let repository: Repository?

    struct Repository: Codable, Equatable, Sendable {
        let objects: URL
        let index: URL
        let exclusions: URL
    }

    private static let mostFilesWithoutRepository = 20_000

    /// Refuses folders that would take forever to copy, such as the home folder.
    init(folder: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) throws {
        guard FileManager.default.fileExists(atPath: folder.path) else {
            throw GitError(message: "\(folder.path) isn't there anymore.")
        }
        func holdsHome(_ place: URL) -> Bool {
            let path = place.resolvingSymlinksInPath().path
            return (home.resolvingSymlinksInPath().path + "/").hasPrefix(path == "/" ? "/" : path + "/")
        }
        guard !holdsHome(folder) else { throw GitError(message: "Choose a project folder, not your whole home folder.") }

        // Some people keep their home folder in git. A folder in there is still a project of its own.
        if let top = try? Git.run(in: folder, "rev-parse", "--show-toplevel").text, !top.isEmpty,
           !holdsHome(URL(fileURLWithPath: top)) {
            root = URL(fileURLWithPath: top)
            subfolder = try Git.run(in: folder, "rev-parse", "--show-prefix").text
            func path(_ name: String) throws -> URL {
                URL(fileURLWithPath: try Git.run(in: folder, "rev-parse", "--git-path", name).text, relativeTo: folder).absoluteURL
            }
            repository = Repository(objects: try path("objects"), index: try path("index"), exclusions: try path("info/exclude"))
        } else {
            root = folder
            subfolder = ""
            repository = nil
            guard Self.isSmall(folder) else {
                throw GitError(message: "This folder has more than \(Self.mostFilesWithoutRepository) files and isn't a git repository. Choose a smaller folder, or run git init in it.")
            }
        }
    }

    private static func isSmall(_ folder: URL) -> Bool {
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
        var count = 0
        while files?.nextObject() != nil {
            count += 1
            if count > mostFilesWithoutRepository { return false }
        }
        return true
    }
}
