import BlobhausCore
import SwiftUI

/// Gold buys gear. Credits buy time on bigger models.
struct ShopSheet: View {
    @ObservedObject var arcade: Arcade
    @StateObject private var adBreak = AdBreak()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let secondsLeft = adBreak.secondsLeft {
            SampleAd(secondsLeft: secondsLeft, skip: adBreak.skip)
        } else {
            shop
        }
    }

    private var wallet: Wallet { arcade.wallet }

    private var shop: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section("Gear: you have \(wallet.gold) gold") {
                    ForEach(Upgrade.allCases) { upgrade in
                        UpgradeRow(upgrade: upgrade, wallet: wallet) { arcade.buy(upgrade) }
                    }
                }
                Section("Credits: you have \(wallet.credits)") {
                    ShopRow(
                        title: "Trade \(Prices.goldPerTrade) gold for \(Prices.creditsPerTrade) credits",
                        detail: "\(wallet.tradesLeft()) trades left today",
                        button: "Trade", isReady: wallet.canTrade(), action: arcade.trade
                    )
                    ShopRow(
                        title: "Watch 1 sample ad for \(Prices.creditsPerAd) credits",
                        detail: "\(AdBreak.length) seconds. \(wallet.adsLeft()) left today. You can skip it, but then you get no credits.",
                        button: "Watch", isReady: wallet.adsLeft() > 0
                    ) { adBreak.start(whenWatched: arcade.earnFromAd) }
                }
                Section("Models") {
                    ForEach(ModelTier.allCases) { tier in
                        TierRow(tier: tier, wallet: wallet) { arcade.redeem(tier) }
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                Text("Test version: ads are samples, and passes don't open a real model yet.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 560, height: 680)
    }
}

private struct UpgradeRow: View {
    let upgrade: Upgrade
    let wallet: Wallet
    let buy: @MainActor () -> Void

    var body: some View {
        let level = wallet.level(of: upgrade)
        if let price = upgrade.price(from: level) {
            ShopRow(
                title: "\(upgrade.name) level \(level): \(upgrade.title(at: level))",
                detail: "Next: \(upgrade.title(at: level + 1)), \(upgrade.effect(at: level + 1))",
                button: "\(price) gold", isReady: wallet.canBuy(upgrade), action: buy
            )
        } else {
            ShopRow(
                title: "\(upgrade.name) level \(level): \(upgrade.title(at: level))",
                detail: "\(upgrade.effect(at: level)). This is the best there is.", button: nil, isReady: false, action: buy
            )
        }
    }
}

private struct TierRow: View {
    let tier: ModelTier
    let wallet: Wallet
    let redeem: @MainActor () -> Void

    var body: some View {
        ShopRow(title: tier.name, detail: detail, button: tier.price.map { "\($0) credits" }, isReady: wallet.canRedeem(tier), action: redeem)
    }

    private var detail: String {
        guard tier.price != nil else { return tier.explanation }
        let owned = wallet.passes[tier] ?? 0
        return "\(tier.explanation) \(Prices.minutesPerPass) minutes a pass. You have \(owned)."
    }
}

private struct ShopRow: View {
    let title: String
    let detail: String
    let button: String?
    let isReady: Bool
    let action: @MainActor () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if let button { Button(button, action: action).disabled(!isReady) }
        }
    }
}
