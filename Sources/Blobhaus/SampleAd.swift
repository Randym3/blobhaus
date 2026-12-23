import BlobhausCore
import SwiftUI

/// Counts down one ad. A real ad network takes over this job, and its server confirms that the ad was watched.
@MainActor
final class AdBreak: ObservableObject {
    static let length = 10

    /// Nil when no ad is showing.
    @Published private(set) var secondsLeft: Int?
    private var countdown: Task<Void, Never>?

    func start(whenWatched: @escaping @MainActor () -> Void) {
        secondsLeft = Self.length
        countdown = Task {
            for second in (0..<Self.length).reversed() {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                secondsLeft = second
            }
            secondsLeft = nil
            whenWatched()
        }
    }

    func skip() {
        countdown?.cancel()
        secondsLeft = nil
    }
}

struct SampleAd: View {
    let secondsLeft: Int
    let skip: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            Text("SAMPLE AD").font(.caption).foregroundStyle(.secondary)
            StillPictureView(picture: Enemy.named(.phishingEmail).portrait()).frame(width: 400, height: 260)
            Text("Your ad here").font(.title2.bold())
            Text("Nobody paid for this one. It stands in for a real ad.").foregroundStyle(.secondary)
            Text("Credits in \(secondsLeft) seconds")
            Button("Skip, no credits", action: skip).keyboardShortcut(.cancelAction)
        }
        .padding(24)
        .frame(width: 560, height: 680)
        .onDisappear(perform: skip)
    }
}
