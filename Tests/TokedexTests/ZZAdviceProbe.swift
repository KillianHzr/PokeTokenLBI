import XCTest
@testable import Tokedex

/// Not committed: which dungeon helps the owner's closest achievements, from a copy of his save (PTB_SAVE_COPY).
@MainActor
final class ZZAdviceProbe: XCTestCase {
    func testAdvice() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzadvice-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let l = store.l
        let graduated = store.graduatedSpeciesIDs
        var bossOf: [Int: [DungeonID]] = [:]
        for d in DungeonCatalog.all where d.id != .ruinsOfAlph { for b in d.bosses { bossOf[b, default: []].append(d.id) } }
        func describe(_ id: Int) -> String {
            var s = "\(id)"
            if graduated.contains(id) { s += "[grad]" } else if store.hasCaughtBoss(id) { s += "[caught/egg/raising]" }
            if let ds = bossOf[id] { s += "{boss:\(ds.map(\.rawValue).joined(separator: ","))}" }
            return s
        }
        print("ADV === ACHIEVEMENTS (single claim) ===")
        for kind in ItemKind.allCases {
            let goals = store.unlockProgress(of: kind)
            guard !goals.isEmpty, kind.regionGoals == nil, !store.isUnlocked(kind) else { continue }
            for g in goals {
                let missing = g.goal.species.filter { !graduated.contains($0) }
                print("ADV single \(kind.rawValue) '\(l.itemName(kind))' \(g.count)/\(g.goal.needed) left=\(g.goal.needed - g.count) missing=\(missing.prefix(30).map(describe))")
            }
        }
        print("ADV === ACHIEVEMENTS (tiers) ===")
        for kind in ItemKind.allCases where kind.regionGoals != nil {
            for tier in store.regionTiers(kind) where !tier.isDone {
                let g = tier.progress
                let missing = g.goal.species.filter { !g.registered.contains($0) }
                print("ADV tier \(kind.rawValue) '\(l.itemName(kind))' step \(tier.generation) \(g.count)/\(g.goal.needed) left=\(g.goal.needed - g.count) ready=\(tier.isReady) missing=\(missing.prefix(30).map(describe))")
            }
        }
        print("ADV === DUNGEONS ===")
        for d in DungeonCatalog.all where d.id != .ruinsOfAlph {
            let open = store.isDungeonOpen(d.id)
            let wins = store.state.dungeons.wins(d.id)
            let bosses = d.bosses.map { b -> String in
                let caught = store.state.dungeons.caughtInDungeon(b) ? "C" : (store.hasCaughtBoss(b) ? "have" : "-")
                let beat = store.state.dungeons.beat(b) ? "B" : "-"
                return "\(b)(\(caught)\(beat))"
            }
            print("ADV dungeon \(d.id.rawValue) T\(d.tier.rawValue) open=\(open) wins=\(wins) cost=\(d.cost(difficulty: 0.1) / 1_000_000)M bosses=\(bosses)")
        }
        print("ADV daily boss \(String(describing: store.challengeBoss(.daily).map { "\($0.speciesID)-\($0.form.rawValue) won=\(store.state.dungeons.battleForms.contains($0.key))" }))")
        print("ADV weekly boss \(String(describing: store.challengeBoss(.weekly).map { "\($0.speciesID)-\($0.form.rawValue) won=\(store.state.dungeons.battleForms.contains($0.key))" }))")
        print("ADV keys=\(store.itemCount(.legendaryKey)) expedition=\(store.expedition != nil) oak=\(String(describing: store.oakDungeon.map { "\($0.id.rawValue) \($0.reason) win=\($0.win)" }))")
        let alph = DungeonCatalog.dungeon(.ruinsOfAlph).bosses
        let alphNew = alph.filter { !store.hasCaughtBoss($0) }
        let alphLeg = alph.filter { SpeciesInfo.lineRarity(of: $0) == .legendary }
        let alphNewLeg = alphNew.filter { SpeciesInfo.lineRarity(of: $0) == .legendary }
        let rules = store.teamRules(.ruinsOfAlph)
        print("ADV alph bosses=\(alph.count) new=\(alphNew.count) legendary=\(alphLeg.count) newLegendary=\(alphNewLeg.count) cost=\(DungeonCatalog.dungeon(.ruinsOfAlph).cost(difficulty: 0.1) / 1_000_000)M maps=\(store.itemCount(.treasureMap)) nextRules=\(rules)")
        print("ADV alph new legendaries: \(alphNewLeg)")
        print("ADV eggs from dungeons in bag: \(store.state.dungeons.eggs.map { "\($0.sourceSpeciesID)" })")
    }
}
