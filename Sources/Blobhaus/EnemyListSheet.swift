import BlobhausCore
import SwiftUI

/// For the people who make the game: every enemy, its numbers, and how often this player has beaten it.
struct EnemyListSheet: View {
    @ObservedObject var arcade: Arcade
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                ForEach(Place.allCases, id: \.self) { place in
                    Section(place.name) {
                        ForEach(Enemy.all.filter { $0.place == place }) { enemy in
                            EnemyRow(enemy: enemy, defeated: arcade.wallet.defeated[enemy.id] ?? 0)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                Text("\(Enemy.all.count) enemies. Change them in Bestiary.swift.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 680, height: 680)
    }
}

private struct EnemyRow: View {
    let enemy: Enemy
    let defeated: Int

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            StillAsciiView(canvas: enemy.portrait()).frame(width: 150, height: 110)
            VStack(alignment: .leading, spacing: 4) {
                Text(enemy.isBoss ? "\(enemy.name) (boss)" : enemy.name).font(.headline)
                Text(enemy.story).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Text(enemy.advice).fixedSize(horizontal: false, vertical: true)
                Text(numbers).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var numbers: String {
        "Health \(Int(enemy.health))   Damage \(Int(enemy.damage))   Speed \(Int(enemy.speed))   Gold \(enemy.goldText)   Beaten \(defeated) times"
    }
}

/// A canvas that doesn't move.
struct StillAsciiView: NSViewRepresentable {
    let canvas: AsciiCanvas

    func makeNSView(context: Context) -> AsciiView { AsciiView(canvas: canvas, backdrop: background) }

    func updateNSView(_ view: AsciiView, context: Context) {
        view.canvas = canvas
        view.backdrop = background
    }

    private var background: Ink { canvas.lines[0][0].background }
}
