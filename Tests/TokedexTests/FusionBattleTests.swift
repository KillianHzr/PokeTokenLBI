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
}
