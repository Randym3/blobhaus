import BlobhausConnections
import BlobhausCore
import BlobhausMemory
import Foundation

// The program that agents run. It lives in ~/.blobhaus and works while the app is closed.
//
//   blobhaus-memory hook claude       answers a hook, with its payload on standard input
//   blobhaus-memory search "words"    finds notes about the project in the current folder
//   blobhaus-memory show E40          prints all of one note

// The house this copy lives in, so a copy in a test folder never touches the person's own memory.
let program = Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
let house = House(home: program.deletingLastPathComponent().deletingLastPathComponent())
let arguments = CommandLine.arguments.dropFirst()
let words = arguments.dropFirst().joined(separator: " ")

func answerHook() throws {
    guard let provider = Provider(rawValue: words) else { return print("{}") }
    let store = try MemoryStore(file: house.memory, model: house.memoryModel)
    print(try MemoryKeeper(store: store).answer(FileHandle.standardInput.readDataToEndOfFile(), from: provider))
    // The agent waits for this program, so the rest is left for next time, or for the app.
    try store.learnMeanings(most: 3)
}

/// Agents may run these in a sandbox that forbids writing, so the file is opened for reading only.
func openForReading() throws -> MemoryStore { try MemoryStore(file: house.memory, model: house.memoryModel, isReadOnly: true) }

func search() throws {
    let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let found = try openForReading().recall(words, project: ProjectFolder.root(of: folder), scope: .lookup)
    print(found.isEmpty ? "Nothing found." : MemoryStore.list(found))
}

func show() throws {
    print(try openForReading().fullText(of: words) ?? "There is no note called \(words).")
}

do {
    switch arguments.first {
    case "hook": try answerHook()
    case "search": try search()
    case "show": try show()
    default: print("Usage: blobhaus-memory search \"words\", or blobhaus-memory show E40")
    }
} catch {
    FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
    exit(1)
}
