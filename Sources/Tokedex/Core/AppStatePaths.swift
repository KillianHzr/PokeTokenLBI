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

    /// One-time bring-over of the save from before the rename (2026-12-08): the app used to store its state in
    /// `Application Support/PokeTokenBar`. A plain "move the folder if the new one is absent" was not enough — a sprite
    /// cache (or a stray early launch that wrote a fresh empty save) can create the new folder first, so the move was
    /// skipped and the player saw a reset while their real save sat in the old folder. Instead, once per machine (a
    /// marker guards it), copy the save over — never move, so the old folder stays as a backup — but only when the new
    /// folder has no real save yet: a fresh/empty state is a few KB, any real save is far larger, so 20 KB separates
    /// them cleanly and a real Tokedex save is never overwritten. The old name is referenced here only, for this.
    static func migrateLegacyDirectory(into dir: URL, support: URL) {
        let fm = FileManager.default
        let marker = dir.appendingPathComponent(".migrated-from-poketokenbar")
        guard !fm.fileExists(atPath: marker.path) else { return }
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { fm.createFile(atPath: marker.path, contents: Data()) }

        let legacy = support.appendingPathComponent("PokeTokenBar")
        let legacySave = legacy.appendingPathComponent("companion-state.json")
        guard fm.fileExists(atPath: legacySave.path) else { return }
        guard fileSize(dir.appendingPathComponent("companion-state.json"), fm) < 20_000 else { return }

        for name in ["companion-state.json", "last-snapshot.json", "base-index.json"] {
            let src = legacy.appendingPathComponent(name)
            guard fm.fileExists(atPath: src.path) else { continue }
            let dst = dir.appendingPathComponent(name)
            try? fm.removeItem(at: dst)
            try? fm.copyItem(at: src, to: dst)
        }
    }

    private static func fileSize(_ url: URL, _ fm: FileManager) -> Int {
        ((try? fm.attributesOfItem(atPath: url.path))?[.size] as? Int) ?? 0
    }
}
