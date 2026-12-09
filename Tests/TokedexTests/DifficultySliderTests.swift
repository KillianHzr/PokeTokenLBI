import XCTest
@testable import Tokedex

/// The Settings difficulty: 5% to 10%, 10% the hardest and the default (Killian, 2026-12-09).
@MainActor
final class DifficultySliderTests: XCTestCase {
    private let suite = "tkdx-difficulty-\(UUID().uuidString)"
    private var defaults: UserDefaults!

    override func setUp() async throws { defaults = UserDefaults(suiteName: suite) }
    override func tearDown() async throws { defaults.removePersistentDomain(forName: suite) }

    private func store(eggUsage: Int = 0) throws -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "2026-12-09"
        st.eggUsage = eggUsage
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("difficulty-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return CompanionStore(fileURL: url, defaults: defaults)
    }

    func testTenPercentUnlessChosen() throws {
        XCTAssertEqual(try store().growthDifficulty, 0.1)
        defaults.set(0.07, forKey: CompanionStore.difficultyKey)
        let chosen = try store()
        XCTAssertEqual(chosen.growthDifficulty, 0.07)
        XCTAssertEqual(chosen.shopDifficulty, 0.1, "growth only: the Shop keeps the one difficulty")
        XCTAssertEqual(chosen.dungeonDifficulty, 0.1, "and the dungeons too")
    }

    func testTheChoiceStaysBetweenFiveAndTenPercent() throws {
        defaults.set(0.5, forKey: CompanionStore.difficultyKey)
        XCTAssertEqual(try store().growthDifficulty, 0.1)
        defaults.set(0.01, forKey: CompanionStore.difficultyKey)
        XCTAssertEqual(try store().growthDifficulty, 0.05)
    }

    func testChangingItKeepsTheEggsFractionAndIsSaved() throws {
        let s = try store(eggUsage: 250_000)   // half of the 500,000 the egg needs at 10%
        XCTAssertEqual(s.eggProgress, 0.5, accuracy: 0.001)
        s.setDifficulty(0.05)
        XCTAssertEqual(s.eggHatchThreshold, 250_000)
        XCTAssertEqual(s.eggProgress, 0.5, accuracy: 0.001)
        XCTAssertEqual(s.shopDifficulty, 0.1)
        XCTAssertEqual(defaults.double(forKey: CompanionStore.difficultyKey), 0.05)
        XCTAssertEqual(try store().growthDifficulty, 0.05, "the next launch reads it back")
    }

    func testAnOldSlidersValueIsStillReadOnceWithoutTouchingTheChoice() throws {
        defaults.set(0.07, forKey: CompanionStore.difficultyKey)
        defaults.set(0.2, forKey: "growthDifficulty")
        let s = try store(eggUsage: 500_000)   // half of the 1,000,000 an egg needed at 20%
        XCTAssertNil(defaults.object(forKey: "growthDifficulty"))
        XCTAssertEqual(s.growthDifficulty, 0.07)
        XCTAssertEqual(s.eggProgress, 0.5, accuracy: 0.01)
    }
}
