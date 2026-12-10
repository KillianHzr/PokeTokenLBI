import XCTest
@testable import Tokedex

/// The fusion Pokédex's tools, as the Pokédex's (Killian, 2026-12-09): a ♥ for each fusion had, the shiny, ♥ and
/// rarity filters, the search and the orders.
@MainActor
final class FusionDexTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_800_000_000)
    private let venusaurOnCharizard = FusionKey(head: 3, body: 6)
    private let charizardOnVenusaur = FusionKey(head: 6, body: 3)
    private let bulbasaurOnSquirtle = FusionKey(head: 1, body: 7)
    private let mewtwoOnDragonite = FusionKey(head: 150, body: 149)

    private func store(dex: [FusionDexEntry], graduated: [GraduatedFusion] = [], likedSpecies: Set<Int> = [])
        throws -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "2026-12-09"
        st.fusionDex = dex
        st.graduatedFusions = graduated
        st.favoriteSpecies = likedSpecies
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusiondex-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return CompanionStore(fileURL: url)
    }

    private func had(_ key: FusionKey, shiny: Bool = false, at seconds: Double) -> FusionDexEntry {
        FusionDexEntry(key: key, isShiny: shiny, firstAt: date.addingTimeInterval(seconds))
    }

    /// A fusion had is liked and unliked; one never had cannot be. Its team entry is liked as the fusion, never
    /// through its halves' species liked in the Pokédex.
    func testAFusionIsLikedAsAFusion() throws {
        let graduated = GraduatedFusion(id: GraduatedFusion.idPrefix + "a", key: venusaurOnCharizard, isShiny: false,
                                        rarity: .rare, nature: .modest, profile: PokemonProfile.generate(seed: 3),
                                        caughtAt: date)
        let s = try store(dex: [had(venusaurOnCharizard, at: 0)], graduated: [graduated], likedSpecies: [3, 6])
        let entry = graduated.teamEntry
        XCTAssertFalse(s.isFavorite(fusion: venusaurOnCharizard))
        XCTAssertFalse(s.isFavorite(entry), "Venusaur and Charizard liked do not like their fusion")

        s.toggleFavorite(fusion: venusaurOnCharizard)
        XCTAssertTrue(s.isFavorite(fusion: venusaurOnCharizard))
        XCTAssertTrue(s.isFavorite(entry))
        XCTAssertFalse(s.isFavorite(fusion: charizardOnVenusaur), "the other order is another fusion")

        s.toggleFavorite(fusion: charizardOnVenusaur)
        XCTAssertFalse(s.isFavorite(fusion: charizardOnVenusaur), "never had")

        s.toggleFavorite(fusion: venusaurOnCharizard)
        XCTAssertFalse(s.isFavorite(fusion: venusaurOnCharizard))
    }

    /// The likes survive a save and its reload.
    func testLikedFusionsAreSaved() throws {
        var st = CompanionState()
        st.favoriteFusions = [try XCTUnwrap(FusionCatalog.code(bulbasaurOnSquirtle))]
        let back = try JSONDecoder().decode(CompanionState.self, from: JSONEncoder().encode(st))
        XCTAssertEqual(back.favoriteFusions, st.favoriteFusions)
    }

    func testAFusionIsAsRareAsItsRarerHalf() {
        XCTAssertEqual(mewtwoOnDragonite.rarity, .legendary)
        XCTAssertEqual(FusionKey(head: 149, body: 150).rarity, .legendary)
        let rarer = [SpeciesInfo.lineRarity(of: 1), SpeciesInfo.lineRarity(of: 7)].max { $0.sortRank < $1.sortRank }
        XCTAssertEqual(bulbasaurOnSquirtle.rarity, rarer)
    }

    func testTheFiltersAndOrders() throws {
        let plain = had(charizardOnVenusaur, at: 0)
        let shiny = had(charizardOnVenusaur, shiny: true, at: 10)
        let starter = had(bulbasaurOnSquirtle, at: 20)
        let legend = had(mewtwoOnDragonite, at: 30)
        let all = [plain, shiny, starter, legend]
        let titles = [charizardOnVenusaur: "Dracauzarre", bulbasaurOnSquirtle: "Bulbipuce", mewtwoOnDragonite: "Melosse"]
        func shown(query: String = "", shinyOnly: Bool = false, favorites: Set<Int>? = nil, rarity: Rarity? = nil,
                   sort: CompanionStore.CatchLogSortOption = .recentFirst) -> [FusionDexEntry] {
            FusionDexList.visible(all, query: query, shinyOnly: shinyOnly, favorites: favorites, rarity: rarity, sort: sort,
                                  searchText: { titles[$0] ?? "" }, title: { titles[$0] ?? "" })
        }
        XCTAssertEqual(shown(), [legend, starter, shiny, plain])
        XCTAssertEqual(shown(sort: .oldestFirst), [plain, shiny, starter, legend])
        XCTAssertEqual(shown(sort: .numberAsc), [starter, plain, shiny, legend], "Infinite Fusion's numbers, plain first")
        XCTAssertEqual(shown(sort: .numberDesc), [legend, plain, shiny, starter])
        XCTAssertEqual(shown(sort: .nameAsc), [starter, plain, shiny, legend])
        XCTAssertEqual(shown(sort: .nameDesc), [legend, plain, shiny, starter])
        XCTAssertEqual(shown(sort: .rarityDesc).first, legend)
        XCTAssertEqual(shown(shinyOnly: true), [shiny])
        XCTAssertEqual(shown(favorites: [try XCTUnwrap(FusionCatalog.code(bulbasaurOnSquirtle))]), [starter])
        XCTAssertEqual(shown(favorites: []), [])
        XCTAssertEqual(shown(rarity: .legendary), [legend])
        XCTAssertEqual(shown(query: "#150"), [legend], "by number")
        XCTAssertEqual(shown(query: "6.3"), [shiny, plain], "by number, head.body")
        XCTAssertEqual(shown(query: "bulbi"), [starter], "by name")
    }

    /// Home's sprite of a fusion raised links to the fusion's page, not to a Pokémon's (Killian, 2026-12-10).
    func testAFusionLinkOpensTheFusionsPage() {
        let target = try? XCTUnwrap(FusionLink.target(venusaurOnCharizard))
        XCTAssertEqual(target.flatMap(FusionLink.key), venusaurOnCharizard)
        XCTAssertNil(FusionLink.key("4"), "a Pokémon's collection id is not a fusion")
        let nav = PopoverNavigation()
        nav.openDexLink(target ?? "")
        XCTAssertEqual(nav.tab, .collection)
        XCTAssertTrue(nav.dexShowsFusions)
        XCTAssertEqual(nav.openedFusion, venusaurOnCharizard)
        XCTAssertNil(nav.dexDetailCollectionID)
        nav.dexShowsFusions = false
        XCTAssertNil(nav.openedFusion, "back to the Pokémon, the fusion's page closes")
        nav.openDexLink("6")
        XCTAssertEqual(nav.dexDetailCollectionID, "6")
        XCTAssertNil(nav.openedFusion)
    }

    /// The fusions' catch log: the fusions graduated under the grid's tools, each one the individual's own rarity.
    func testTheFusionsCatchLog() {
        func graduated(_ key: FusionKey, _ id: String, shiny: Bool = false, rarity: Rarity, at seconds: Double) -> GraduatedFusion {
            GraduatedFusion(id: GraduatedFusion.idPrefix + id, key: key, isShiny: shiny, rarity: rarity, nature: .modest,
                            profile: PokemonProfile.generate(seed: 2), caughtAt: date.addingTimeInterval(seconds))
        }
        let a = graduated(charizardOnVenusaur, "a", rarity: .rare, at: 0)
        let b = graduated(charizardOnVenusaur, "b", shiny: true, rarity: .rare, at: 10)
        let c = graduated(mewtwoOnDragonite, "c", rarity: .legendary, at: 20)
        let titles = [charizardOnVenusaur: "Dracauzarre", mewtwoOnDragonite: "Melosse"]
        func shown(shinyOnly: Bool = false, rarity: Rarity? = nil, sort: CompanionStore.CatchLogSortOption = .recentFirst)
            -> [String] {
            FusionDexList.visibleLog([a, b, c], query: "", shinyOnly: shinyOnly, favorites: nil, rarity: rarity, sort: sort,
                                     searchText: { titles[$0] ?? "" }, title: { titles[$0] ?? "" }).map(\.id)
        }
        XCTAssertEqual(shown(), [c.id, b.id, a.id], "newest first")
        XCTAssertEqual(shown(sort: .oldestFirst), [a.id, b.id, c.id])
        XCTAssertEqual(shown(shinyOnly: true), [b.id])
        XCTAssertEqual(shown(rarity: .legendary), [c.id])
        XCTAssertEqual(shown(sort: .nameAsc), [a.id, b.id, c.id], "Dracauzarre, plain first, then Melosse")
    }

    /// Mints and Capsules reach the fusions graduated, each with its own nature and IVs (Killian, 2026-12-10).
    func testMintsAndCapsulesReachAGraduatedFusion() throws {
        var profile = PokemonProfile.generate(seed: 5)
        profile.ivs.attack = 3
        let fusion = GraduatedFusion(id: GraduatedFusion.idPrefix + "m", key: venusaurOnCharizard, isShiny: false, rarity: .rare,
                                     nature: .modest, profile: profile, caughtAt: date)
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "2026-12-10"
        st.graduatedFusions = [fusion]
        st.inventory = [ItemKind.mint.rawValue: 1, ItemKind.silverCapsule.rawValue: 1]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusionmint-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let s = CompanionStore(fileURL: url)
        XCTAssertTrue(s.mintCandidates.contains { $0.id == fusion.id })
        XCTAssertTrue(s.capsuleCandidates.contains { $0.id == fusion.id })
        let change = try XCTUnwrap(s.useMint(on: fusion.id))
        XCTAssertEqual(change.from, .modest)
        XCTAssertEqual(s.state.graduatedFusions[0].nature, change.to)
        XCTAssertNotEqual(change.to, .modest)
        XCTAssertTrue(s.useCapsule(.silverCapsule, on: fusion.id, stat: 1))
        XCTAssertEqual(s.state.graduatedFusions[0].profile?.ivs.attack, 31)
        XCTAssertEqual(s.itemCount(.mint), 0)
        XCTAssertEqual(s.itemCount(.silverCapsule), 0)
    }

    /// Home's badge of a fusion raised: new when first had during this raise, a duplicate when had before.
    func testHomeTellsANewFusionFromADuplicate() throws {
        func store(firstAt: Date) throws -> CompanionStore {
            var mon = MonState(baseID: 4, pathIDs: [4], stageIndex: 0, usedAtStage: 0, rarity: .rare, totalForms: 3)
            mon.fusion = FusionPartner(speciesID: 25, form: nil, isHead: true)
            mon.raising = RaisingRecord(hatchedAt: date)
            var st = CompanionState()
            st.installBaselineSet = true
            st.lastDate = "2026-12-10"
            st.active = mon
            st.fusionDex = [FusionDexEntry(key: FusionKey(head: 25, body: 4), isShiny: false, firstAt: firstAt)]
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("fusionnew-\(UUID().uuidString).json")
            try JSONEncoder().encode(st).write(to: url)
            addTeardownBlock { try? FileManager.default.removeItem(at: url) }
            return CompanionStore(fileURL: url)
        }
        XCTAssertEqual(try store(firstAt: date.addingTimeInterval(1)).activeFusionIsNew, true)
        XCTAssertEqual(try store(firstAt: date.addingTimeInterval(-86_400)).activeFusionIsNew, false)
    }

    /// A fusion's page and its dungeon picker list both halves' moves, the body's first, each with where it comes from.
    func testAFusionLearnsBothHalvesMoves() {
        func details(_ id: Int, _ moves: [String]) -> PokemonDetails {
            PokemonDetails(speciesID: id, name: "\(id)", height: 1, weight: 1, baseExperience: nil, genderRate: 4,
                           types: [], baseStats: [:], abilities: [],
                           moves: moves.map { PokemonMoveOption(name: $0, learnMethods: []) })
        }
        let moves = FusionDetailView.learnableMoves(head: details(25, ["thunderbolt", "quick-attack"]),
                                                    body: details(6, ["quick-attack", "flamethrower"]))
        XCTAssertEqual(moves.map(\.name), ["quick-attack", "flamethrower", "thunderbolt"])
        XCTAssertEqual(moves.map(\.fromHead), [true, false, true])
        XCTAssertEqual(moves.map(\.fromBody), [true, true, false])
    }

    /// A save written before the raising record was kept reads its fusions without one.
    func testAFusionSavedWithoutItsRaisingRecordStillReads() throws {
        let fusion = GraduatedFusion(id: GraduatedFusion.idPrefix + "old", key: venusaurOnCharizard, isShiny: false,
                                     rarity: .rare, nature: .modest, profile: nil, caughtAt: date)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(fusion)) as? [String: Any])
        json["raising"] = nil
        let read = try JSONDecoder().decode(GraduatedFusion.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(read.raising)
        XCTAssertEqual(read.key, fusion.key)
    }
}
