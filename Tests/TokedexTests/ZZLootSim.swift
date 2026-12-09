import XCTest
@testable import Tokedex

/// Not committed: what a dungeon brings per expedition, defeats keeping their floors' loot (2026-11-04).
@MainActor
final class ZZLootSim: XCTestCase {
    func testLoot() throws {
        let env = ProcessInfo.processInfo.environment
        guard env["PTB_LOOT_SIM"] != nil else { throw XCTSkip("set PTB_LOOT_SIM") }
        let runs = Int(env["PTB_LOOT_RUNS"] ?? "") ?? 100
        var profiles: [(String, [DexEntry])] = [("average", averageDex())]
        if let path = env["PTB_DUNGEON_SAVE"] {
            let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
            profiles.insert(("owner", state.dex.filter { !$0.isReleased }), at: 0)
        }
        for (name, dex) in profiles {
            print("LOOT === \(name): \(dex.count) graduated, \(runs) runs")
            for dungeon in DungeonCatalog.all where !dungeon.id.isChallenge {
                let pool = dex.compactMap { entry -> (candidate: DungeonCandidate, spec: BattlerSpec)? in
                    DungeonTeamBuilder.spec(for: entry, theme: dungeon.themeTypes).map { (DungeonCandidate(entry), $0) }
                }
                var size = dungeon.teamSize, rules = dungeon.rules
                if dungeon.id == .ruinsOfAlph { (size, rules) = DungeonCatalog.alphRules(seed: 7) }
                let ids = DungeonTeamBuilder.compose(pool, dungeon: dungeon, size: size, rules: rules)
                guard !ids.isEmpty else { print("LOOT \(dungeon.id.rawValue): no team"); continue }
                let team = ids.compactMap { id in pool.first { $0.candidate.entryID == id } }
                    .map { ExpeditionMember(entryID: $0.candidate.entryID, spec: $0.spec) }
                let context = ExpeditionContext(tier: dungeon.tier, shinyDenominator: 64, now: Date(timeIntervalSince1970: 0))
                var won = 0, candies = 0, candiesWon = 0, eggs = 0, floorsLost = 0, floorCandiesWon = 0
                var items: [String: Int] = [:], extras: [String: Int] = [:]
                var random = BattleRandom(seed: 99)
                for run in 0..<runs {
                    var e = ExpeditionEngine.start(dungeon: dungeon, team: team, rules: rules, teamSize: size,
                                                   seed: UInt64(run) &* 104_729 &+ 11, cost: dungeon.floors * 1000,
                                                   berries: [:], revives: [:], context: context)
                    var beforeLast = 0
                    while !e.isOver, case .exploring = e.phase {
                        beforeLast = e.loot.candies
                        ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context)
                        if case .awaitingHeal = e.phase { ExpeditionEngine.answerHeal(&e, paid: false, context: context) }
                    }
                    let bossWon: Bool
                    if case .capture = e.phase { bossWon = true } else if case .finished(won: true) = e.phase { bossWon = true } else { bossWon = false }
                    candies += e.loot.candies
                    eggs += e.loot.eggs.count
                    for (k, v) in e.loot.items { items[k, default: 0] += v }
                    if bossWon {
                        won += 1
                        candiesWon += e.loot.candies
                        floorCandiesWon += beforeLast
                        let x = CompanionStore.victoryExtras(tier: dungeon.tier, random: &random)
                        for (k, v) in x.items { extras[k, default: 0] += v }
                    } else {
                        floorsLost += e.floor
                    }
                }
                let n = Double(runs)
                let itemText = items.sorted { $0.value > $1.value }.map { "\($0.key) \(String(format: "%.2f", Double($0.value) / n))" }.joined(separator: ", ")
                let extraText = extras.sorted { $0.value > $1.value }.map { "\($0.key) \(String(format: "%.2f", Double($0.value) / max(1, Double(won))))" }.joined(separator: ", ")
                print(String(format: "LOOT %@ T%d win %3.0f%% | candies/run %.2f (per win %.2f) | eggs/run %.2f | lost at floor %.1f/%d",
                             dungeon.id.rawValue, dungeon.tier.rawValue, 100 * Double(won) / n, Double(candies) / n,
                             won > 0 ? Double(candiesWon) / Double(won) : 0, Double(eggs) / n,
                             runs - won > 0 ? Double(floorsLost) / Double(runs - won) : 0, dungeon.floors))
                print(String(format: "LOOT    floors' share of a win's candies %.0f%%", candiesWon > 0 ? 100 * Double(floorCandiesWon) / Double(candiesWon) : 0))
                print("LOOT    items/run: \(itemText)")
                print("LOOT    extras/win: \(extraText)")
            }
        }
    }

    private func averageDex() -> [DexEntry] {
        var random = BattleRandom(seed: 42)
        let finals = SpeciesInfo.all.keys.filter { $0 <= 1025 && SpeciesInfo.isFinal($0) && SpeciesBattleTable.all[$0] != nil }.sorted()
        var entries: [DexEntry] = []
        while entries.count < 60 {
            let id = finals[random.below(finals.count)]
            let rarity = SpeciesInfo.lineRarity(of: id)
            let keep: Int = switch rarity { case .common: 100; case .uncommon: 50; case .rare: 25; case .legendary: 5 }
            guard random.below(100) < keep, !entries.contains(where: { $0.finalID == id }) else { continue }
            var profile = PokemonProfile.generate(seed: random.next())
            profile.level = 100
            var entry = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: rarity,
                                 caughtAt: Date(timeIntervalSince1970: 0))
            entry.profile = profile
            entry.isShiny = random.below(64) == 0
            entries.append(entry)
        }
        return entries
    }
}
