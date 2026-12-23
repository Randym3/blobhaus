import Foundation

public enum ProjectFolder {
    /// The top folder of the repository that `folder` is in, so every subfolder and worktree shares one memory.
    /// A folder outside any repository is its own project.
    public static func root(of folder: URL) -> String {
        let start = folder.standardizedFileURL
        var place = start
        while place.path != "/" {
            let git = place.appendingPathComponent(".git")
            var isFolder: ObjCBool = false
            if FileManager.default.fileExists(atPath: git.path, isDirectory: &isFolder) {
                guard isFolder.boolValue else { return repository(ofWorktree: git) ?? place.path }
                return original(ofCopy: git) ?? place.path
            }
            place.deleteLastPathComponent()
        }
        return start.path
    }

    /// The name of a file inside .git. A task's private copy keeps the path of the real project there,
    /// so what an agent learns in the copy is remembered for the project.
    public static let originalMark = "blobhaus-original"

    private static func original(ofCopy git: URL) -> String? {
        try? String(contentsOf: git.appendingPathComponent(originalMark), encoding: .utf8)
    }

    /// In a worktree, .git is a file that says "gitdir: /path/to/repository/.git/worktrees/name".
    private static func repository(ofWorktree git: URL) -> String? {
        guard let pointer = try? String(contentsOf: git, encoding: .utf8),
              pointer.hasPrefix("gitdir: "),
              let end = pointer.range(of: "/.git/worktrees/")
        else { return nil }
        return String(pointer[..<end.lowerBound].dropFirst("gitdir: ".count))
    }
}
