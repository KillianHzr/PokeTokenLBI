import XCTest
@testable import PokeTokenBar

/// Not committed: which of the owner's Pokémon gains most from a better nature (IVs at 31), on a copy of his save.
@MainActor
final class ZZNatureAdvice: XCTestCase {
    func testNatures() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.dungeons.expedition = nil
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zznature-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let foes = DungeonTeamBuilder.sampleFoes(DungeonCatalog.dungeon(.weekly), limit: 30)
        var seen = Set<String>()
        let pool = store.dungeonCandidates.compactMap { entry -> (DexEntry, BattlerSpec, Int)? in
            guard let spec = store.dungeonSpec(entry, for: nil),
                  let data = SpeciesBattleTable.data(speciesID: spec.speciesID, form: spec.form) else { return nil }
            return (entry, spec, data.baseStats.reduce(0, +))
        }.sorted { $0.2 > $1.2 }.filter { seen.insert("\($0.1.speciesID)-\($0.1.form?.rawValue ?? "")").inserted }.prefix(30)
        func score(_ spec: BattlerSpec, _ nature: PokemonNature?) -> Double {
            guard let me = BattlerSpec.make(id: "me", speciesID: spec.speciesID, form: spec.form, level: 100,
                                            nature: nature, ability: spec.ability, moves: spec.moves, isShiny: false) else { return 0 }
            var total = 0.0
            for (i, foe) in foes.enumerated() {
                var f = foe
                f.id = "foe"
                let outcome = BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: [me], active: 1),
                                                                   BattleSideSpec(battlers: [f], active: 1)], seed: UInt64(i + 1)))
                let left = Double(outcome.hpLeft["me"] ?? 0) / Double(me.stats.hp)
                let foeLeft = Double(outcome.hpLeft["foe"] ?? 0) / Double(f.stats.hp)
                total += outcome.winner == 0 ? 1 + left : (1 - foeLeft) * 0.5
            }
            return total / Double(foes.count)
        }
        var rows: [(String, Double, Double, String, [String], String)] = []
        for (entry, spec, bst) in pool {
            let now = score(spec, entry.nature)
            var byNature: [(PokemonNature, Double)] = PokemonNature.allCases.map { ($0, score(spec, $0)) }
            byNature.sort { $0.1 > $1.1 }
            let best = byNature[0].1
            let good = byNature.filter { $0.1 >= best - 0.02 }.map(\.0.rawValue)
            let classes = spec.moves.compactMap { MoveTable.move($0)?.moveClass.rawValue }.joined(separator: ",")
            rows.append(("\(spec.speciesID)\(spec.form.map { "-\($0.rawValue)" } ?? "") bst \(bst) \(entry.isShiny ? "shiny " : "")id \(entry.id.prefix(4))",
                         now, best, entry.nature?.rawValue ?? "-", good, "\(spec.moves) [\(classes)]"))
        }
        for r in rows.sorted(by: { $0.2 > $1.2 }) {
            print(String(format: "NATURE %@ now %.3f (%@) best %.3f gain %.3f good %@ moves %@", r.0, r.1, r.3, r.2, r.2 - r.1,
                         r.4.joined(separator: "/"), r.5))
        }
    }

    /// The shortlist again, wins counted over 60 strong foes and 3 seeds each, by nature.
    func testShortlist() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.dungeons.expedition = nil
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zznature2-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let foes = DungeonTeamBuilder.sampleFoes(DungeonCatalog.dungeon(.weekly), limit: 60)
        let wanted: [Int] = [888, 897, 887, 150, 1005, 1018, 998, 384, 445]
        for species in wanted {
            guard let entry = store.dungeonCandidates.first(where: { $0.finalID == species }),
                  let spec = store.dungeonSpec(entry, for: nil) else { continue }
            func wins(_ nature: PokemonNature?) -> Int {
                guard let me = BattlerSpec.make(id: "me", speciesID: spec.speciesID, form: spec.form, level: 100, nature: nature,
                                                ability: spec.ability, moves: spec.moves) else { return 0 }
                var won = 0
                for (i, foe) in foes.enumerated() {
                    var f = foe
                    f.id = "foe"
                    for seed in 0..<3 {
                        let o = BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: [me], active: 1),
                                                                     BattleSideSpec(battlers: [f], active: 1)],
                                                             seed: UInt64(i * 7 + seed + 1)))
                        if o.winner == 0 { won += 1 }
                    }
                }
                return won
            }
            let now = wins(entry.nature)
            let all = PokemonNature.allCases.map { ($0.rawValue, wins($0)) }.sorted { $0.1 > $1.1 }
            print("SHORT \(species) \(entry.nature?.rawValue ?? "-") now \(now)/180 best \(all.prefix(6).map { "\($0.0) \($0.1)" }.joined(separator: ", ")) worst \(all.last.map { "\($0.0) \($0.1)" } ?? "")")
        }
    }

    /// Garchomp against Mega Garchomp Z, both in their suggested loops, IVs at 31, by nature.
    func testGarchompForms() throws {
        let foes = DungeonTeamBuilder.sampleFoes(DungeonCatalog.dungeon(.weekly), limit: 60)
        for form in [nil, PokemonForm("mega-z")] {
            var entry = DexEntry(baseID: 443, finalID: 445, chainOrder: [443, 444, 445], rarity: .rare, caughtAt: nil)
            entry.form = form
            guard let spec = DungeonTeamBuilder.spec(for: entry, loop: nil, unlocked: [], theme: [], bosses: []) else { continue }
            for nature in [PokemonNature.brave, .jolly, .timid, .modest, .adamant, .hasty] {
                guard let me = BattlerSpec.make(id: "me", speciesID: 445, form: form, level: 100, nature: nature,
                                                ability: spec.ability, moves: spec.moves) else { continue }
                var won = 0
                for (i, foe) in foes.enumerated() {
                    var f = foe
                    f.id = "foe"
                    for seed in 0..<3 where BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: [me], active: 1),
                                                                                BattleSideSpec(battlers: [f], active: 1)],
                                                                         seed: UInt64(i * 7 + seed + 1))).winner == 0 {
                        won += 1
                    }
                }
                print("GARCHOMP \(form?.rawValue ?? "base") \(nature.rawValue) \(won)/180 moves \(spec.moves) speed \(me.stats.speed)")
            }
        }
    }

    /// The owner's own Garchomp, its IVs and nature, then at 31: plain against Mega Z, stats and duels.
    func testOwnGarchomp() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.dungeons.expedition = nil
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzgarchomp-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let entry = try XCTUnwrap(store.state.dex.first { $0.finalID == 445 && !$0.isReleased })
        let foes = DungeonTeamBuilder.sampleFoes(DungeonCatalog.dungeon(.weekly), limit: 60)
        let ivs = entry.profile?.ivs
        print("OWN nature \(entry.nature?.rawValue ?? "-") ivs \(ivs.map { [$0.hp, $0.attack, $0.defense, $0.specialAttack, $0.specialDefense, $0.speed] } ?? [])")
        for maxed in [false, true] {
            for form in [nil, PokemonForm("mega-z")] {
                var e = entry
                e.form = form
                if maxed, var profile = e.profile {
                    for path in CompanionStore.ivKeyPaths { profile.ivs[keyPath: path] = 31 }
                    e.profile = profile
                }
                guard let spec = DungeonTeamBuilder.spec(for: e, loop: nil, unlocked: store.state.dungeons.unlockedMoves) else { continue }
                var won = 0
                for (i, foe) in foes.enumerated() {
                    var f = foe
                    f.id = "foe"
                    var me = spec
                    me.id = "me"
                    for seed in 0..<3 where BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: [me], active: 1),
                                                                                BattleSideSpec(battlers: [f], active: 1)],
                                                                         seed: UInt64(i * 7 + seed + 1))).winner == 0 {
                        won += 1
                    }
                }
                let st = spec.stats
                print("OWN \(maxed ? "ivs31" : "own") \(form?.rawValue ?? "base") \(won)/180 stats \(st.hp)/\(st.attack)/\(st.defense)/\(st.specialAttack)/\(st.specialDefense)/\(st.speed) types \(spec.types.map(\.rawValue)) ability \(spec.ability ?? "-") moves \(spec.moves)")
            }
        }
    }

    /// The owner's Garchomp in Mega Z with a special loop set by hand, by nature.
    func testOwnMegaZSpecialLoop() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let entry = try XCTUnwrap(state.dex.first { $0.finalID == 445 && $0.releasedAt == nil })
        let foes = DungeonTeamBuilder.sampleFoes(DungeonCatalog.dungeon(.weekly), limit: 60)
        let loops: [[String]] = [["dragon-pulse", "earth-power", "flamethrower", "surf"], ["draco-meteor", "dragon-pulse", "earth-power", "fire-blast"]]
        for loop in loops {
            for nature in [entry.nature, .modest, .timid] {
                var e = entry
                e.form = PokemonForm("mega-z")
                e.nature = nature
                guard var me = DungeonTeamBuilder.spec(for: e, loop: loop, unlocked: state.dungeons.unlockedMoves) else { continue }
                me.id = "me"
                var won = 0
                for (i, foe) in foes.enumerated() {
                    var f = foe
                    f.id = "foe"
                    for seed in 0..<3 where BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: [me], active: 1),
                                                                                BattleSideSpec(battlers: [f], active: 1)],
                                                                         seed: UInt64(i * 7 + seed + 1))).winner == 0 {
                        won += 1
                    }
                }
                print("LOOP \(nature?.rawValue ?? "-") \(loop) \(won)/180")
            }
        }
    }
}
