/// Lets only so many through at once. The others wait in line.
@MainActor
final class Turnstile {
    private var free: Int
    private var line: [CheckedContinuation<Void, Never>] = []

    init(places: Int) { free = places }

    func pass<Result>(_ work: () async -> Result) async -> Result {
        if free > 0 { free -= 1 } else { await withCheckedContinuation { line.append($0) } }
        // The place goes straight to the next in line, so nobody can push in.
        defer { if line.isEmpty { free += 1 } else { line.removeFirst().resume() } }
        return await work()
    }
}
