import XCTest
@testable import Tokedex

/// Tokedex 3's showcase (Killian, 2026-12-09): for a player who updated, never for one who installs, on 3.0.x only,
/// once, kept in the save.
@MainActor
final class UpdateShowcaseTests: XCTestCase {
    private func store(at url: URL? = nil, _ edit: (inout CompanionState) -> Void = { _ in }) throws -> (CompanionStore, URL) {
        let url = url ?? FileManager.default.temporaryDirectory.appendingPathComponent("showcase-\(UUID().uuidString).json")
        if !FileManager.default.fileExists(atPath: url.path) {
            var state = CompanionState()
            state.installBaselineSet = true
            edit(&state)
            try JSONEncoder().encode(state).write(to: url)
            addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        }
        return (CompanionStore(fileURL: url), url)
    }

    /// Reloaded from its file, as the next launch reads it.
    private func reload(_ store: CompanionStore, _ url: URL) throws -> CompanionStore {
        store.flushPendingSave()
        return CompanionStore(fileURL: url)
    }

    func testItPlaysOnTokedexThreePointZeroOnly() {
        for version in ["3.0.0", "3.0.1", "3.0.12"] { XCTAssertTrue(UpdateShowcase.playsOn(version: version), version) }
        for version in ["3.1.0", "3.10.2", "2.5.8", "4.0.0", "", "3"] { XCTAssertFalse(UpdateShowcase.playsOn(version: version), version) }
    }

    func testAnUpdateGetsItOnceAndTheSaveKeepsIt() throws {
        let (s, url) = try store()
        XCTAssertTrue(s.settleShowcase(hadSave: true, version: "3.0.1"), "the popover opens by itself on the banner")
        s.markShowcaseSeen()
        XCTAssertFalse(s.showcasePending(version: "3.0.1"))
        let next = try reload(s, url)
        XCTAssertFalse(next.settleShowcase(hadSave: true, version: "3.0.2"), "kept in the save, a fix does not bring it back")
        XCTAssertTrue(next.state.showcasesSeen.contains(UpdateShowcase.current))
    }

    /// One who updated to 3.0.1 and never opened it gets it on a 3.0.2 fix; on 3.1 nobody does.
    func testAFixStillPlaysItAndThreePointOneNever() throws {
        let (s, url) = try store()
        XCTAssertTrue(s.settleShowcase(hadSave: true, version: "3.0.1"))
        let next = try reload(s, url)
        XCTAssertTrue(next.settleShowcase(hadSave: true, version: "3.0.2"))
        XCTAssertFalse(next.settleShowcase(hadSave: true, version: "3.1.0"))
    }

    /// The fusion shown is the player's two Pokémon most sent into dungeons, the most sent as the head; a Mega counts
    /// as its Pokémon, a fusion sent counts for neither half (Killian, 2026-12-09).
    func testTheShowcaseFusesThePlayersTwoMostSentPokemon() throws {
        func member(_ id: Int, form: PokemonForm? = nil) throws -> ExpeditionMember {
            ExpeditionMember(entryID: "e\(id)", spec: try XCTUnwrap(BattlerSpec.make(id: "m\(id)", speciesID: id, form: form, level: 50)))
        }
        func run(_ team: [ExpeditionMember]) -> DungeonRunRecord {
            var record = DungeonRunRecord(dungeon: .viridianForest, endedAt: Date(), won: true, left: false, floor: 6, floors: 6,
                                          tokens: 1, candies: 0, eggs: 0, items: 0, bossSpeciesID: 15, caught: false)
            record.team = team
            return record
        }
        let megaCharizard = try member(6, form: PokemonForm("mega-x"))
        var fused = try member(3)
        fused.spec.fusion = FusionKey(head: 3, body: 9)
        let history = [run([megaCharizard, try member(94), fused]), run([try member(6), try member(94), try member(25)]),
                       run([try member(6), fused])]
        let (s, _) = try store { $0.dungeons.history = history }
        XCTAssertEqual(UpdateShowcaseView.mostSentIntoDungeons(s), [6, 94, 25])
        UpdateShowcaseView.chosen = nil
        defer { UpdateShowcaseView.chosen = nil }
        XCTAssertEqual(UpdateShowcaseView.pair(for: s), FusionKey(head: 6, body: 94))
    }

    /// An install never gets it: its first launch counts it seen, in the save, so a later 3.0.x does not bring it.
    func testAnInstallNeverGetsIt() throws {
        let (s, url) = try store()
        XCTAssertFalse(s.settleShowcase(hadSave: false, version: "3.0.1"))
        XCTAssertFalse(try reload(s, url).settleShowcase(hadSave: true, version: "3.0.2"))
    }
}
