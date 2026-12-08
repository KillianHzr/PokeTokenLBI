import AppKit
import SwiftUI
import XCTest
@testable import PokeTokenBar

/// Not committed: the Advent calendar and the expedition's loot so far, rendered from the real views (PTB_SHOT_DIR).
@MainActor
final class ZZAdventRenders: XCTestCase {
    private func shot<V: View>(_ view: V, height: CGFloat, name: String, out: String, wait: Double = 3) async throws {
        let size = NSSize(width: PopoverMetrics.width, height: height)
        let host = NSHostingView(rootView: view
            .frame(width: size.width, height: size.height, alignment: .top)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, .dark))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        window.orderFront(nil)
        try await Task.sleep(for: .seconds(wait))
        host.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            .write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
        window.close()
    }

    private func store(_ date: Date, lastDate: String, _ edit: (inout CompanionState) -> Void = { _ in }) throws -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = lastDate
        st.language = .fr
        edit(&st)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzadvent-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        return CompanionStore(provider: PokeAPIClient.shared, clock: { date }, fileURL: url)
    }

    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
        LocalUsageReader.gregorianCalendar().date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func testExpeditionLoot() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let dex: [DexEntry] = [6, 9, 3, 25, 143, 130].map { id in
            var entry = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common, caughtAt: Date())
            entry.id = "e\(id)"
            return entry
        }
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "d"
        st.claimedTodayTokensByProvider = ["test": 0]
        st.language = .fr
        st.dex = dex
        st.active = MonState(baseID: 16, pathIDs: [16, 17, 18], stageIndex: 0, usedAtStage: 0, rarity: .common, totalForms: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzloot-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        let s = CompanionStore(provider: PokeAPIClient.shared, fileURL: url)
        XCTAssertTrue(s.startExpedition(.viridianForest, team: dex.prefix(3).map(\.id)))
        s.changeDungeons {
            $0.expedition?.loot.candies = 2
            $0.expedition?.loot.add(.ultraBall)
            $0.expedition?.loot.add(.sitrusBerry, 2)
            $0.expedition?.loot.add(.revive)
            $0.expedition?.loot.add(.mint)
            $0.expedition?.floor = 3
        }
        try await shot(ExpeditionCard(store: s, nav: PopoverNavigation()).padding(PopoverMetrics.padding), height: 560,
                       name: "expedition-loot-so-far.png", out: out)
    }

    func testRoundRenders() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        // Charizard, Venusaur, Gyarados, Butterfree, Pidgeot, Dragonite: two types each.
        let dex: [DexEntry] = [6, 3, 130, 12, 18, 149].map { id in
            var entry = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common, caughtAt: Date())
            entry.id = "e\(id)"
            return entry
        }
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "d"
        st.claimedTodayTokensByProvider = ["test": 0]
        st.language = .fr
        st.dex = dex
        st.dungeons.savedTeam = dex.map(\.id)
        st.inventory = [ItemKind.ultraBall.rawValue: 3, ItemKind.masterBall.rawValue: 1]
        st.active = MonState(baseID: 16, pathIDs: [16, 17, 18], stageIndex: 0, usedAtStage: 0, rarity: .common, totalForms: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzround-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        let s = CompanionStore(provider: PokeAPIClient.shared, fileURL: url)
        s.changeBag(.ultraBall, by: -3)
        try await shot(DungeonTeamScreen(store: s, dungeon: .viridianForest, onBack: {}, onDepart: {}), height: 520,
                       name: "team-viridian-odds.png", out: out, wait: 25)
        XCTAssertTrue(s.startExpedition(.viridianForest, team: dex.prefix(3).map(\.id)))
        s.changeDungeons {
            $0.expedition?.loot.candies = 2
            $0.expedition?.loot.add(.ultraBall)
            $0.expedition?.loot.add(.greatBall, 2)
            $0.expedition?.loot.add(.sitrusBerry, 2)
            $0.expedition?.loot.add(.revive)
            $0.expedition?.loot.add(.mint)
            var chest = ExpeditionLoot()
            chest.add(.ultraBall)
            chest.add(.sitrusBerry)
            $0.expedition?.log.append(ExpeditionLogEntry(id: 0, floor: 2, date: Date(), kind: .chest(chest)))
            $0.expedition?.floor = 3
        }
        try await shot(ExpeditionCard(store: s, nav: PopoverNavigation()).padding(PopoverMetrics.padding), height: 560,
                       name: "loot-strip.png", out: out)
    }

    func testRenders() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let dec5 = try store(day(2026, 12, 5), lastDate: "2026-12-05") {
            $0.advent = AdventProgress(year: 2026, opened: [1, 2, 3], cameBeforeChristmas: true)
        }
        try await shot(AdventCalendarScreen(store: dec5, onBag: {}, onBack: {}), height: 520, name: "advent-dec05.png", out: out)
        try await shot(AdventBanner(store: dec5) {}.padding(PopoverMetrics.padding), height: 76, name: "advent-banner.png", out: out)
        try await shot(EventCalendarScreen(store: dec5, onAdvent: {}) {}, height: 360, name: "advent-events-calendar.png", out: out)
        let opened = try store(day(2026, 12, 5), lastDate: "2026-12-05") {
            $0.advent = AdventProgress(year: 2026, opened: [1, 2, 3, 4], cameBeforeChristmas: true)
        }
        opened.openAdventBox(5)
        try await shot(AdventCalendarScreen(store: opened, onBag: {}, onBack: {}), height: 520, name: "advent-dec05-opened.png", out: out)
        let dec28 = try store(day(2026, 12, 28), lastDate: "2026-12-28") {
            $0.advent = AdventProgress(year: 2026, opened: Set(1...20).subtracting([7, 12]), cameBeforeChristmas: true)
        }
        try await shot(AdventCalendarScreen(store: dec28, onBag: {}, onBack: {}), height: 520, name: "advent-dec28.png", out: out)
        try await shot(AdventBanner(store: dec28) {}.padding(PopoverMetrics.padding), height: 76, name: "advent-banner-dec28.png", out: out)
    }
}
