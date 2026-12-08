import XCTest
@testable import Tokedex

/// The rename of 2026-12-08 moved the save to another folder. No player must lose progress, whatever the renamed app
/// already wrote there.
final class AppStatePathsTests: XCTestCase {
    private let fm = FileManager.default
    private var support: URL!
    private var old: URL { support.appendingPathComponent("PokeTokenBar") }
    private var new: URL { support.appendingPathComponent("Tokedex") }
    private var marker: URL { new.appendingPathComponent(".migrated-from-poketokenbar") }

    override func setUpWithError() throws {
        support = fm.temporaryDirectory.appendingPathComponent("tkdx-\(UUID().uuidString)")
        try fm.createDirectory(at: support, withIntermediateDirectories: true)
    }

    override func tearDown() { try? fm.removeItem(at: support) }

    private func write(_ text: String, _ path: String, in dir: URL) throws {
        let url = dir.appendingPathComponent(path)
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    private func writeSave(tokens: Int, in dir: URL) throws {
        var state = CompanionState()
        state.usedSinceInstall = tokens
        let text = String(decoding: try JSONEncoder().encode(state), as: UTF8.self)
        try write(text, "companion-state.json", in: dir)
    }

    private func tokens(_ dir: URL, _ name: String = "companion-state.json") throws -> Int {
        try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: dir.appendingPathComponent(name)))
            .usedSinceInstall
    }

    private func migrate() { AppStatePaths.migrateLegacyDirectory(into: new, support: support) }

    func testTheOldSaveIsBroughtOverAndTheOldFolderKept() throws {
        try writeSave(tokens: 45_000, in: old)
        migrate()
        XCTAssertEqual(try tokens(new), 45_000)
        XCTAssertEqual(try tokens(old), 45_000, "copied, not moved")
        XCTAssertTrue(fm.fileExists(atPath: marker.path))
    }

    /// The renamed app was launched before and started a new game, played since: the file's size says nothing.
    func testAGameStartedOverGivesWayToTheOldSaveAndIsKeptBeside() throws {
        try writeSave(tokens: 45_000, in: old)
        try writeSave(tokens: 900, in: new)
        migrate()
        XCTAssertEqual(try tokens(new), 45_000)
        XCTAssertEqual(try tokens(new, "companion-state.replaced-by-old-save.json"), 900)
    }

    /// The old save put back by hand, then played on.
    func testASaveThatCarriedOnIsNeverReplaced() throws {
        try writeSave(tokens: 45_000, in: old)
        for played in [45_000, 45_001] {
            try? fm.removeItem(at: marker)
            try writeSave(tokens: played, in: new)
            migrate()
            XCTAssertEqual(try tokens(new), played)
        }
        XCTAssertFalse(fm.fileExists(atPath: new.appendingPathComponent("companion-state.replaced-by-old-save.json").path))
    }

    func testItRunsOnce() throws {
        try writeSave(tokens: 45_000, in: old)
        migrate()
        try writeSave(tokens: 3, in: new)   // an older save imported on purpose
        migrate()
        XCTAssertEqual(try tokens(new), 3)
    }

    /// A copy that fails leaves no marker: the next launch tries again.
    func testAFailureIsTriedAgain() throws {
        try writeSave(tokens: 45_000, in: old)
        try fm.createDirectory(at: new, withIntermediateDirectories: true)
        try fm.setAttributes([.posixPermissions: 0o500], ofItemAtPath: new.path)
        migrate()
        XCTAssertFalse(fm.fileExists(atPath: marker.path))
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: new.path)
        migrate()
        XCTAssertEqual(try tokens(new), 45_000)
    }

    func testTheLoginsAndTheRestorePointsComeToo() throws {
        try writeSave(tokens: 45_000, in: old)
        try write("old", "session-key.json", in: old)
        try write("old", "session-key-152146ba.json", in: old)
        try write("new", "session-key.json", in: new)
        try write("point", ".snapshots/companion-state.json/companion-snapshot-2026-12-07-102135.json", in: old)
        migrate()
        func text(_ path: String) throws -> String {
            try String(contentsOf: new.appendingPathComponent(path), encoding: .utf8)
        }
        XCTAssertEqual(try text("session-key-152146ba.json"), "old")
        XCTAssertEqual(try text("session-key.json"), "new", "a login typed since stays")
        XCTAssertEqual(try text(".snapshots/companion-state.json/companion-snapshot-2026-12-07-102135.json"), "point")
    }

    func testNothingOldJustWritesTheMarker() {
        migrate()
        XCTAssertFalse(fm.fileExists(atPath: new.appendingPathComponent("companion-state.json").path))
        XCTAssertTrue(fm.fileExists(atPath: marker.path))
    }
}
