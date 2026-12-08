import XCTest
@testable import PokeTokenBar

/// Not committed: the owner's expedition under way, from a copy of his save (PTB_SAVE_COPY): its battles replayed, its
/// team against the one "Compose for me" picks, their odds.
@MainActor
final class ZZRunReview: XCTestCase {
    func testReview() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        var state = try JSONDecoder().decode(CompanionState.self, from: data)
        let e = try XCTUnwrap(state.dungeons.expedition)
        let names = { (id: Int) -> String in "#\(id)" }
        print("REVIEW dungeon \(e.dungeon) boss \(e.boss.speciesID) \(e.boss.form?.rawValue ?? "") floor \(e.floor)/\(e.floors)")
        print("REVIEW boss types \(PokemonTypeData.types(forSpeciesID: e.boss.speciesID, form: e.boss.form).map(\.rawValue))")
        for m in e.team {
            print("REVIEW member \(m.entryID.prefix(4)) \(names(m.spec.speciesID)) \(m.spec.form?.rawValue ?? "") types \(PokemonTypeData.types(forSpeciesID: m.spec.speciesID, form: m.spec.form).map(\.rawValue)) hp \(m.spec.hp)/\(m.spec.stats.hp) moves \(m.spec.moves)")
        }
        print("REVIEW savedTeam matches: \(Set(state.dungeons.savedTeam) == Set(e.team.map(\.entryID))) saved \(state.dungeons.savedTeam.count)")
        // The battles as they were fought.
        for entry in e.log {
            guard case .battle(let b) = entry.kind else { continue }
            let outcome = BattleEngine.run(b.setup)
            print("REVIEW battle floor \(entry.floor) \(b.kind) won \(b.won) foes \(b.foes)")
            var dealt: [String: Int] = [:], taken: [String: Int] = [:]
            var lines: [String] = []
            for ev in outcome.events {
                switch ev.event {
                case .enter(let side, _, let battler): lines.append("  enter \(side) \(battler)")
                case .hit(let a, let t, let move, let damage, let hp, let eff, let crit):
                    dealt[a, default: 0] += damage; taken[t, default: 0] += damage
                    lines.append("  \(a) \(move) -> \(t) \(damage) (hp \(hp)) x\(eff)\(crit ? " crit" : "")")
                case .faint(let battler): lines.append("  FAINT \(battler)")
                case .stat(let battler, let stat, let change): lines.append("  stat \(battler) \(stat) \(change)")
                case .hurt(let battler, let amount, _, let cause): lines.append("  hurt \(battler) \(amount) \(cause)")
                default: break
                }
            }
            print(lines.prefix(70).joined(separator: "\n"))
            print("REVIEW dealt \(dealt) taken \(taken)")
        }
        // As at the departure: no expedition, every Pokémon free; the team and the composer's pick, their odds.
        let team = e.team
        state.dungeons.expedition = nil
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzreview-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let boss = e.boss
        let dungeon = DungeonCatalog.dungeon(e.dungeon)
        let fresh = team.map { m -> ExpeditionMember in
            var m = m
            m.spec.hp = m.spec.stats.hp
            return m
        }
        let mine = DungeonTeamBuilder.odds(team: fresh, dungeon: dungeon, runs: 200, berries: [.sitrus: 7], boss: boss)
        print("REVIEW my team odds reach \(mine.reach) win \(mine.win)")
        let choice = store.composeChoice(for: e.dungeon)
        print("REVIEW composer candidates \(choice.teams.count) boss \(String(describing: choice.boss))")
        for (i, t) in choice.teams.enumerated() {
            let o = DungeonTeamBuilder.odds(team: t, dungeon: dungeon, runs: 200, berries: [.sitrus: 7], boss: boss)
            print("REVIEW candidate \(i) \(t.map { "\($0.spec.speciesID)\($0.spec.form.map { "-\($0.rawValue)" } ?? "")" }) reach \(o.reach) win \(o.win) same \(Set(t.map(\.entryID)) == Set(team.map(\.entryID)))")
        }
        let picked = choice.run()
        print("REVIEW composer picks the running team: \(Set(picked.map(\.entryID)) == Set(team.map(\.entryID)))")
    }

    /// From where the run stands now, the rest walked many times over: how often the boss falls.
    func testFromHere() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let e = try XCTUnwrap(state.dungeons.expedition)
        let dungeon = DungeonCatalog.dungeon(e.dungeon)
        let context = ExpeditionContext(tier: dungeon.tier, shinyDenominator: 64, now: Date(timeIntervalSince1970: 0))
        var reached = 0, won = 0, fainted: [Int] = []
        let runs = 300
        for run in 0..<runs {
            var x = e
            x.seed = UInt64(run) &* 7919 &+ 17
            var atBoss = false
            for _ in 0...(x.floors * 4) {
                if case .capture = x.phase { break }
                if x.isOver { break }
                if !atBoss, x.floor >= x.floors, !x.team.allSatisfy(\.isFainted) { atBoss = true }
                ExpeditionEngine.feed(&x, tokens: x.floorCost, context: context)
                if case .awaitingHeal = x.phase { ExpeditionEngine.answerHeal(&x, paid: false, context: context) }
            }
            var win = false
            if case .capture = x.phase { win = true } else if case .finished(won: true) = x.phase { win = true }
            if atBoss || win { reached += 1 }
            if win { won += 1 }
            fainted.append(x.team.filter(\.isFainted).count)
        }
        print("HERE reach \(Double(reached) / Double(runs)) win \(Double(won) / Double(runs)) fainted at the end avg \(Double(fainted.reduce(0, +)) / Double(runs))")
    }

    /// What the owner's save counts as caught in its dungeons once read by this build.
    func testCaughtBefore() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let caught = state.dungeons.bossesCaught ?? []
        print("CAUGHT \(caught.count) \(caught.sorted()) mewtwo \(caught.contains("ceruleanCave:150")) beaten \(state.dungeons.bossesBeaten.count)")
    }
}
