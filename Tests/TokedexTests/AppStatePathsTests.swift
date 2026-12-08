import XCTest
@testable import Tokedex

/// The rename of 2026-12-08 (PokeTokenBar -> Tokedex) moved the save folder. No player must lose progress.
final class AppStatePathsTests: XCTestCase {
    private func makeSupport() throws -> URL {
        let support = FileManager.default.temporaryDirectory.appendingPathComponent("tkdx-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        return support
    }

    /// The old folder is moved to the new name, with its contents, when the new one is not there yet.
    func testTheOldSaveFolderIsMovedToTheNewName() throws {
        let fm = FileManager.default
        let support = try makeSupport()
        defer { try? fm.removeItem(at: support) }
        let legacy = support.appendingPathComponent("PokeTokenBar")
        try fm.createDirectory(at: legacy, withIntermediateDirectories: true)
        try Data("save".utf8).write(to: legacy.appendingPathComponent("state.json"))

        let dir = support.appendingPathComponent("Tokedex")
        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertTrue(fm.fileExists(atPath: dir.appendingPathComponent("state.json").path), "the save moved over")
        XCTAssertFalse(fm.fileExists(atPath: legacy.path), "the old folder is gone")
    }

    /// A player already on the new name keeps their folder: the old one is never moved over it.
    func testAnExistingNewFolderIsNeverClobbered() throws {
        let fm = FileManager.default
        let support = try makeSupport()
        defer { try? fm.removeItem(at: support) }
        let legacy = support.appendingPathComponent("PokeTokenBar")
        try fm.createDirectory(at: legacy, withIntermediateDirectories: true)
        try Data("old".utf8).write(to: legacy.appendingPathComponent("state.json"))
        let dir = support.appendingPathComponent("Tokedex")
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("current".utf8).write(to: dir.appendingPathComponent("state.json"))

        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)

        XCTAssertEqual(try String(contentsOf: dir.appendingPathComponent("state.json"), encoding: .utf8), "current",
                       "the current save is untouched")
        XCTAssertTrue(fm.fileExists(atPath: legacy.path), "the old folder is left as is")
    }

    /// Nothing to migrate: no crash, no new folder conjured.
    func testNoLegacyFolderDoesNothing() throws {
        let support = try makeSupport()
        defer { try? FileManager.default.removeItem(at: support) }
        let dir = support.appendingPathComponent("Tokedex")
        AppStatePaths.migrateLegacyDirectory(into: dir, support: support)
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.path))
    }
}
