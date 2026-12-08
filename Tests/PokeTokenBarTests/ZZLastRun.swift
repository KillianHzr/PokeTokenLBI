import SwiftUI
import AppKit
import AppKit
import XCTest
@testable import PokeTokenBar

/// Not committed: the owner's last expedition, from a copy of his save (PTB_SAVE_COPY): its battles replayed, its team
/// against the ones "Compose for me" weighs, their odds.
@MainActor
final class ZZLastRun: XCTestCase {
    func testLastRun() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let state = try JSONDecoder().decode(CompanionState.self, from: data)
        let r = try XCTUnwrap(state.dungeons.history.last)
        let team = r.team ?? [], log = r.log ?? []
        print("LAST dungeon \(r.dungeon) boss \(r.bossSpeciesID) won \(r.won) floor \(r.floor)/\(r.floors)")
        for m in team {
            print("LAST member \(m.spec.speciesID) \(m.spec.form?.rawValue ?? "") \(m.spec.ability ?? "") types \(PokemonTypeData.types(forSpeciesID: m.spec.speciesID, form: m.spec.form).map(\.rawValue)) stats \(m.spec.stats) moves \(m.spec.moves)")
        }
        for entry in log {
            guard case .battle(let b) = entry.kind else { continue }
            let outcome = BattleEngine.run(b.setup)
            print("LAST battle floor \(entry.floor) \(b.kind) won \(b.won) foes \(b.foes)")
            for side in b.setup.sides.dropFirst() {
                for f in side.battlers { print("  foe \(f.speciesID) \(f.form?.rawValue ?? "") lv \(f.level) \(f.ability ?? "") hp \(f.hp) stats \(f.stats) moves \(f.moves)") }
            }
            var dealt: [String: Int] = [:], taken: [String: Int] = [:]
            var lines: [String] = []
            for ev in outcome.events {
                switch ev.event {
                case .enter(let side, _, let battler): lines.append("  \(ev.time) enter \(side) \(battler)")
                case .hit(let a, let t, let move, let damage, let hp, let eff, let crit):
                    dealt[a, default: 0] += damage; taken[t, default: 0] += damage
                    lines.append("  \(ev.time) \(a) \(move) -> \(t) \(damage) (hp \(hp)) x\(eff)\(crit ? " crit" : "")")
                case .faint(let battler): lines.append("  \(ev.time) FAINT \(battler)")
                case .stat(let battler, let stat, let change): lines.append("  \(ev.time) stat \(battler) \(stat) \(change)")
                case .hurt(let battler, let amount, _, let cause): lines.append("  \(ev.time) hurt \(battler) \(amount) \(cause)")
                default: lines.append("  \(ev.time) \(ev.event)")
                }
            }
            print(lines.prefix(160).joined(separator: "\n"))
            print("LAST dealt \(dealt) taken \(taken)")
        }
        // The same day: the day's boss is still the one it met. The team and the composer's candidates, their odds.
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzlast-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let dungeon = DungeonCatalog.dungeon(r.dungeon)
        let boss = store.challengeBoss(r.dungeon).map { ExpeditionBoss(speciesID: $0.speciesID, form: $0.form, isShiny: false) } ?? ExpeditionBoss(speciesID: r.bossSpeciesID, form: nil, isShiny: false)
        print("LAST boss now \(boss.speciesID) \(boss.form?.rawValue ?? "")")
        let fresh = team.map { m -> ExpeditionMember in
            var m = m
            m.spec.hp = m.spec.stats.hp
            return m
        }
        let berries: [BattleBerry: Int] = [.sitrus: 6]
        let mine = DungeonTeamBuilder.odds(team: fresh, dungeon: dungeon, runs: 300, berries: berries, boss: boss)
        print("LAST my team odds reach \(mine.reach) win \(mine.win)")
        let choice = store.composeChoice(for: r.dungeon)
        print("LAST composer candidates \(choice.teams.count)")
        for (i, t) in choice.teams.enumerated() {
            let o = DungeonTeamBuilder.odds(team: t, dungeon: dungeon, runs: 300, berries: berries, boss: boss)
            print("LAST candidate \(i) \(t.map { "\($0.spec.speciesID)\($0.spec.form.map { "-\($0.rawValue)" } ?? "")" }) reach \(o.reach) win \(o.win) same \(Set(t.map(\.entryID)) == Set(team.map(\.entryID)))")
            for m in t where !team.contains(where: { $0.entryID == m.entryID }) {
                print("    not in mine: \(m.spec.speciesID) stats \(m.spec.stats) moves \(m.spec.moves)")
            }
        }
        for (i, t) in choice.teams.enumerated() {
            let w24 = DungeonTeamBuilder.winOdds(team: t, dungeon: dungeon, runs: 24, boss: boss)
            let w300 = DungeonTeamBuilder.winOdds(team: t, dungeon: dungeon, runs: 300, boss: boss)
            print("LAST composer view \(i) win24 nobag \(w24) win300 nobag \(w300)")
            // Its loops with the setup moves last.
            let attackFirst = t.map { m -> ExpeditionMember in
                var m = m
                let setup = m.spec.moves.filter { (MoveTable.move($0)?.power ?? 0) == 0 }
                m.spec.moves = m.spec.moves.filter { (MoveTable.move($0)?.power ?? 0) > 0 } + setup
                return m
            }
            let o = DungeonTeamBuilder.odds(team: attackFirst, dungeon: dungeon, runs: 300, berries: berries, boss: boss)
            print("LAST candidate \(i) attack first reach \(o.reach) win \(o.win) loops \(attackFirst.map(\.spec.moves))")
        }
        let picked = choice.run()
        print("LAST composer picks the team used: \(Set(picked) == Set(team.map(\.entryID))) picked \(picked.prefix(6))")
    }

    /// How long a run of the day's dungeon takes, for the compose budget.
    func testTiming() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let r = try XCTUnwrap(state.dungeons.history.last)
        let team = (r.team ?? []).map { m -> ExpeditionMember in var m = m; m.spec.hp = m.spec.stats.hp; return m }
        for id in [DungeonID.daily, .weekly, .ceruleanCave, .hallOfOrigin] {
            let dungeon = DungeonCatalog.dungeon(id)
            let start = Date()
            let o = DungeonTeamBuilder.odds(team: team, dungeon: dungeon, runs: 100, berries: [.sitrus: 6],
                                            boss: id.isChallenge ? ExpeditionBoss(speciesID: 478, form: PokemonForm(rawValue: "mega"), isShiny: false) : nil)
            print("TIMING \(id) \(Date().timeIntervalSince(start) * 10) ms per run, win \(o.win)")
        }
    }

    /// The new search on the owner's save: how long it takes, what it keeps, its odds on many runs.
    func testComposeNow() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzcompose-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let ids = (ProcessInfo.processInfo.environment["PTB_COMPOSE_IDS"] ?? "daily").split(separator: ",").compactMap { DungeonID(rawValue: String($0)) }
        for id in ids {
            let choice = store.composeChoice(for: id)
            print("NOW \(id) starts \(choice.teams.count) bench \(choice.bench.count) berries \(choice.berries) revives \(choice.revives)")
            var neighbours = 0
            for t in choice.teams { neighbours += choice.swaps(of: t).count }
            print("NOW \(id) swaps from the starts \(neighbours)")
            let start = Date()
            let picked = choice.run()
            print("NOW \(id) search \(Date().timeIntervalSince(start)) s")
            let all = choice.bench.map(\.member)
            let team = picked.compactMap { pid in all.first { $0.entryID == pid } }
            let dungeon = DungeonCatalog.dungeon(id)
            let o = DungeonTeamBuilder.odds(team: team, dungeon: dungeon, runs: 600, seed: 99, berries: choice.berries,
                                            revives: choice.revives, boss: choice.boss)
            print("NOW \(id) picked \(team.map { "\($0.spec.speciesID)\($0.spec.form.map { "-\($0.rawValue)" } ?? "")" }) reach \(o.reach) win \(o.win) (600 other runs)")
            for (i, t) in choice.teams.enumerated() {
                let s = DungeonTeamBuilder.odds(team: t, dungeon: dungeon, runs: 600, seed: 99, berries: choice.berries,
                                                revives: choice.revives, boss: choice.boss)
                print("NOW \(id) start \(i) \(t.map(\.spec.speciesID)) win \(s.win)")
            }
        }
    }

    /// The owner's Team Skull chase of 2026-11-16: the old pick (six highest base stats) and the new one, on 64 seeds.
    func testSkullChase() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzskull-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let ambush = try XCTUnwrap(state.dungeons.ambushes.first)
        let foes = VillainRules.gruntSpecs(ambush.grunts, tier: ambush.tier, seed: ambush.seed)
        let old = try XCTUnwrap(ambush.battle?.setup.sides.first?.battlers)
        let new = store.ambushDefenders(for: ambush)
        func rate(_ mine: [BattlerSpec]) -> Double {
            Double((0..<64).filter { run in
                BattleEngine.run(BattleSetup(sides: [BattleSideSpec(battlers: mine, active: 1), BattleSideSpec(battlers: foes, active: 1)],
                                             seed: 99 &+ UInt64(run) &* 104_729)).winner == 0
            }.count) / 64
        }
        print("SKULL old \(old.map(\.speciesID)) wins \(rate(old))")
        print("SKULL new \(new.map(\.speciesID)) wins \(rate(new)) moves \(new.map(\.moves))")
    }

    /// The catch image of the owner's Pokémon raised, with what it counts for.
    func testCatchImage() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        _ = path
        var state = CompanionState()
        state.installBaselineSet = true
        state.language = .fr
        state.active = MonState(baseID: 172, pathIDs: [172, 25], plannedPathIDs: [172, 25, 26], stageIndex: 1, usedAtStage: 0,
                                rarity: .common, totalForms: 3, nature: .jolly)
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzcatch-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        print("CATCH goals \(store.activeGoals.count)")
        let rendered = await CatchImage.render(store, colorScheme: .dark)
        let image = try XCTUnwrap(rendered)
        let rep = NSBitmapImageRep(cgImage: image)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("catch-image.png"))
    }

    /// The image the result card's button copies, from the owner's save.
    func testResultCardImage() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        if state.dungeons.lastResult == nil, let run = state.dungeons.history.last(where: { $0.won && $0.log != nil }) {
            var loot = ExpeditionLoot(candies: run.candies)
            loot.add(.rareEgg)
            state.dungeons.lastResult = ExpeditionResult(dungeon: run.dungeon, won: true, startedAt: run.endedAt.addingTimeInterval(-3600),
                                                          endedAt: run.endedAt, tokens: run.tokens, battles: 4,
                                                          boss: ExpeditionBoss(speciesID: run.bossSpeciesID, form: nil, isShiny: false),
                                                          caught: run.caught, loot: loot, firstVictory: false, unlocked: [],
                                                          unlockedMove: nil, log: run.log ?? [])
        }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzcard-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        print("CARD result \(store.dungeonProgress.lastResult?.dungeon.rawValue ?? "none")")
        let nav = PopoverNavigation()
        let image = try XCTUnwrap(CardSnapshotButton<ExpeditionResultCard>.render(ExpeditionResultCard(store: store, nav: nav), colorScheme: .dark))
        let rep = NSBitmapImageRep(cgImage: image)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("result-card.png"))
        print("CARD size \(image.width)x\(image.height)")
    }

    /// The image the live card's button copies: a run of Viridian Forest started on a copy of the owner's save.
    func testLiveCardImage() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        state.dungeons.expedition = nil
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzlive-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let team = store.composeTeam(for: .viridianForest)
        XCTAssertTrue(store.startExpedition(.viridianForest, team: team))
        let context = ExpeditionContext(tier: .t1, shinyDenominator: 64, now: Date())
        store.changeDungeons { progress in
            guard var e = progress.expedition else { return }
            for _ in 0..<3 { ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context) }
            progress.expedition = e
        }
        for m in store.expedition?.team ?? [] { _ = await SpriteLoader.image(speciesID: m.spec.speciesID, shiny: m.spec.isShiny, form: m.spec.form) }
        let image = try XCTUnwrap(CardSnapshotButton<ExpeditionCard>.render(ExpeditionCard(store: store, nav: PopoverNavigation()), colorScheme: .dark))
        let rep = NSBitmapImageRep(cgImage: image)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("live-card.png"))
    }

    /// The Pokémon pages of the owner's save with their Costumes section: Eevee, Sylveon, Snorlax.
    func testCostumePages() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        if let liked = ProcessInfo.processInfo.environment["PTB_FAVORITE"] {
            state.favoriteSpecies = Set(state.dex.filter { $0.id.hasPrefix(liked) }.map(\.finalID))
        }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzpage-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        if ProcessInfo.processInfo.environment["PTB_COSTUME_SCREEN"] != nil {
            for entry in CostumeCatalog.lot(month: 11) + CostumeCatalog.lot(month: 12) {
                _ = await SpriteLoader.image(speciesID: entry.speciesID, shiny: false, form: entry.displayForm)
            }
            let height: CGFloat = 520
            let host = NSHostingView(rootView: CostumeCollectionScreen(store: store, onBack: {})
                .frame(width: PopoverMetrics.width, height: height)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.colorScheme, .dark))
            let size = NSSize(width: PopoverMetrics.width, height: height)
            host.frame = NSRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                                  backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            try await Task.sleep(for: .seconds(2))
            host.layoutSubtreeIfNeeded()
            let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: bitmap)
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("costume-screen.png"))
            window.close()
            return
        }
        let pageIDs = (ProcessInfo.processInfo.environment["PTB_PAGE_IDS"] ?? "133,700,143").split(separator: ",").compactMap { Int($0) }
        for id in pageIDs {
            guard let species = store.dexSpecies.first(where: { $0.id == id }) else { print("PAGE no \(id)"); continue }
            await store.loadPokemonDetails(speciesID: id, form: species.form)
            print("PAGE shinies", species.form?.rawValue ?? "nil", store.dexFamilyShinies(store.dexFamily(speciesID: id, form: species.form)).sorted())
            for member in [133, 134, 135, 136, 196, 197, 470, 471, 700] {
                _ = await SpriteLoader.image(speciesID: member, shiny: false)
                _ = await SpriteLoader.image(speciesID: member, shiny: true)
            }
            for entry in CostumeCatalog.entries where entry.speciesID == id {
                _ = await SpriteLoader.image(speciesID: id, shiny: false, form: entry.displayForm)
            }
            let height: CGFloat = CGFloat(Double(ProcessInfo.processInfo.environment["PTB_PAGE_HEIGHT"] ?? "") ?? 900)
            let host = NSHostingView(rootView: PokemonDetailView(store: store, species: species, onBack: {}, onOpenCostumes: {})
                .frame(width: PopoverMetrics.contentWidth, height: height)
                .padding(PopoverMetrics.padding)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.colorScheme, .dark))
            let size = NSSize(width: PopoverMetrics.width, height: height + 2 * PopoverMetrics.padding)
            host.frame = NSRect(origin: .zero, size: size)
            let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                                  backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            try await Task.sleep(for: .seconds(2))
            host.layoutSubtreeIfNeeded()
            let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: bitmap)
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("page-\(id)\(ProcessInfo.processInfo.environment["PTB_FAVORITE"] == nil ? "" : "-liked").png"))
            window.close()
            print("PAGE \(id) costumes \(CostumeCatalog.entries.filter { $0.speciesID == id }.count)")
        }
    }

    /// The owner, 2026-11-17: the weekly's compose took his plain Garchomp, not his Mega Garchomp Z.
    func testWeeklyComposeGarchomp() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzweekly-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let boss = store.challengeBoss(.weekly)
        print("WEEKLY boss \(boss.map { "\($0.speciesID) \($0.form.rawValue)" } ?? "none") rules \(store.teamRules(.weekly))")
        let names: [String: String] = Dictionary(store.dungeonCandidates.map { ($0.id, "\($0.finalID)\($0.form.map { "-" + $0.rawValue } ?? "")") }, uniquingKeysWith: { a, _ in a })
        let choice = store.composeChoice(for: .weekly)
        let ids = await BattleEngine.offMain { choice.run() }
        print("WEEKLY team \(ids.map { names[$0] ?? $0 })")
        let mega = store.dungeonCandidates.first { $0.finalID == 445 && $0.form != nil }
        let plain = store.dungeonCandidates.first { $0.finalID == 445 && $0.form == nil }
        print("WEEKLY mega \(mega.map { $0.id.prefix(8) } ?? "none") \(mega?.form?.rawValue ?? "") plain \(plain.map { $0.id.prefix(8) } ?? "none")")
        if let m = mega, let p = plain, ids.contains(p.id) {
            let swapped = ids.map { $0 == p.id ? m.id : $0 }
            for (label, team) in [("chosen", ids), ("with mega", swapped)] {
                let estimate = store.reachEstimate(team: team, for: .weekly)
                let odds = await BattleEngine.offMain { estimate?.run() }
                print("WEEKLY \(label) \(team.map { names[$0] ?? $0 }) odds \(odds.map { String(describing: $0) } ?? "nil")")
            }
            for entry in [m, p] {
                if let spec = store.dungeonSpec(entry, for: .weekly) {
                    print("WEEKLY spec \(entry.form?.rawValue ?? "plain") types \(spec.types) ability \(spec.ability ?? "-") moves \(spec.moves) stats atk \(spec.stats.attack) spe \(spec.stats.speed) hp \(spec.stats.hp)")
                }
            }
            print("WEEKLY rules valid with mega: \(DungeonTeamRules.isValid(swapped.compactMap { id in store.dungeonCandidates.first { $0.id == id } }.map(DungeonCandidate.init), size: store.teamRules(.weekly).size, rules: store.teamRules(.weekly).rules))")
        }
    }

    /// The hideouts' costs and chests against the tiers' dungeons and the Shop (the owner, 2026-11-17).
    func testHideoutEconomy() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzeco-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        for team in VillainTeam.allCases {
            let id = team.hideoutID
            let tier = DungeonCatalog.dungeon(id).tier
            let regular = DungeonCatalog.all.first { $0.tier == tier && !$0.id.isChallenge && !$0.id.isHideout }
            print("ECO \(team) \(tier) hideout cost \(TokenFormatter.compact(store.dungeonCost(id))) floors \(DungeonCatalog.dungeon(id).floors) | regular \(regular.map { "\($0.id) \(TokenFormatter.compact(store.dungeonCost($0.id)))" } ?? "-") | chest \(VillainRules.leaderChestTable(tier).map { "\($0.drop) \($0.weight)" })")
        }
        for kind in [ItemKind.rareCandy, .greatBall, .ultraBall, .mint] { print("SHOP \(kind) \(store.price(of: kind).map { TokenFormatter.compact($0) } ?? "-")") }
        for rarity in [Rarity?.none, .uncommon, .rare, .legendary] { print("SHOP egg \(rarity.map { "\($0)" } ?? "any") \(TokenFormatter.compact(store.price(of: ShopEntry.egg(rarity))))") }
        let kinds: [ItemKind] = [.rareCandy, .greatBall, .ultraBall, .masterBall, .silverCapsule, .goldCapsule, .legendaryKey, .rareEgg,
                                 .uncommonEgg, .legendaryEgg, .mint, .oranBerry, .sitrusBerry, .revive, .maxRevive]
        for kind in kinds { print("PRICE \(kind) shop \(kind.shopPrice.map { TokenFormatter.compact($0) } ?? "-") theft tier \(VillainRules.tier(of: kind).map { "\($0)" } ?? "-")") }
        for tier in DungeonTier.allCases {
            print("LOOT \(tier) candies \(ExpeditionEngine.candyRange(tier)) chestEggs \(ExpeditionEngine.chestEggOdds(tier)) victory \(CompanionStore.victoryExtraOdds(tier)) items \(Set(ExpeditionEngine.itemTable(tier)))")
        }
    }

    func testCollectionToolbar() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzcoll-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let nav = PopoverNavigation()
        nav.tab = .collection
        let height: CGFloat = 560
        let host = NSHostingView(rootView: CollectionView(store: store, navigation: nav)
            .frame(width: PopoverMetrics.contentWidth, height: height)
            .padding(PopoverMetrics.padding)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, .dark))
        let size = NSSize(width: PopoverMetrics.width, height: height + 2 * PopoverMetrics.padding)
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        window.orderFront(nil)
        try await Task.sleep(for: .seconds(3))
        host.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out).appendingPathComponent("collection.png"))
        window.close()
    }

    // MARK: Issue #183 audit: every main screen of the popover, from the owner's save (not committed)

    private static func uxScrollViews(in view: NSView) -> [NSScrollView] {
        ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap { uxScrollViews(in: $0) }
    }

    private static func uxSnap(_ host: NSView) throws -> CGImage {
        let bounds = host.bounds
        let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 2),
            pixelsHigh: Int(bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = bounds.size
        host.cacheDisplay(in: bounds, to: bitmap)
        return try XCTUnwrap(bitmap.cgImage)
    }

    private static func uxWrite(_ image: CGImage, to url: URL) throws {
        let rep = NSBitmapImageRep(cgImage: image)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
    }

    func testUX183Screens() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["PTB_SAVE_COPY"], let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no copy") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else { return XCTFail("CFFIXED_USER_HOME needed") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let suite = "ZZUX-\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
        try JSONEncoder().encode(state).write(to: file)
        let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
        companion.update(todayTokensByProvider: [:], todayDate: state.lastDate, monthTotal: 0,
                         burnTier: .idle, limitWarning: false, hasUsageData: true)
        for _ in 0..<300 where companion.currentLine == nil { try await Task.sleep(nanoseconds: 10_000_000) }
        defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
        defaults.set("2099-01-01", forKey: "changelogSeen")
        let usage = UsageStore(providers: [], claudeLimitsProvider: ZZUXClaude(), discoverClaudeConfigDirs: { [] },
            readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] }, codexLimitsProvider: ZZUXCodex(),
            antigravityLimitsProvider: ZZUXAntigravity(), cursorLimitsProvider: ZZUXCursor(), statusProvider: ZZUXStatus(),
            autoRefresh: false, defaults: defaults)
        let updater = UpdateChecker(defaults: defaults)
        let eevee = companion.dexSpecies.first { $0.id == 133 }?.collectionID
        let scenarios: [(String, (PopoverNavigation) -> Void)] = [
            ("01-accueil", { _ in }),
            ("02-donjons", { $0.tab = .dungeons }),
            ("03-donjon-page", { $0.tab = .dungeons; $0.dungeonDetail = .mtMoon }),
            ("04-equipe", { $0.tab = .dungeons; $0.dungeonTeam = .mtMoon }),
            ("05-mon-equipe", { $0.tab = .dungeons; $0.showingMyTeam = true }),
            ("06-historique", { $0.tab = .dungeons; $0.showingRunHistory = true }),
            ("07-pokedex-tous", { $0.tab = .collection }),
            ("08-pokedex-obtenus", { $0.tab = .collection; $0.dexScope = .caught }),
            ("09-journal", { $0.tab = .collection; $0.showingCollectionLog = true }),
            ("10-fiche-evoli", { $0.tab = .collection; $0.dexDetailCollectionID = eevee }),
            ("11-stats-collection", { $0.tab = .collection; $0.showingCollectionStats = true }),
            ("12-costumes", { $0.tab = .collection; $0.showingCostumes = true }),
            ("13-sac", { $0.tab = .bag }),
            ("14-succes", { $0.tab = .achievements }),
            ("15-boutique", { $0.tab = .shop }),
        ]
        let only = env["PTB_ONLY"]
        let dir = URL(fileURLWithPath: out)
        for (name, setup) in scenarios where only == nil || name.hasPrefix(only!) {
            let nav = PopoverNavigation()
            setup(nav)
            let content = PopoverView().environment(usage).environment(companion).environment(updater).environment(nav)
                .environment(\.colorScheme, .dark)
                .frame(width: PopoverMetrics.width)
                .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
            let host = NSHostingView(rootView: content)
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: 800)
            let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: PopoverMetrics.width, height: 800),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            try await Task.sleep(for: .milliseconds(Int(env["PTB_WAIT"] ?? "") ?? 3000))
            host.layoutSubtreeIfNeeded()
            let fit = max(200, host.fittingSize.height)
            window.setContentSize(NSSize(width: PopoverMetrics.width, height: fit))
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: fit)
            try await Task.sleep(for: .milliseconds(600))
            host.layoutSubtreeIfNeeded()
            let first = try Self.uxSnap(host)
            try Self.uxWrite(first, to: dir.appendingPathComponent("\(name).png"))
            // The full scroll height, page by page, stitched.
            guard let scroll = Self.uxScrollViews(in: host)
                .max(by: { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }),
                  let doc = scroll.documentView?.frame.height else {
                print("UX>> \(name) popover=\(Int(fit)) noscroll")
                window.close(); continue
            }
            let clip = scroll.contentView.bounds.height
            let frame = scroll.convert(scroll.bounds, to: host)
            let top = host.isFlipped ? frame.minY : host.bounds.height - frame.maxY
            print("UX>> \(name) popover=\(Int(fit)) doc=\(Int(doc)) clip=\(Int(clip)) pages=\(String(format: "%.1f", doc / max(clip, 1)))")
            guard doc > clip + 2 else { window.close(); continue }
            var slices: [CGImage] = []
            var shown = clip            // content shown so far, from the top of the document
            let scale: CGFloat = 2
            while shown < doc - 1, slices.count < 30 {
                let target = min(shown, doc - clip)
                scroll.contentView.scroll(to: NSPoint(x: 0, y: target))
                scroll.reflectScrolledClipView(scroll.contentView)
                try await Task.sleep(for: .milliseconds(350))
                host.layoutSubtreeIfNeeded()
                let actual = scroll.contentView.bounds.origin.y
                let page = try Self.uxSnap(host)
                // The new part: from what was shown to the bottom of the clip.
                let newFrom = shown - actual
                let height = clip - newFrom
                guard height > 0.5, let slice = page.cropping(to: CGRect(x: 0, y: (top + newFrom) * scale,
                    width: CGFloat(page.width), height: height * scale)) else { break }
                slices.append(slice)
                shown = actual + clip
            }
            let width = first.width
            let headH = Int((top + clip) * scale)
            let tailH = first.height - headH
            let totalH = headH + slices.reduce(0) { $0 + $1.height } + max(0, tailH)
            guard let ctx = CGContext(data: nil, width: width, height: totalH, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { window.close(); continue }
            var y = totalH   // drawing from the top: CG's origin is at the bottom
            func draw(_ image: CGImage) {
                y -= image.height
                ctx.draw(image, in: CGRect(x: 0, y: y, width: image.width, height: image.height))
            }
            if let head = first.cropping(to: CGRect(x: 0, y: 0, width: width, height: headH)) { draw(head) }
            slices.forEach(draw)
            if tailH > 0, let tail = first.cropping(to: CGRect(x: 0, y: headH, width: width, height: tailH)) { draw(tail) }
            if let full = ctx.makeImage() { try Self.uxWrite(full, to: dir.appendingPathComponent("\(name)-full.png")) }
            window.close()
        }
    }

    /// The screens the first pass could not render: Home's variants, the replay, the Capsules, Luck, Settings, Bonuses,
    /// the calendar, the changelog, the ideas, Prof. Oak's page, a hideout.
    func testUX183More() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["PTB_SAVE_COPY"], let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no copy") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else { return XCTFail("CFFIXED_USER_HOME needed") }
        var base = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        base.language = .fr
        let firstBattle: ExpeditionBattle? = base.dungeons.history.reversed().compactMap { run -> ExpeditionBattle? in
            for entry in run.log ?? [] { if case .battle(let b) = entry.kind, b.setup.sides.count > 1 { return b } }
            return nil
        }.first
        let lastRun = base.dungeons.history.last(where: { $0.log != nil })
        typealias Scenario = (name: String, state: (inout CompanionState) -> Void, store: (CompanionStore) -> Void,
                              nav: (PopoverNavigation) -> Void)
        let none: (inout CompanionState) -> Void = { _ in }
        let noStore: (CompanionStore) -> Void = { _ in }
        let scenarios: [Scenario] = [
            ("h1-accueil-oeuf", none, noStore, { _ in }),
            ("h3-accueil-expedition", { $0.dungeons.expedition = nil; $0.dungeons.lastResult = nil }, { store in
                let team = store.composeTeam(for: .viridianForest)
                _ = store.startExpedition(.viridianForest, team: team)
                let context = ExpeditionContext(tier: .t1, shinyDenominator: 64, now: Date())
                store.changeDungeons { progress in
                    guard var e = progress.expedition else { return }
                    for _ in 0..<3 { ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context) }
                    progress.expedition = e
                }
            }, { _ in }),
            ("h4-accueil-resultat", { state in
                guard let run = state.dungeons.history.last(where: { $0.won && $0.log != nil }) else { return }
                var loot = ExpeditionLoot(candies: run.candies)
                loot.add(.rareEgg)
                state.dungeons.lastResult = ExpeditionResult(dungeon: run.dungeon, won: true,
                    startedAt: run.endedAt.addingTimeInterval(-3600), endedAt: run.endedAt, tokens: run.tokens, battles: 4,
                    boss: ExpeditionBoss(speciesID: run.bossSpeciesID, form: nil, isShiny: false), caught: run.caught,
                    loot: loot, firstVictory: false, unlocked: [], unlockedMove: nil, log: run.log ?? [])
            }, noStore, { _ in }),
            ("h5-accueil-embuscade", { state in
                state.dungeons.ambushes = [
                    VillainAmbush(id: "zz-1", team: .skull, item: "rareCandy", count: 6, at: Date(), seed: 7,
                                  grunts: [19, 41, 23], won: nil, battle: nil, collapsed: nil),
                    VillainAmbush(id: "zz-2", team: .magma, item: "mint", count: 2, at: Date().addingTimeInterval(-3600),
                                  seed: 8, grunts: [218, 322, 228], won: nil, battle: nil, collapsed: true),
                ]
            }, noStore, { _ in }),
            ("h6-donjons-repaire", { state in
                state.dungeons.stashes = [VillainStash(team: .magma, items: ["mint": 2, "ultraBall": 3])]
            }, noStore, { $0.tab = .dungeons }),
            ("r1-replay", none, noStore, { nav in nav.replayBattle = firstBattle; nav.replayStart = 0 }),
            ("p1-expedition-passee", none, noStore, { nav in nav.tab = .dungeons; nav.pastRun = lastRun?.endedAt }),
            ("c1-capsule-argent", none, noStore, { $0.capsule = .silverCapsule }),
            ("c2-menthe", none, noStore, { $0.capsule = .mint }),
            ("l1-chance-resume", none, noStore, { $0.showingLuck = true; $0.luckTab = .summary }),
            ("l2-chance-courbes", none, noStore, { $0.showingLuck = true; $0.luckTab = .curves }),
            ("l3-chance-eclosions", none, noStore, { $0.showingLuck = true; $0.luckTab = .hatches }),
            ("s1-reglages", none, noStore, { $0.showSettings = true }),
            ("b1-bonus", none, noStore, { $0.showingBonuses = true }),
            ("k1-calendrier", none, noStore, { $0.showingCalendar = true }),
            ("n1-nouveautes", none, noStore, { $0.showingChangelog = true }),
            ("i1-idees", none, noStore, { $0.showingIdeas = true }),
            ("o1-chen", none, noStore, { $0.showingOakDetails = true }),
            ("t1-table-types", none, noStore, { $0.tab = .dungeons; $0.showingTypeChart = true }),
        ]
        let only = env["PTB_ONLY"]
        let dir = URL(fileURLWithPath: out)
        for scenario in scenarios where only == nil || scenario.name.hasPrefix(only!) {
            let name = scenario.name
            var state = base
            scenario.state(&state)
            let suite = "ZZUX-\(UUID())"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
            try JSONEncoder().encode(state).write(to: file)
            let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
            companion.update(todayTokensByProvider: [:], todayDate: state.lastDate, monthTotal: 0,
                             burnTier: .idle, limitWarning: false, hasUsageData: true)
            scenario.store(companion)
            defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
            defaults.set("2099-01-01", forKey: "changelogSeen")
            let usage = UsageStore(providers: [], claudeLimitsProvider: ZZUXClaude(), discoverClaudeConfigDirs: { [] },
                readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] }, codexLimitsProvider: ZZUXCodex(),
                antigravityLimitsProvider: ZZUXAntigravity(), cursorLimitsProvider: ZZUXCursor(), statusProvider: ZZUXStatus(),
                autoRefresh: false, defaults: defaults)
            let updater = UpdateChecker(defaults: defaults)
            let nav = PopoverNavigation()
            scenario.nav(nav)
            let content = PopoverView().environment(usage).environment(companion).environment(updater).environment(nav)
                .environment(\.colorScheme, .dark)
                .frame(width: PopoverMetrics.width)
                .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
            let host = NSHostingView(rootView: content)
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: 800)
            let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: PopoverMetrics.width, height: 800),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            try await Task.sleep(for: .milliseconds(Int(env["PTB_WAIT"] ?? "") ?? 3000))
            host.layoutSubtreeIfNeeded()
            let fit = max(200, host.fittingSize.height)
            window.setContentSize(NSSize(width: PopoverMetrics.width, height: fit))
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: fit)
            try await Task.sleep(for: .milliseconds(600))
            host.layoutSubtreeIfNeeded()
            let first = try Self.uxSnap(host)
            try Self.uxWrite(first, to: dir.appendingPathComponent("\(name).png"))
            guard let scroll = Self.uxScrollViews(in: host)
                .max(by: { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }),
                  let doc = scroll.documentView?.frame.height else {
                print("UX>> \(name) popover=\(Int(fit)) noscroll")
                window.close(); continue
            }
            let clip = scroll.contentView.bounds.height
            let frame = scroll.convert(scroll.bounds, to: host)
            let top = host.isFlipped ? frame.minY : host.bounds.height - frame.maxY
            print("UX>> \(name) popover=\(Int(fit)) doc=\(Int(doc)) clip=\(Int(clip)) pages=\(String(format: "%.1f", doc / max(clip, 1)))")
            guard doc > clip + 2 else { window.close(); continue }
            var slices: [CGImage] = []
            var shown = clip
            let scale: CGFloat = 2
            while shown < doc - 1, slices.count < 30 {
                let target = min(shown, doc - clip)
                scroll.contentView.scroll(to: NSPoint(x: 0, y: target))
                scroll.reflectScrolledClipView(scroll.contentView)
                try await Task.sleep(for: .milliseconds(350))
                host.layoutSubtreeIfNeeded()
                let actual = scroll.contentView.bounds.origin.y
                let page = try Self.uxSnap(host)
                let newFrom = shown - actual
                let height = clip - newFrom
                guard height > 0.5, let slice = page.cropping(to: CGRect(x: 0, y: (top + newFrom) * scale,
                    width: CGFloat(page.width), height: height * scale)) else { break }
                slices.append(slice)
                shown = actual + clip
            }
            let width = first.width
            let headH = Int((top + clip) * scale)
            let tailH = first.height - headH
            let totalH = headH + slices.reduce(0) { $0 + $1.height } + max(0, tailH)
            guard let ctx = CGContext(data: nil, width: width, height: totalH, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { window.close(); continue }
            var y = totalH
            func draw(_ image: CGImage) {
                y -= image.height
                ctx.draw(image, in: CGRect(x: 0, y: y, width: image.width, height: image.height))
            }
            if let head = first.cropping(to: CGRect(x: 0, y: 0, width: width, height: headH)) { draw(head) }
            slices.forEach(draw)
            if tailH > 0, let tail = first.cropping(to: CGRect(x: 0, y: headH, width: width, height: tailH)) { draw(tail) }
            if let full = ctx.makeImage() { try Self.uxWrite(full, to: dir.appendingPathComponent("\(name)-full.png")) }
            window.close()
        }
    }
}

private struct ZZUXClaude: ClaudeLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZUXCodex: CodexLimitsProviding { func fetch() async throws -> CodexRateLimitStatus? { nil } }
private struct ZZUXAntigravity: AntigravityLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZUXCursor: CursorLimitsProviding { func fetch() async throws -> CursorRateLimitStatus? { nil } }
private struct ZZUXStatus: ProviderStatusProviding { func fetch() async -> [String: ProviderStatus] { [:] } }

@MainActor
final class ZZTally: XCTestCase {
    func testTallyTiming() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zztally-\(UUID()).json")
        try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        func time(_ name: String, _ n: Int = 5, _ body: () -> Void) {
            let start = Date()
            for _ in 0..<n { body() }
            print("TALLY \(name): \(Int(Date().timeIntervalSince(start) * 1000 / Double(n))) ms")
        }
        time("achievementTally") { _ = store.achievementTally() }
        time("unclaimedAchievementsCount") { _ = store.unclaimedAchievementsCount }
        time("rockSpeciesGraduated") { _ = store.rockSpeciesGraduated }
        time("achievementTallies") { _ = store.achievementTallies() }
        time("activeGoals") { _ = store.activeGoals }
    }
}

@MainActor
final class ZZRenderTiming: XCTestCase {
    func testFirstRenderTimes() throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zztime-\(UUID()).json")
        try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        func time(_ name: String, _ make: () -> AnyView) {
            for run in 0..<3 {
                let start = Date()
                let host = NSHostingView(rootView: make().frame(width: PopoverMetrics.contentWidth, height: 520))
                host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.contentWidth, height: 520)
                host.layoutSubtreeIfNeeded()
                _ = host.fittingSize
                print("RENDER \(name) run\(run): \(Int(Date().timeIntervalSince(start) * 1000)) ms")
            }
        }
        for scope in PopoverNavigation.DexScope.allCases {
            time("collection-\(scope)") {
                let nav = PopoverNavigation(); nav.tab = .collection; nav.dexScope = scope
                return AnyView(CollectionView(store: store, navigation: nav))
            }
        }
        time("journal") {
            let nav = PopoverNavigation(); nav.tab = .collection; nav.showingCollectionLog = true
            return AnyView(CollectionView(store: store, navigation: nav))
        }
        time("bag-hub") {
            let nav = PopoverNavigation(); nav.tab = .bag
            return AnyView(BagHubView(store: store, nav: nav))
        }
        time("achievements") {
            let nav = PopoverNavigation(); nav.tab = .achievements
            return AnyView(BagHubView(store: store, nav: nav))
        }
        let start = Date(); _ = store.speciesRarities; print("RENDER speciesRarities: \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        let s2 = Date(); _ = store.unclaimedAchievementsCount; print("RENDER unclaimedAchievementsCount: \(Int(Date().timeIntervalSince(s2) * 1000)) ms")
    }
}

private struct ZZQuietProvider: UsageProvider {
    let id = "fixture"
    let displayName = "Fixture"
    var reportsCost = false
    func fetchDaily() async throws -> DailyUsage? { nil }
    func fetchEnrichment() async -> ProviderEnrichment { ProviderEnrichment() }
}
private struct ZZQuietClaude: ClaudeLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZQuietCodex: CodexLimitsProviding { func fetch() async throws -> CodexRateLimitStatus? { nil } }
private struct ZZQuietAnti: AntigravityLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZQuietCursor: CursorLimitsProviding { func fetch() async throws -> CursorRateLimitStatus? { nil } }
private struct ZZQuietStatus: ProviderStatusProviding { func fetch() async -> [String: ProviderStatus] { [:] } }

@MainActor
final class ZZPopoverTiming: XCTestCase {
    func testPopoverOpenTimes() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzpop-\(UUID()).json")
        try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
        let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        let defaults = UserDefaults(suiteName: "zzpop-\(UUID())")!
        let store = UsageStore(providers: [ZZQuietProvider()], claudeLimitsProvider: ZZQuietClaude(), discoverClaudeConfigDirs: { [] },
                               readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] },
                               codexLimitsProvider: ZZQuietCodex(), antigravityLimitsProvider: ZZQuietAnti(),
                               cursorLimitsProvider: ZZQuietCursor(), statusProvider: ZZQuietStatus(),
                               autoRefresh: false, defaults: defaults)
        await store.refresh(scheduleEmptyRetry: false)
        let updater = UpdateChecker(defaults: defaults)
        let nav = PopoverNavigation()
        let loops = Int(ProcessInfo.processInfo.environment["PTB_LOOP"] ?? "") ?? 0
        let loopTab: PopoverTab = ProcessInfo.processInfo.environment["PTB_LOOP_TAB"] == "collection" ? .collection : .home
        let tabs: [PopoverTab] = loops > 0 ? [loopTab] + Array(repeating: loopTab, count: loops) : [.home, .home, .home, .collection, .bag, .achievements]
        if loops > 0, let f = ProcessInfo.processInfo.environment["PTB_PID_FILE"] { try? String(ProcessInfo.processInfo.processIdentifier).write(toFile: f, atomically: true, encoding: .utf8) }
        for tab in tabs {
            nav.tab = tab
            let start = Date()
            let host = NSHostingView(rootView: PopoverView().environment(store).environment(companion).environment(updater)
                .environment(nav).frame(width: PopoverMetrics.width, height: 604))
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: 604)
            let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            window.orderFront(nil)
            host.layoutSubtreeIfNeeded()
            host.display()
            print("POPOVER \(tab): \(Int(Date().timeIntervalSince(start) * 1000)) ms")
            window.close()
        }
        func t(_ name: String, _ f: () -> Void) { let s = Date(); f(); print("COST \(name): \(Int(Date().timeIntervalSince(s) * 1000)) ms") }
        let fresh = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        t("fresh tallies (uncached)") { _ = fresh.achievementTallies() }
        t("unclaimedAchievementsCount") { _ = companion.unclaimedAchievementsCount }
        t("unclaimedAchievementsCount again") { _ = companion.unclaimedAchievementsCount }
        t("achievementTallies") { _ = companion.achievementTallies() }
        t("graduatedSpeciesIDs") { _ = companion.graduatedSpeciesIDs }
    }
}

@MainActor
final class ZZSecretDump: XCTestCase {
    func testDumpSecrets() throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_DUMP"] else { throw XCTSkip("no out") }
        let l = L(.fr)
        var store: CompanionStore?
        if let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] {
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzsecret-\(UUID()).json")
            try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
            store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        }
        var rows: [[String: Any]] = []
        for id in DungeonID.allCases {
            let secrets = SecretBosses.candidates(id)
            guard !secrets.isEmpty else { continue }
            let d = DungeonCatalog.dungeon(id)
            rows.append([
                "id": id.rawValue, "name": l.dungeonName(id), "tier": d.tier.rawValue, "bosses": d.bosses,
                "types": d.themeTypes.map(\.rawValue),
                "secrets": secrets.map { s -> [String: Any] in
                    ["species": s.speciesID, "form": s.form?.rawValue ?? "", "key": SecretBosses.key(id, s),
                     "graduated": store?.graduatedSpeciesIDs.contains(s.speciesID) ?? false,
                     "goals": (store?.goals(counting: s.speciesID) ?? []).map { g -> [String: Any] in
                         ["name": l.activeGoalName(g), "count": g.count, "needed": g.needed, "gain": g.gain]
                     },
                     "urls": SpriteStore.spriteURLs(speciesID: s.speciesID, animated: true, shiny: false, form: s.form).map { $0.absoluteString }]
                },
            ])
        }
        let data = try JSONSerialization.data(withJSONObject: ["odds": SecretBosses.odds, "dungeons": rows], options: [.prettyPrinted, .sortedKeys])
        try data.write(to: URL(fileURLWithPath: out))
    }
}

@MainActor
final class ZZUpdateProbe: XCTestCase {
    func testLiveCheck() async throws {
        guard let installed = ProcessInfo.processInfo.environment["PTB_INSTALLED"] else { throw XCTSkip("no commit") }
        let defaults = UserDefaults(suiteName: "zzupdate-\(UUID())")!
        let status = FileManager.default.temporaryDirectory.appendingPathComponent("zzupdate-status-\(UUID())")
        let u = UpdateChecker(currentCommit: installed, defaults: defaults, updateStatusURL: status)
        await u.check(minInterval: 0)
        print("PROBE available=\(String(describing: u.available)) skipped=\(String(describing: u.skipped))")
    }
}

@MainActor
final class ZZFluteProbe: XCTestCase {
    func testFluteDuplicates() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzflute-\(UUID()).json")
        try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        await store.loadHatchIndex()
        let index = try XCTUnwrap(store.hatchIndex)
        let graduated = store.state.graduatedSpeciesIDs
        let owned = Set(ItemKind.drawItems.filter { store.itemCount($0) > 0 })
        print("FLUTE owned items: \(owned.map(\.rawValue).sorted()) flute=\(owned.contains(.legendCharm))")
        for (label, items) in [("with flute", owned.union([.legendCharm])), ("without flute", owned.subtracting([.legendCharm]))] {
            let draw = HatchDraw(collection: store.state, items: items)
            let pool = draw.hatchPool(index, egg: CompanionStore.EggSpec())
            let total = Double(pool.reduce(0) { $0 + $1.weight })
            let dup = Double(pool.filter { graduated.contains($0.base.id) }.reduce(0) { $0 + $1.weight })
            let legend = pool.filter { $0.base.rarity == .legendary }
            let legendW = Double(legend.reduce(0) { $0 + $1.weight })
            let legendDup = Double(legend.filter { graduated.contains($0.base.id) }.reduce(0) { $0 + $1.weight })
            let held = pool.filter { graduated.contains($0.base.id) }.count
            print("FLUTE \(label): lines held \(held)/\(pool.count), divisor \(draw.completeLineDivisor)")
            print(String(format: "FLUTE %@: lines %d, duplicate %.1f%%, legendary %.1f%% (of which already held %.1f%%), legendary held %d/%d",
                         label, pool.count, 100 * dup / total, 100 * legendW / total, 100 * legendDup / total,
                         legend.filter { graduated.contains($0.base.id) }.count, legend.count))
        }
    }
}

@MainActor
final class ZZCapsuleProbe: XCTestCase {
    func testWhereTheGoldCapsuleGoes() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzcap-\(UUID()).json")
        try Data(contentsOf: URL(fileURLWithPath: path)).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        await store.loadHatchIndex()
        let runs = Int(ProcessInfo.processInfo.environment["PTB_RUNS"] ?? "") ?? 48
        var totals: [String: (name: Int, gain: Double, dungeons: [String])] = [:]
        let only = ProcessInfo.processInfo.environment["PTB_DUNGEONS"].map { Set($0.split(separator: ",").map(String.init)) }
        for id in DungeonID.allCases where only.map({ $0.contains(id.rawValue) }) ?? (!id.isChallenge && !id.isHideout && store.state.dungeons.wins(id) == 0) {
            let info = store.dungeonInfo(id)
            let team = store.composeTeam(for: id)
            let entries = team.compactMap { e in store.dungeonCandidates.first { $0.id == e } }
            let members = entries.compactMap { e in store.dungeonSpec(e, for: id).map { ExpeditionMember(entryID: e.id, spec: $0) } }
            let base = DungeonTeamBuilder.winOdds(team: members, dungeon: info, runs: runs)
            print("CAP \(id.rawValue) open=\(store.isDungeonOpen(id)) tier=\(info.tier.rawValue) base win \(Int(base * 100))% team \(entries.map(\.finalID))")
            for (i, e) in entries.enumerated() {
                guard var maxed = Optional(e), maxed.profile != nil else { continue }
                maxed.profile?.ivs = PokemonIVs(hp: 31, attack: 31, defense: 31, specialAttack: 31, specialDefense: 31, speed: 31)
                guard let spec = store.dungeonSpec(maxed, for: id) else { continue }
                var boosted = members
                boosted[i] = ExpeditionMember(entryID: e.id, spec: spec)
                let win = DungeonTeamBuilder.winOdds(team: boosted, dungeon: info, runs: runs)
                let ivs = e.profile.map { [$0.ivs.hp, $0.ivs.attack, $0.ivs.defense, $0.ivs.specialAttack, $0.ivs.specialDefense, $0.ivs.speed] } ?? []
                print("CAP    #\(e.finalID) shiny=\(e.isShiny) ivs=\(ivs) gold -> \(Int(win * 100))% (\(win - base >= 0 ? "+" : "")\(Int((win - base) * 100)))")
                var t = totals[e.id] ?? (e.finalID, 0, [])
                t.gain += win - base
                t.dungeons.append(id.rawValue)
                totals[e.id] = t
            }
        }
        for (id, t) in totals.sorted(by: { $0.value.gain > $1.value.gain }).prefix(8) {
            print("CAP TOTAL #\(t.name) \(id.prefix(8)) +\(Int(t.gain * 100)) pts over \(t.dungeons)")
        }
    }
}
