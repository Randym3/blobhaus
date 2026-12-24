import Foundation

/// Chats on disk. Each has a folder with its story in chat.json, next to what the lead reads and writes.
struct ChatShelf: Sendable {
    let folder: URL

    func place(of chat: Chat) -> URL { folder.appendingPathComponent(chat.id.uuidString) }

    func save(_ chat: Chat) throws {
        let ownerOnly: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        try FileManager.default.createDirectory(at: place(of: chat), withIntermediateDirectories: true, attributes: ownerOnly)
        try JSONEncoder().encode(chat).write(to: place(of: chat).appendingPathComponent("chat.json"), options: .atomic)
    }

    /// Work that was going on when the app closed is over.
    func load() -> [Chat] {
        let places = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return places.compactMap { place in
            guard let story = try? Data(contentsOf: place.appendingPathComponent("chat.json")),
                  var chat = try? JSONDecoder().decode(Chat.self, from: story)
            else { return nil }
            for message in chat.messages.indices {
                for piece in chat.messages[message].pieces.indices where !chat.messages[message].pieces[piece].isOver {
                    chat.messages[message].pieces[piece].state = .failed("Blobhaus was closed.")
                }
            }
            return chat
        }
    }
}
