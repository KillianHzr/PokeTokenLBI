import XCTest
@testable import Tokedex

/// Tokedex 3's showcase (Killian, 2026-12-09): once, for a player who played before the update, never for a new one,
/// kept seen across launches.
@MainActor
final class UpdateShowcaseTests: XCTestCase {
    func testItWaitsForAPlayerWhoPlayedOnly() {
        XCTAssertTrue(UpdateShowcase.isPending(seen: [], hasPlayed: true))
        XCTAssertFalse(UpdateShowcase.isPending(seen: [], hasPlayed: false))
        XCTAssertFalse(UpdateShowcase.isPending(seen: [UpdateShowcase.current], hasPlayed: true))
    }

    func testItPlaysOnceAndIsKeptSeen() throws {
        let suite = "showcase-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func store() -> UsageStore { UsageStore(providers: [], autoRefresh: false, defaults: defaults) }

        XCTAssertTrue(store().settleShowcase(hasPlayed: true), "the popover opens by itself on the banner")
        store().markShowcaseSeen()
        XCTAssertFalse(store().showcasePending(hasPlayed: true), "kept across launches")
        XCTAssertFalse(store().settleShowcase(hasPlayed: true))
    }

    /// A new player never gets it, not even once they graduated a first Pokémon.
    func testANewPlayerNeverGetsIt() throws {
        let suite = "showcase-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func store() -> UsageStore { UsageStore(providers: [], autoRefresh: false, defaults: defaults) }

        XCTAssertFalse(store().settleShowcase(hasPlayed: false))
        XCTAssertFalse(store().showcasePending(hasPlayed: true), "their first graduation does not bring it")
    }

    /// Played before: a Pokémon or a fusion graduated.
    func testPlayedBeforeIsAGraduation() throws {
        func store(_ edit: (inout CompanionState) -> Void) throws -> CompanionStore {
            var state = CompanionState()
            state.installBaselineSet = true
            edit(&state)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("showcase-\(UUID().uuidString).json")
            try JSONEncoder().encode(state).write(to: url)
            addTeardownBlock { try? FileManager.default.removeItem(at: url) }
            return CompanionStore(fileURL: url)
        }
        XCTAssertFalse(try store { _ in }.hasPlayedBefore)
        XCTAssertTrue(try store {
            $0.dex = [DexEntry(baseID: 1, finalID: 1, chainOrder: [1], rarity: .common, caughtAt: Date())]
        }.hasPlayedBefore)
        XCTAssertTrue(try store {
            $0.graduatedFusions = [GraduatedFusion(id: GraduatedFusion.idPrefix + "a", key: FusionKey(head: 6, body: 3),
                                                   isShiny: false, rarity: .rare, nature: .modest,
                                                   profile: PokemonProfile.generate(seed: 1), caughtAt: Date())]
        }.hasPlayedBefore)
    }
}
