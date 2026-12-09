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
}
