import XCTest
@testable import BlobhausCore

final class WalletTests: XCTestCase {
    private let monday = Date(timeIntervalSince1970: 1_800_000_000)
    private var tuesday: Date { monday.addingTimeInterval(24 * 3600) }

    private func wallet(gold: Int) -> Wallet {
        var haul = Quest.Haul()
        haul.gold = gold
        var wallet = Wallet()
        wallet.bank(haul)
        return wallet
    }

    func testUpgradesCostGoldAndStopAtTheTop() {
        var wallet = wallet(gold: 100)
        wallet.buy(.sword)
        XCTAssertEqual(wallet.level(of: .sword), 2)
        XCTAssertEqual(wallet.gold, 40)
        wallet.buy(.sword)
        XCTAssertEqual(wallet.level(of: .sword), 2, "Too expensive")

        var rich = self.wallet(gold: 100_000)
        for _ in 0..<10 { rich.buy(.fireball) }
        XCTAssertEqual(rich.level(of: .fireball), Upgrade.topLevel)
        XCTAssertEqual(rich.gold, 100_000 - 60 - 160 - 380 - 800)
    }

    func testGoldForCreditsHasADailyLimit() {
        var wallet = wallet(gold: 10_000)
        for _ in 0..<20 { wallet.trade(on: monday) }
        XCTAssertEqual(wallet.credits, Prices.creditsFromGoldPerDay)
        XCTAssertFalse(wallet.canTrade(on: monday))
        XCTAssertTrue(wallet.canTrade(on: tuesday))
    }

    func testAdsHaveADailyLimit() {
        var wallet = Wallet()
        for _ in 0..<50 { wallet.earnFromAd(on: monday) }
        XCTAssertEqual(wallet.credits, Prices.adsPerDay * Prices.creditsPerAd)
        XCTAssertEqual(wallet.adsLeft(on: tuesday), Prices.adsPerDay)
    }

    func testCreditsBuyPassesButNeverTheFreeTier() {
        var wallet = Wallet()
        for _ in 0..<7 { wallet.earnFromAd(on: monday) }
        wallet.redeem(.best)
        wallet.redeem(.everyday)
        XCTAssertEqual(wallet.passes, [:])
        wallet.redeem(.strong)
        XCTAssertEqual(wallet.passes, [.strong: 1])
        XCTAssertEqual(wallet.credits, 10)
    }

    func testAWalletSurvivesBeingSaved() throws {
        var wallet = wallet(gold: 500)
        wallet.buy(.lightning)
        wallet.trade(on: monday)
        let saved = try JSONEncoder().encode(wallet)
        XCTAssertEqual(try JSONDecoder().decode(Wallet.self, from: saved), wallet)
    }
}
