import XCTest
@testable import Tokedex

/// The odds the app's egg cards show, on a copy of a save (PTB_SAVE). Never committed.
@MainActor
final class ZZRareEggOddsTests: XCTestCase {
    func testOdds() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE"] else { throw XCTSkip("no save") }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("odds-\(UUID().uuidString).json")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: copy)
        defer { try? FileManager.default.removeItem(at: copy) }
        let suite = "ZZOdds-\(UUID())"
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy, defaults: UserDefaults(suiteName: suite)!)
        await store.loadHatchIndex()
        for (label, egg) in [("normal", CompanionStore.EggSpec()), ("uncommon", CompanionStore.EggSpec(tier: .uncommon)),
                             ("rare", CompanionStore.EggSpec(tier: .rare))] {
            let odds = try XCTUnwrap(store.hatchOdds(for: egg), label)
            let line = odds.rarities.map { "\($0.rarity.rawValue) \(String(format: "%.2f", $0.share * 100))%" }.joined(separator: ", ")
            print("ODDS>> \(label): \(line) | new \(String(format: "%.1f", odds.newSpecies * 100))%")
        }
        print("ODDS>> items \(store.state.inventory.filter { $0.value > 0 }.keys.sorted())")
    }
}
