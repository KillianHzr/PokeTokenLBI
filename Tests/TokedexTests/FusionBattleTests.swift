import XCTest
@testable import Tokedex

/// Graduated fusions fight in the dungeons (`.notes/fusion/conception.md`, lot 2).
@MainActor
final class FusionBattleTests: XCTestCase {
    private let charmanderOnBulbasaur = FusionKey(head: 4, body: 1)

    func testAFusionsBattlerFollowsInfiniteFusionsRules() throws {
        let spec = try XCTUnwrap(BattlerSpec.make(id: "f", fusion: charmanderOnBulbasaur, level: 100))
        let head = try XCTUnwrap(SpeciesBattleTable.data(speciesID: 4)), body = try XCTUnwrap(SpeciesBattleTable.data(speciesID: 1))
        let base = FusionRules.baseStats(head: head.baseStats, body: body.baseStats)
        XCTAssertEqual(spec.stats, BattleStats.computed(base: base, ivs: Array(repeating: 31, count: 6), evs: [], level: 100,
                                                       nature: nil, speciesID: 1))
        XCTAssertEqual(spec.types, [.fire, .poison], "Charmander's Fire, Bulbasaur's Poison")
        XCTAssertEqual(spec.speciesID, 1, "the body's species, whose shape and weight it has")
        XCTAssertEqual(spec.fusion, charmanderOnBulbasaur)
        XCTAssertFalse(spec.moves.isEmpty)
    }

    private func store(fusions: [GraduatedFusion], dex: [DexEntry] = []) throws -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "2026-12-09"
        st.dex = dex
        st.graduatedFusions = fusions
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusionbattle-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return CompanionStore(fileURL: url)
    }

    private func fusion(_ key: FusionKey, id: String) -> GraduatedFusion {
        GraduatedFusion(id: GraduatedFusion.idPrefix + id, key: key, isShiny: false, rarity: .rare, nature: .modest,
                        profile: PokemonProfile.generate(seed: 3), caughtAt: Date())
    }

    func testAGraduatedFusionIsATeamCandidateWithItsOwnBattler() throws {
        let bulbasaur = DexEntry(baseID: 1, finalID: 1, chainOrder: [1], rarity: .rare, caughtAt: Date())
        let s = try store(fusions: [fusion(charmanderOnBulbasaur, id: "a")], dex: [bulbasaur])
        let entry = try XCTUnwrap(s.dungeonCandidates.first { $0.fusion != nil })
        let spec = try XCTUnwrap(DungeonTeamBuilder.spec(for: entry))
        XCTAssertEqual(spec.fusion, charmanderOnBulbasaur)
        XCTAssertEqual(spec.id, entry.id, "battles map HP back by the entry's id")
        XCTAssertFalse(s.state.dex.contains { $0.fusion != nil }, "never written into the Pokédex")
        // Bulbasaur and a fusion with Bulbasaur's body are not the same species for the one-species rule.
        let team = s.dungeonCandidates.map(DungeonCandidate.init)
        XCTAssertEqual(team.count, 2)
        XCTAssertTrue(DungeonTeamRules.distinctSpecies(team))
        XCTAssertEqual(s.teamSpecies(s.dungeonCandidates.map(\.id)).count, 2)
    }

    /// A fusion with a Charizard body shows no Gigantamax Factor: a fusion has no Gigantamax form.
    func testAFusionHasNoGigantamaxFactor() {
        XCTAssertFalse(fusion(FusionKey(head: 3, body: 6), id: "g").teamEntry.hasGigantamaxFactor)
        var mon = MonState(baseID: 4, pathIDs: [4], plannedPathIDs: [4, 5, 6], stageIndex: 0, usedAtStage: 0, rarity: .rare,
                           totalForms: 3)
        XCTAssertTrue(mon.hasGigantamaxFactor, "a Charmander planned into Charizard, as a Pokémon")
        mon.fusion = FusionPartner(speciesID: 2, form: nil, isHead: false)
        XCTAssertFalse(mon.hasGigantamaxFactor)
    }

    func testTheDungeonsRulesReadTheFusionsOwnTypes() throws {
        let candidate = DungeonCandidate(fusion(charmanderOnBulbasaur, id: "b").teamEntry)
        XCTAssertEqual(candidate.types, [.fire, .poison])
        XCTAssertFalse(DungeonTeamRules.admits(candidate, rules: [.bannedType(.fire)]), "Bulbasaur alone has no Fire")
        XCTAssertTrue(DungeonTeamRules.admits(candidate, rules: [.bannedType(.grass)]), "nor Grass any more")
        XCTAssertTrue(candidate.isStarter)
        XCTAssertNil(candidate.battleFormKind)
    }

    func testAFusionFightsABattleToItsEnd() throws {
        let mine = try XCTUnwrap(BattlerSpec.make(id: "f", fusion: FusionKey(head: 6, body: 9), level: 100))
        let theirs = try XCTUnwrap(BattlerSpec.make(id: "w", speciesID: 3, level: 100))
        let outcome = BattleEngine.runOnOwnStack(BattleSetup(sides: [BattleSideSpec(battlers: [mine], active: 1),
                                                           BattleSideSpec(battlers: [theirs], active: 1)],
                                                   seed: 7, rules: BattleRules.version))
        XCTAssertTrue([0, 1].contains(outcome.winner))
        XCTAssertNotNil(outcome.hpLeft["f"])
    }

    /// The fusion achievements count the graduated fusions (Killian, 2026-12-09).
    func testTheFusionAchievementsCountTheGraduatedFusions() throws {
        let charizard = 6, venusaur = 3, blastoise = 9
        let fusions = [fusion(FusionKey(head: charizard, body: venusaur), id: "1"),
                       fusion(FusionKey(head: 144, body: 25), id: "2")]
        let s = try store(fusions: fusions)
        let starters = FusionGoal.starters.progress(s.state)
        XCTAssertEqual(starters.count, 2, "Charizard and Venusaur")
        XCTAssertTrue(FusionGoal.starterFinals.contains(blastoise))
        XCTAssertFalse(FusionGoal.starterFinals.contains(5), "Charmeleon is not a final")
        XCTAssertEqual(FusionGoal.typePairs.progress(s.state).needed, 171)
        XCTAssertEqual(FusionGoal.typePairs.progress(s.state).count, 2)
        XCTAssertEqual(FusionGoal.legendaryGroups.progress(s.state).count, 1, "Articuno's birds")
        XCTAssertFalse(s.isUnlocked(.starPiece))
        var shiny = fusion(FusionKey(head: 1, body: 4), id: "3")
        shiny.isShiny = true
        XCTAssertTrue(try store(fusions: [shiny]).isUnlocked(.starPiece))
        XCTAssertEqual(ItemKind.starPiece.achievementRewards.first?.kind, .fusionCandy)
    }

    /// Mew's DNA after a hundred graduated fusions, Mewtwo's Gene after the Lab's boss (Killian, 2026-12-09).
    func testMewsDNAAndMewtwosGene() throws {
        let ninetyNine = (0..<99).map { fusion(FusionKey(head: 1, body: 4), id: "n\($0)") }
        XCTAssertFalse(try store(fusions: ninetyNine).isUnlocked(.mewDNA))
        XCTAssertTrue(try store(fusions: ninetyNine + [fusion(FusionKey(head: 4, body: 1), id: "last")]).isUnlocked(.mewDNA))
        XCTAssertEqual(CompanionStore.fusionShinyDenominator(64, mewDNA: true), 24)
        XCTAssertEqual(CompanionStore.fusionShinyDenominator(64, mewDNA: false), 64)
        XCTAssertEqual(CompanionStore.fusionShinyDenominator(12, mewDNA: true), 12, "better odds are kept")
        let s = try store(fusions: [])
        XCTAssertFalse(s.isUnlocked(.mewtwoGene))
        s.noteFusionBossesCaught(1)
        XCTAssertTrue(s.isUnlocked(.mewtwoGene))
        XCTAssertEqual(CollectorBonus.mewtwoGeneFusion, 1.15)
    }

    /// The fusion artifacts speed fusions only.
    func testTheFusionArtifactsSpeedFusionsOnly() throws {
        var st = CompanionState()
        st.installBaselineSet = true
        st.inventory[ItemKind.prismScale.rawValue] = 1
        st.inventory[ItemKind.nSolarizer.rawValue] = 1
        var mon = MonState(baseID: 4, pathIDs: [4], stageIndex: 0, usedAtStage: 0, rarity: .rare, totalForms: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusionart-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let s = CompanionStore(fileURL: url)
        XCTAssertFalse(s.growthSpeedFactors(for: mon).contains { $0.source == .item(.prismScale) }, "a Pokémon")
        mon.fusion = FusionPartner(speciesID: 25, form: nil, isHead: false)
        let sources = s.growthSpeedFactors(for: mon).map(\.source)
        XCTAssertTrue(sources.contains(.item(.prismScale)))
        XCTAssertTrue(sources.contains(.item(.nSolarizer)), "Charmander is a starter")
    }
}

/// The Cinnabar Lab, the fusion dungeon (Killian, 2026-12-09).
@MainActor
final class FusionDungeonTests: XCTestCase {
    private let lab = DungeonCatalog.dungeon(.cinnabarLab)

    func testTheLabIsAT4OutsideTheTiers() {
        XCTAssertEqual(lab.tier, .t4)
        XCTAssertEqual(lab.tier.cost(difficulty: 0.1), 600_000_000)
        XCTAssertTrue(DungeonID.cinnabarLab.isOffTheTiers)
        XCTAssertFalse(DungeonMedals.dungeons(.t4).contains(.cinnabarLab), "it never stands between a player and the T5")
        XCTAssertEqual(lab.unlocks, [.fusionGraduated])
        XCTAssertTrue(lab.wild.allSatisfy(FusionCatalog.contains))
        XCTAssertTrue(lab.bosses.allSatisfy { SpeciesInfo.lineRarity(of: $0) == .legendary })
    }

    func testItsFoesAndBossAreFusions() throws {
        let context = ExpeditionContext(tier: .t4, shinyDenominator: 64, now: Date())
        var e = ExpeditionEngine.start(dungeon: lab, team: [], rules: [], teamSize: 6, seed: 11, cost: 0, berries: [:],
                                       revives: [:], context: context)
        XCTAssertNotNil(e.boss.fusion, "two legendaries fused")
        XCTAssertNotEqual(e.boss.fusion?.head, e.boss.fusion?.body)
        var random = BattleRandom(seed: 3)
        let boss = try XCTUnwrap(ExpeditionEngine.bossSpec(e.boss, tier: .t4, random: &random))
        XCTAssertEqual(boss.fusion, e.boss.fusion)
        XCTAssertTrue(boss.isBoss)
        e.floor = 1
        XCTAssertTrue(ExpeditionEngine.fusionLabItems.contains(.superSplicers))
        XCTAssertEqual(ExpeditionEngine.itemTable(.t4, dungeon: .cinnabarLab), ExpeditionEngine.fusionLabItems)
        XCTAssertNotEqual(ExpeditionEngine.itemTable(.t4), ExpeditionEngine.fusionLabItems)
    }
}
