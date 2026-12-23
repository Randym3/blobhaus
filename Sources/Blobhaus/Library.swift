import BlobhausConnections
import BlobhausMemory
import Combine
import Foundation

/// The app's side of the shared memory: what the person sees of it, and the changes they make.
@MainActor
final class Library: ObservableObject {
    @Published private(set) var memories: [Memory] = []
    @Published private(set) var isOn = false
    @Published var problem: String?

    private let house: House
    private var store: MemoryStore?

    init(house: House) {
        self.house = house
    }

    /// Call once the house is open. The memory stays off until the person turns it on, because it saves what they say.
    func open() {
        attempt {
            let opened = try MemoryStore.openRepairing(file: house.memory)
            store = opened.store
            if opened.wasRepaired {
                problem = "The memory file was damaged, so Blobhaus went back to its last copy. The damaged file is still in ~/.blobhaus."
            }
        }
        turn(on: UserDefaults.standard.bool(forKey: Preference.remembers))
        refresh()
    }

    /// Turning it off keeps what is already remembered.
    func turn(on isWanted: Bool) {
        UserDefaults.standard.set(isWanted, forKey: Preference.remembers)
        attempt {
            if isWanted {
                guard let program = Bundle.main.url(forAuxiliaryExecutable: "blobhaus-memory") else {
                    throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "The memory program is missing from the app. Run ./build.sh again."])
                }
                try house.startRemembering(with: program)
            } else {
                try house.stopRemembering()
            }
        }
        isOn = house.remembers
    }

    func refresh() {
        attempt {
            let latest = try store?.memories() ?? []
            if latest != memories { memories = latest }
        }
    }

    func setPinned(_ isPinned: Bool, _ memory: Memory) { change { try $0.setPinned(isPinned, memory) } }
    func rewrite(_ memory: Memory, as text: String) { change { try $0.rewrite(memory, as: text) } }
    func forget(_ memory: Memory) { change { try $0.forget(memory) } }
    func forgetEverything() { change { try $0.forgetEverything() } }

    private func change(_ work: (MemoryStore) throws -> Void) {
        attempt { if let store { try work(store) } }
        refresh()
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }
}
