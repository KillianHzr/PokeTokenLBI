import XCTest
@testable import Tokedex

/// The rename of 2026-12-08 (PokeTokenBar -> Tokedex) moved the save. No player must lose progress, even when a sprite
/// cache or a stray launch created the new folder (with a fresh empty save) before the migration ran.
final class AppStatePathsTests: XCTestCase {
    private let fm = FileManager.default

    private func makeSupport() throws -> URL {
        let support = fm.temporaryDirectory.appendingPathComponent("tkdx-\(UUID().uuidString)")
        try fm.createDirectory(at: support, withIntermediateDirectories: true)
        return support
    }

    private func writeSave(_ dir: URL, _ content: String) throws {
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data(content.utf8).write(to: dir.appendingPathComponent("companion-state.json"))
    }

    private func save(_ dir: URL) throws -> String {
        try String(contentsOf: dir.appendingPathComponent("companion-state.json"), encoding: .utf8)
    }

    /// New folder absent, old save present: the save is brought over, and the old folder is kept as a backup.
    func testTheOldSaveIsBroughtOverWhenTheNewFolderIsEmpty() throws {
        let support = try makeSupport(); defer { try? fm.removeItem(at: support) }
        try writeSave(support.appendingPathComponent("PokeTokenBar"), String(repeating: "x", count: 500_000))
        let dir = support.appendingPathComponent("Tokedex")

        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertEqual(try save(dir).count, 500_000, "the real save is in the new folder")
        XCTAssertTrue(fm.fileExists(atPath: support.appendingPathComponent("PokeTokenBar/companion-state.json").path),
                      "the old folder is kept as a backup, not moved")
    }

    /// The bug that reset Killian's save: a fresh empty save already sits in the new folder (a sprite cache or stray
    /// launch made it). The real old save still wins.
    func testAFreshEmptySaveInTheNewFolderIsReplacedByTheRealOldOne() throws {
        let support = try makeSupport(); defer { try? fm.removeItem(at: support) }
        try writeSave(support.appendingPathComponent("PokeTokenBar"), String(repeating: "x", count: 500_000))
        let dir = support.appendingPathComponent("Tokedex")
        try writeSave(dir, "{}")   // ~a few bytes, like a fresh empty state

        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertEqual(try save(dir).count, 500_000, "the empty save is overwritten by the real one")
    }

    /// A real Tokedex save (far larger than empty) is never overwritten, even without a marker yet.
    func testARealNewSaveIsNeverOverwritten() throws {
        let support = try makeSupport(); defer { try? fm.removeItem(at: support) }
        try writeSave(support.appendingPathComponent("PokeTokenBar"), String(repeating: "o", count: 400_000))
        let dir = support.appendingPathComponent("Tokedex")
        try writeSave(dir, String(repeating: "n", count: 300_000))   // real, > 20 KB

        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertEqual(try save(dir).count, 300_000, "the player's Tokedex save is kept")
        XCTAssertEqual(try save(dir).first, "n")
    }

    /// Runs once: the marker stops a later run from touching a real save (e.g., after the player kept playing).
    func testTheMarkerStopsASecondMigration() throws {
        let support = try makeSupport(); defer { try? fm.removeItem(at: support) }
        try writeSave(support.appendingPathComponent("PokeTokenBar"), String(repeating: "x", count: 500_000))
        let dir = support.appendingPathComponent("Tokedex")

        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)   // brings the old save over, writes the marker
        try writeSave(dir, "{}")   // the player somehow shrinks it; a second run must not clobber it
        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertEqual(try save(dir), "{}", "the marker kept the second run from overwriting")
    }

    /// Nothing old to migrate: no crash, the marker is written so it never retries.
    func testNoLegacySaveJustWritesTheMarker() throws {
        let support = try makeSupport(); defer { try? fm.removeItem(at: support) }
        let dir = support.appendingPathComponent("Tokedex")
        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)
        XCTAssertFalse(fm.fileExists(atPath: dir.appendingPathComponent("companion-state.json").path))
        XCTAssertTrue(fm.fileExists(atPath: dir.appendingPathComponent(".migrated-from-poketokenbar").path))
    }
}
