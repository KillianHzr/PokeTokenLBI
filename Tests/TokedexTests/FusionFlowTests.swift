import XCTest
@testable import Tokedex

/// Charmander's line evolves; every other species is a line of one.
private struct FusionProvider: PokeProviding {
    func line(baseSpeciesID: Int) async throws -> EvoLine {
        if baseSpeciesID == 4 {
            let tree = EvoNode(speciesID: 4, children: [EvoNode(speciesID: 5, children: [EvoNode(speciesID: 6, children: [])])])
            return EvoLine(baseID: 4, tree: tree, rarity: .rare,
                           names: [4: ["en": "Charmander"], 5: ["en": "Charmeleon"], 6: ["en": "Charizard"]])
        }
        return EvoLine(baseID: baseSpeciesID, tree: EvoNode(speciesID: baseSpeciesID, children: []), rarity: .common,
                       names: [:])
    }
    func baseSpeciesIndex() async throws -> [BaseSpecies] { [BaseSpecies(id: 1, captureRate: 45)] }
    func baseSpecies(id: Int) async throws -> BaseSpecies? { BaseSpecies(id: id, captureRate: 45) }
}

/// A fusion hatches from a fusion egg, evolves its raised half while its partner stays, and graduates into the fusion
/// Pokédex alone (`.notes/fusion/conception.md`).
@MainActor
final class FusionFlowTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_796_800_000)

    private func graduated(_ count: Int) -> [DexEntry] {
        (1...count).map { DexEntry(baseID: $0, finalID: $0, chainOrder: [$0], rarity: .common, caughtAt: date) }
    }

    private func store(species: Int = 513, mode: HatchMode = .fusion,
                       edit: (inout CompanionState) -> Void = { _ in }) throws -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "2026-12-09"
        st.dex = graduated(species)
        st.hatchMode = mode
        edit(&st)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusion-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return CompanionStore(provider: FusionProvider(), clock: { self.date }, fileURL: url, rng: SeededRNG(seed: 7))
    }

    /// Charmander raised, Ivysaur fused as its body: Charmander's head on Ivysaur's body.
    private func charmanderEgg(_ st: inout CompanionState) {
        st.eggIsFusion = true
        st.pendingHatchID = 4
        st.pendingFusionPartner = FusionPartner(speciesID: 2, form: nil, isHead: false)
    }

    func testFusionsOpenAtHalfThePokedex() throws {
        XCTAssertTrue(try store(species: 513).fusionsOpen)
        XCTAssertFalse(try store(species: 512).fusionsOpen)
        XCTAssertFalse(try store(species: 513, mode: .pokemon).nextEggIsFusion, "open, but Home chose Pokémon")
        XCTAssertTrue(try store(species: 513).nextEggIsFusion)
        XCTAssertFalse(try store(species: 512).nextEggIsFusion, "chosen, but not open yet")
    }

    func testAFusionEggHatchesThreeTimesFaster() throws {
        let plain = try store().eggHatchThreshold
        let fusion = try store(edit: charmanderEgg).eggHatchThreshold
        XCTAssertEqual(fusion, plain / 3)
    }

    func testAFusionEvolvesItsRaisedHalfAndGraduatesIntoTheFusionPokedexAlone() async throws {
        let s = try store(edit: charmanderEgg)
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        let hatched = try XCTUnwrap(s.state.active)
        XCTAssertEqual(hatched.currentID, 4)
        XCTAssertEqual(hatched.fusion, FusionPartner(speciesID: 2, form: nil, isHead: false))
        XCTAssertEqual(hatched.fusionKey, FusionKey(head: 4, body: 2))
        XCTAssertEqual(hatched.rarity, .rare)
        XCTAssertEqual(hatched.graduationTotal, PokemonBalance.graduationTotal(.rare) / 3)
        XCTAssertFalse(hatched.hasGrowthBoost)
        XCTAssertEqual(s.state.fusionDex.map(\.key), [FusionKey(head: 4, body: 2)])
        // Home lists the fusion goals its graduation as Charizard/Ivysaur would advance (owner, 2026-12-10).
        XCTAssertEqual(Set(s.activeGoals.map(\.item)), [.prismScale, .mewDNA], "a new pair of types, one more fusion")
        XCTAssertTrue(s.activeGoals.allSatisfy { $0.gain == 1 && $0.count == 0 })

        let dexBefore = s.state.dex
        s.applyUsage(1_000_000_000_000)
        XCTAssertNil(s.state.active, "graduated")
        XCTAssertEqual(s.state.fusionDex.map(\.key),
                       [FusionKey(head: 4, body: 2), FusionKey(head: 5, body: 2), FusionKey(head: 6, body: 2)],
                       "each stage reached is a fusion; the partner stays Ivysaur")
        XCTAssertEqual(s.state.dex, dexBefore, "the Pokémon Pokédex is untouched")
        let graduated = try XCTUnwrap(s.state.graduatedFusions.first)
        XCTAssertEqual(s.state.graduatedFusions.count, 1)
        XCTAssertEqual(graduated.key, FusionKey(head: 6, body: 2), "the individual is the final fusion")
        XCTAssertTrue(GraduatedFusion.isFusionID(graduated.id))
        XCTAssertEqual(graduated.profile?.level, 100, "graduated at its full level")
        XCTAssertEqual(graduated.raising?.hatchedAt, hatched.raising?.hatchedAt, "its raising record kept for its page")
        XCTAssertNotNil(graduated.teamEntry.raising)
        XCTAssertFalse(s.state.collectedFinals.contains("4:6"))
        XCTAssertTrue(s.state.eggIsFusion, "Home chose fusions: the next egg is one")
    }

    /// The species a fusion raises is not in the Pokémon Pokédex while it grows: Charmander, never caught, stays missing.
    func testARaisedFusionIsNotInThePokemonPokedex() async throws {
        let s = try store(species: 514) { st in
            self.charmanderEgg(&st)
            st.dex.removeAll { $0.finalID == 4 }   // 513 species, Charmander not among them
        }
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        XCTAssertTrue(s.isRaisingFusion)
        XCTAssertFalse(s.dexSpecies.contains { $0.id == 4 }, "Charmander is caught only as half of a fusion")
        XCTAssertFalse(s.activeGoals.isEmpty)
        XCTAssertTrue(s.activeGoals.allSatisfy {
            if case .fusions? = $0.item.unlock { return true } else { return false }
        }, "no Pokémon achievement counts a fusion's graduation, only the fusion ones")
        XCTAssertNil(s.activeNews)
    }

    func testAFusionSentOffForABagEggLeavesNoPokemonRecord() async throws {
        let s = try store { st in
            self.charmanderEgg(&st)
            st.inventory[ItemKind.pokemonEgg.rawValue] = 1
        }
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        XCTAssertTrue(s.isRaisingFusion)
        let dexBefore = s.state.dex
        XCTAssertTrue(s.useBagEgg(.pokemonEgg))
        XCTAssertEqual(s.state.dex, dexBefore)
        XCTAssertFalse(s.state.eggIsFusion, "a Bag egg makes a Pokémon")
    }

    func testHomesChoiceTurnsTheOrdinaryEggIncubating() throws {
        let s = try store(mode: .pokemon)
        XCTAssertFalse(s.state.eggIsFusion)
        s.setHatchMode(.fusion)
        XCTAssertTrue(s.state.eggIsFusion)
        s.setHatchMode(.pokemon)
        XCTAssertFalse(s.state.eggIsFusion)
        let closed = try store(species: 100, mode: .pokemon)
        closed.setHatchMode(.fusion)
        XCTAssertFalse(closed.state.eggIsFusion, "not open yet: the egg stays a Pokémon egg")
    }

    /// A Rare Fusion Egg from the Bag: the Pokémon raised is sent off, and the fusion hatched is at least Rare.
    func testARareFusionEggHatchesARareFusion() async throws {
        let s = try store { st in
            st.active = MonState(baseID: 10, pathIDs: [10], stageIndex: 0, usedAtStage: 0, rarity: .common, totalForms: 1)
            st.inventory[ItemKind.rareFusionEgg.rawValue] = 1
        }
        XCTAssertTrue(s.useFusionEgg(.rareFusionEgg))
        XCTAssertTrue(s.state.eggIsFusion)
        XCTAssertEqual(s.state.eggTier, .rare)
        XCTAssertEqual(s.itemCount(.rareFusionEgg), 0)
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        let mon = try XCTUnwrap(s.state.active)
        XCTAssertNotNil(mon.fusion)
        XCTAssertGreaterThanOrEqual(mon.rarity.sortRank, Rarity.rare.sortRank)
    }

    func testTheDnaReverserGivesTheMirrorFusion() async throws {
        let s = try store { st in
            self.charmanderEgg(&st)
            st.inventory[ItemKind.dnaReverser.rawValue] = 1
        }
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        XCTAssertEqual(s.state.active?.fusionKey, FusionKey(head: 4, body: 2))
        XCTAssertTrue(s.useDnaReverser())
        XCTAssertEqual(s.state.active?.fusionKey, FusionKey(head: 2, body: 4), "Ivysaur's head on Charmander's body")
        XCTAssertEqual(s.state.fusionDex.map(\.key), [FusionKey(head: 4, body: 2), FusionKey(head: 2, body: 4)])
        XCTAssertFalse(s.useDnaReverser(), "none left")
    }

    /// The Super Splicers: an egg of exactly the fusion picked, its head raised.
    func testTheSuperSplicersHatchTheFusionPicked() async throws {
        let s = try store { st in st.inventory[ItemKind.superSplicers.rawValue] = 1 }
        XCTAssertFalse(s.useSuperSplicers(head: 4, body: 999), "a species not graduated or not in Infinite Fusion")
        XCTAssertTrue(s.useSuperSplicers(head: 4, body: 25))
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        XCTAssertEqual(s.state.active?.fusionKey, FusionKey(head: 4, body: 25))
        XCTAssertEqual(s.itemCount(.superSplicers), 0)
    }

    /// The Shop sells the fusion items once fusions are open, at the prices Killian validated (2026-12-09).
    func testTheShopSellsFusionItemsOnceOpen() throws {
        let fusion: Set<ItemKind> = [.uncommonFusionEgg, .rareFusionEgg, .superSplicers, .dnaReverser]
        XCTAssertEqual(Set(try store(species: 513).purchasableItems).intersection(fusion), fusion)
        XCTAssertTrue(Set(try store(species: 512).purchasableItems).isDisjoint(with: fusion))
        let s = try store()
        XCTAssertEqual(s.price(of: .uncommonFusionEgg), 83_333_333)
        XCTAssertEqual(s.price(of: .rareFusionEgg), 133_333_333)
        XCTAssertEqual(s.price(of: .superSplicers), 250_000_000)
        XCTAssertEqual(s.price(of: .dnaReverser), 100_000_000)
        XCTAssertNil(ItemKind.legendaryFusionEgg.shopPrice, "found in the fusion dungeon only")
        // Used up, not kept for good: a Use button in the Bag, sold again while one is held.
        for kind in [ItemKind.fusionEgg, .uncommonFusionEgg, .rareFusionEgg, .legendaryFusionEgg, .superSplicers,
                     .dnaReverser, .fusionCandy] {
            XCTAssertFalse(kind.isPassive, "\(kind)")
        }
        let holding = try store { st in st.inventory[ItemKind.superSplicers.rawValue] = 1 }
        XCTAssertTrue(holding.purchasableItems.contains(.superSplicers))
    }

    /// Rare Candies do nothing for a fusion; Fusion Candies do (Killian, 2026-12-09).
    func testAFusionTakesFusionCandiesNotRareCandies() async throws {
        let s = try store { st in
            self.charmanderEgg(&st)
            st.inventory[ItemKind.rareCandy.rawValue] = 3
            st.inventory[ItemKind.fusionCandy.rawValue] = 1
        }
        s.setEggUsageForTesting(s.eggHatchThreshold)
        await s.hatchIfNeeded()
        XCTAssertEqual(s.maxRareCandyUseCount, 0)
        XCTAssertFalse(s.canUseRareCandy)
        let before = s.state.active?.usedAtStage ?? 0
        XCTAssertTrue(s.useFusionCandy())
        XCTAssertTrue((s.state.active?.usedAtStage ?? 0) > before || s.state.active?.stageIndex ?? 0 > 0)
        XCTAssertEqual(s.itemCount(.fusionCandy), 0)
        XCTAssertEqual(FusionCandy.xp, 25_000_000)
        XCTAssertEqual(s.price(of: .fusionCandy), 16_666_667)
    }

    func testASaveWithoutFusionsStillLoads() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(CompanionState())) as? [String: Any])
        for key in ["eggIsFusion", "pendingFusionPartner", "hatchMode", "fusionDex"] { json.removeValue(forKey: key) }
        let state = try JSONDecoder().decode(CompanionState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(state.hatchMode, .pokemon)
        XCTAssertTrue(state.fusionDex.isEmpty)
    }

    func testTheDrawPoolsHoldOnlyFusingSpecies() {
        XCTAssertEqual(FusionCatalog.total, 501 * 501)
        XCTAssertTrue(FusionDraw.partnerPool.allSatisfy { FusionCatalog.contains($0.id) })
        XCTAssertEqual(FusionDraw.partnerPool.count, 501)
        XCTAssertTrue(FusionDraw.raisedPool.contains { $0.id == 4 })
        XCTAssertFalse(FusionDraw.raisedPool.contains { $0.id == 5 }, "Charmeleon evolves from a fusing species")
        XCTAssertEqual(FusionCatalog.fusablePath([4, 5, 6]), [4, 5, 6])
        XCTAssertEqual(FusionCatalog.fusablePath([263, 264, 862]), FusionCatalog.contains(264) ? [263, 264] : [263].filter(FusionCatalog.contains))
    }
}
