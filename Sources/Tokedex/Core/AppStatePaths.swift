import Foundation

/// Application Support state directory for Tokedex files.
/// `PTB_STATE_DIR` overrides the default for development/QA isolation.
enum AppStatePaths {
    static func directory() -> URL {
        let override = (ProcessInfo.processInfo.environment["PTB_STATE_DIR"] ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let dir: URL
        if !override.isEmpty {
            dir = URL(fileURLWithPath: override, isDirectory: true)
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            dir = support.appendingPathComponent("Tokedex")
            migrateLegacyDirectory(into: dir, support: support)
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// One-time move of the save folder from before the rename (2026-12-08): the app used to store its state in
    /// `Application Support/PokeTokenBar`. On the first launch of the renamed app, if the new folder is not there yet
    /// and the old one is, move it so no player loses their progress. The old name is referenced here only, for this
    /// migration.
    static func migrateLegacyDirectory(into dir: URL, support: URL) {
        let fm = FileManager.default
        let legacy = support.appendingPathComponent("PokeTokenBar")
        guard !fm.fileExists(atPath: dir.path), fm.fileExists(atPath: legacy.path) else { return }
        try? fm.moveItem(at: legacy, to: dir)
    }
}
