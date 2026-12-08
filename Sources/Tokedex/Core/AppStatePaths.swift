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
            _ = legacyBroughtOver
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Once per launch, before the save is first read: tried again in the same launch after a failure, it could put
    /// the old save under a game already loaded empty, which would then be written over it.
    private static let legacyBroughtOver: Void = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        migrateLegacyDirectory(into: support.appendingPathComponent("Tokedex"), support: support)
    }()

    /// One-time bring-over of the files from before the rename (2026-12-08), which lived in another folder. Copied,
    /// never moved: the old folder stays as a backup. A new folder may already hold a save (a launch of the renamed
    /// app that found none started a new game), so the two are compared on the tokens they lived through: a save that
    /// carried on from the old one has at least as many, so fewer means a game started over. The old save then takes
    /// its place, and the replaced one is kept beside it. Comparing file sizes missed a player who had played on since.
    /// The marker is written only when everything was copied: a failure is tried again at the next launch.
    static func migrateLegacyDirectory(into dir: URL, support: URL) {
        let fm = FileManager.default
        let marker = dir.appendingPathComponent(".migrated-from-poketokenbar")
        guard !fm.fileExists(atPath: marker.path) else { return }
        let legacy = support.appendingPathComponent(LegacyInstall.folderName)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try bringSaveOver(from: legacy, into: dir)
            // The logins typed in Settings, then the restore points: only those the new folder lacks.
            let files = (try? fm.contentsOfDirectory(atPath: legacy.path)) ?? []
            for name in files where name == "antigravity-token.json"
                || (name.hasPrefix("session-key") && name.hasSuffix(".json")) {
                try copyIfMissing(legacy.appendingPathComponent(name), to: dir.appendingPathComponent(name))
            }
            let snapshots = ".snapshots/companion-state.json"
            let from = legacy.appendingPathComponent(snapshots), to = dir.appendingPathComponent(snapshots)
            for name in (try? fm.contentsOfDirectory(atPath: from.path)) ?? [] {
                try fm.createDirectory(at: to, withIntermediateDirectories: true)
                try copyIfMissing(from.appendingPathComponent(name), to: to.appendingPathComponent(name))
            }
            try Data().write(to: marker)
        } catch {
            AppLog.write("rename: files not all brought over, tried again at the next launch: \(error)")
        }
    }

    private static func bringSaveOver(from legacy: URL, into dir: URL) throws {
        let fm = FileManager.default
        let name = "companion-state.json"
        let oldURL = legacy.appendingPathComponent(name), newURL = dir.appendingPathComponent(name)
        guard fm.fileExists(atPath: oldURL.path) else { return }
        let old = try Data(contentsOf: oldURL)
        guard let oldTokens = tokensLived(old) else { return }
        if fm.fileExists(atPath: newURL.path) {
            let new = try Data(contentsOf: newURL)
            guard oldTokens > tokensLived(new) ?? -1 else { return }
            try new.write(to: dir.appendingPathComponent("companion-state.replaced-by-old-save.json"), options: .atomic)
        }
        try old.write(to: newURL, options: .atomic)
        for extra in ["last-snapshot.json", "base-index.json"] {   // rebuilt by the app when missing
            if let data = try? Data(contentsOf: legacy.appendingPathComponent(extra)) {
                try? data.write(to: dir.appendingPathComponent(extra), options: .atomic)
            }
        }
        AppLog.write("rename: save brought over")
    }

    /// The tokens counted since the game began, nil when the file is not a save.
    private static func tokensLived(_ data: Data) -> Int? {
        struct Probe: Decodable { let usedSinceInstall: Int? }
        return (try? JSONDecoder().decode(Probe.self, from: data)).map { $0.usedSinceInstall ?? 0 }
    }

    private static func copyIfMissing(_ from: URL, to: URL) throws {
        guard !FileManager.default.fileExists(atPath: to.path) else { return }
        try FileManager.default.copyItem(at: from, to: to)
    }
}
