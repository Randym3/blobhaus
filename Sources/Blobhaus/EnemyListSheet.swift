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
            StillPictureView(picture: enemy.portrait()).frame(width: 150, height: 110)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(enemy.story).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Text(enemy.advice).fixedSize(horizontal: false, vertical: true)
                Text(numbers).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var title: String {
        if enemy.isBoss { return "\(enemy.name) (boss)" }
        return enemy.isHacker ? "\(enemy.name) (hacker)" : enemy.name
    }

    private var numbers: String {
        "Health \(Int(enemy.health))   Damage \(Int(enemy.damage))   \(enemy.shield > 0 ? "Shield on hard \(Int(enemy.shield))   " : "")Speed \(Int(enemy.speed))   Gold \(enemy.goldText)   Beaten \(defeated) times"
    }
}
