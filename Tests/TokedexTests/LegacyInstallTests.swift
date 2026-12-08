import XCTest
@testable import Tokedex

/// The rename of 2026-12-08 changed the bundle identifier, under which macOS files the settings and the token history.
@MainActor
final class LegacyInstallTests: XCTestCase {
    private let oldName = "tkdx-old-\(UUID().uuidString)"
    private let newName = "tkdx-new-\(UUID().uuidString)"
    private var old: UserDefaults!
    private var new: UserDefaults!

    override func setUp() async throws {
        old = UserDefaults(suiteName: oldName)
        new = UserDefaults(suiteName: newName)
    }

    override func tearDown() async throws {
        old.removePersistentDomain(forName: oldName)
        new.removePersistentDomain(forName: newName)
    }

    private func bringOver() { LegacyInstall.bringSettingsOver(into: new, domain: newName, from: oldName) }

    private func record(best: Int, streak: Int) -> StatsRecords.Kept {
        StatsRecords.Kept(bestDay: .init(key: "2026-11-02", tokens: best), longestStreak: streak)
    }

    /// The case of every player who updated: the renamed app knows this month only.
    func testTheHistoryComesBackAndNoDayGoesDown() {
        old.set(["2026-09-01": 10, "2026-12-07": 80, "2026-12-08": 50], forKey: UsageLedger.defaultsKey)
        old.set("2026-09-01", forKey: UsageLedger.coverageKey)
        old.set(["2026-11-30": 4.5, "2026-12-07": 300.0], forKey: CostLedger.defaultsKey)
        old.set(["2026-11-30": 9, "2026-12-07": 80], forKey: CostLedger.tokensKey)
        record(best: 1_600, streak: 12).save(to: old)
        new.set(["2026-12-07": 80, "2026-12-08": 64], forKey: UsageLedger.defaultsKey)
        new.set("2026-12-01", forKey: UsageLedger.coverageKey)
        new.set(["2026-12-07": 284.0, "2026-12-08": 20.0], forKey: CostLedger.defaultsKey)
        new.set(["2026-12-07": 80, "2026-12-08": 64], forKey: CostLedger.tokensKey)
        record(best: 900, streak: 4).save(to: new)

        bringOver()

        let ledger = UsageLedger.load(from: new)
        XCTAssertEqual(ledger.tokensByDay, ["2026-09-01": 10, "2026-12-07": 80, "2026-12-08": 64])
        XCTAssertEqual(ledger.coveredSince, "2026-09-01")
        let costs = CostLedger.load(from: new)
        XCTAssertEqual(costs.costByDay, ["2026-11-30": 4.5, "2026-12-07": 300, "2026-12-08": 20])
        XCTAssertEqual(costs.pricedTokensByDay, ["2026-11-30": 9, "2026-12-07": 80, "2026-12-08": 64])
        XCTAssertEqual(StatsRecords.Kept.load(from: new), record(best: 1_600, streak: 12))
        XCTAssertEqual(UsageLedger.load(from: old).tokensByDay.count, 3, "the old history is only read")
    }

    func testTheSettingsComeBackButNotOverOnesChosenSince() {
        old.set(true, forKey: "floatingPetEnabled")
        old.set(300.0, forKey: "refreshInterval")
        old.set(true, forKey: "showTokensInMenu")
        old.set(true, forKey: "showShopInMenu")
        old.set(["a", "b"], forKey: UsageStore.changelogSeenKey)
        new.set(60.0, forKey: "refreshInterval")
        new.set(false, forKey: "showTokensInMenu")   // written by the first launch, not by the player
        new.set(false, forKey: "showShopInMenu")     // the first launch writes true: the player's choice
        new.set(["b", "c"], forKey: UsageStore.changelogSeenKey)

        bringOver()

        XCTAssertTrue(new.bool(forKey: "floatingPetEnabled"))
        XCTAssertEqual(new.double(forKey: "refreshInterval"), 60)
        XCTAssertTrue(new.bool(forKey: "showTokensInMenu"))
        XCTAssertFalse(new.bool(forKey: "showShopInMenu"))
        XCTAssertEqual(new.stringArray(forKey: UsageStore.changelogSeenKey), ["a", "b", "c"])
    }

    func testItRunsOnceAndNeverForANewPlayer() {
        bringOver()
        XCTAssertNil(new.persistentDomain(forName: newName)?[LegacyInstall.settingsDoneKey], "nothing old: nothing written")
        old.set(true, forKey: "floatingPetEnabled")
        bringOver()
        new.removeObject(forKey: "floatingPetEnabled")
        bringOver()
        XCTAssertNil(new.object(forKey: "floatingPetEnabled"), "a setting cleared since is not brought back")
    }

    /// The saves exported before the rename, and the restore points brought over, carry the old format name.
    func testASaveExportedBeforeTheRenameStillOpens() throws {
        var state = CompanionState()
        state.usedSinceInstall = 1_234
        let data = try SaveTransfer.encode(state: state, appVersion: "2.7.0", deviceName: "Mac", now: Date())
        func named(_ format: String) -> Data {
            Data(String(decoding: data, as: UTF8.self)
                .replacingOccurrences(of: SaveEnvelope.formatID, with: format).utf8)
        }
        XCTAssertEqual(try SaveTransfer.decode(named("poketokenbar.save")).state.usedSinceInstall, 1_234)
        XCTAssertThrowsError(try SaveTransfer.decode(named("another.save")))
    }
}
