import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: the rows the review of 2026-11-04 fixed, rendered in the languages that broke them.
@MainActor
final class ZZRowShots: XCTestCase {
    private func store(_ language: AppLanguage, _ prepare: (inout CompanionState) -> Void) throws -> CompanionStore {
        var st = CompanionState()
        st.language = language
        st.installBaselineSet = true
        prepare(&st)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzrow-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        return CompanionStore(provider: StubProvider(value: EvoLine(baseID: 16, tree: EvoNode(speciesID: 16, children: []),
                                                                    rarity: .common, names: [:])),
                              fileURL: url, rng: SeededRNG(seed: 3), difficulty: 0.1)
    }

    func testRenderRows() async throws {
        guard let dir = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("set PTB_SHOT_DIR") }
        let languages = (ProcessInfo.processInfo.environment["PTB_LANGS"] ?? "de,ru,pt,es").split(separator: ",")
            .compactMap { AppLanguage(rawValue: String($0)) }
        for language in languages {
            let cards = try store(language) { st in
                st.dex = (1...1025).map { id in
                    DexEntry(baseID: id, finalID: id, chainOrder: [id],
                             rarity: SpeciesGoal.legendaries.contains(id) ? .legendary : .common, caughtAt: nil)
                }
                st.inventory = [ItemKind.treasureMap.rawValue: 1, ItemKind.legendaryKey.rawValue: 1]
                for dungeon in DungeonCatalog.all where !dungeon.id.isChallenge {
                    st.dungeons.wins[dungeon.id.rawValue] = dungeon.id == .victoryRoad ? 0 : 1
                    for (index, boss) in dungeon.bosses.prefix(40).enumerated() {
                        st.dungeons.bossesReached.insert(DungeonProgress.bossKey(dungeon.id, boss))
                        if index % 2 == 0 { st.dungeons.bossesBeaten.insert(DungeonProgress.bossKey(dungeon.id, boss)) }
                    }
                }
            }
            var choosers: [CompanionStore] = []
            var entries: [DexEntry] = []
            for species in [978, 892, 849] {
                var entry = DexEntry(baseID: species, finalID: species, chainOrder: [species], rarity: .common, caughtAt: nil)
                entry.id = "e\(species)"
                entries.append(entry)
                choosers.append(try store(language) { st in
                    st.dex = [entry]
                    st.dungeons.battleForms = Set(BattleForms.forms(speciesID: species).map(\.key))
                })
            }
            let dungeon = DungeonCatalog.dungeon(.ceruleanCave)
            let team: [ExpeditionMember] = [248, 635, 94, 445, 373, 130].compactMap { species in
                var entry = DexEntry(baseID: species, finalID: species, chainOrder: [species], rarity: .common, caughtAt: nil)
                entry.id = "e\(species)"
                entry.profile = PokemonProfile.generate(seed: UInt64(species))
                return DungeonTeamBuilder.spec(for: entry, theme: dungeon.themeTypes).map { ExpeditionMember(entryID: entry.id, spec: $0) }
            }
            var e = ExpeditionEngine.start(dungeon: dungeon, team: team, rules: dungeon.rules, teamSize: 6, seed: 7,
                                           cost: 600_000_000, berries: [:], revives: [:],
                                           context: ExpeditionContext(tier: dungeon.tier, shinyDenominator: 64, now: Date()))
            e.floor = 6
            e.phase = .awaitingHeal(price: 12)
            for index in e.team.indices.prefix(2) { e.team[index].spec.hp = 0 }
            let paused = try store(language) { $0.dungeons.expedition = e }
            for (name, width, view) in [
                ("cards", PopoverMetrics.scrollContentWidth, AnyView(VStack(spacing: 8) {
                    ForEach([DungeonID.ruinsOfAlph, .mtCoronet, .victoryRoad, .ceruleanCave], id: \.self) { id in
                        DungeonCard(store: cards, id: id) {}
                    }
                })),
                ("choosers", PopoverMetrics.contentWidth, AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach(0..<3, id: \.self) { i in BattleFormChooser(store: choosers[i], entry: entries[i]) }
                })),
                ("expedition", PopoverMetrics.scrollContentWidth, AnyView(ExpeditionCard(store: paused, nav: PopoverNavigation()))),
            ] {
                for _ in 0..<2 {
                    let warm = NSHostingView(rootView: view.frame(width: width))
                    warm.frame = NSRect(x: 0, y: 0, width: width, height: 900)
                    warm.layoutSubtreeIfNeeded()
                    try await Task.sleep(nanoseconds: 1_200_000_000)
                }
                let framed = view.frame(width: width, alignment: .leading).padding(10)
                    .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
                    .environment(\.colorScheme, .dark)
                let host = NSHostingView(rootView: framed)
                host.frame = NSRect(origin: .zero, size: host.fittingSize)
                let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: host.frame.width, height: host.frame.height),
                                      styleMask: .borderless, backing: .buffered, defer: false)
                window.contentView = host
                window.appearance = NSAppearance(named: .darkAqua)
                host.layoutSubtreeIfNeeded()
                try await Task.sleep(nanoseconds: 600_000_000)
                let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
                host.cacheDisplay(in: host.bounds, to: rep)
                try XCTUnwrap(rep.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name)-\(language.rawValue).png"))
            }
        }
    }
}
