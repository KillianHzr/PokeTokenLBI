import AppKit
import Observation

/// Looks for a newer published release on GitHub (`releases/latest`, no account needed) and installs it when the
/// player says so: one press downloads it, checks it (`Installer`), puts it in place of this app, and the app comes
/// back new. Versions are compared by number. Every push to `main` publishes one (`.github/workflows/release.yml`).
@MainActor
@Observable
final class UpdateChecker {
    /// What Settings should say after a check. A skipped release is not "up to date", and a check that got no answer
    /// is neither.
    enum SettingsNotice: Equatable {
        case offer(String)
        case skipped(String)
        case current
        case checkFailed
    }

    /// Why the last update did not go through. The app that runs is left as it was in every case.
    enum Problem: Equatable {
        /// GitHub did not answer, or the download broke off.
        case unreachable
        /// What came was not the file GitHub told of, not Tokedex, not that version, or not signed.
        case damaged
        /// The app cannot be replaced where it is: move it to Applications.
        case cannotWrite
    }

    private(set) var available: Release?
    /// Newer release the player chose to skip. Hidden from the banner, still shown in Settings.
    private(set) var skipped: Release?
    private(set) var isUpdating = false
    /// The last update's failure ("error: ..."), shown until dismissed. Also read at launch from the update status
    /// file: the builds before releases quit the app before installing, and the app reopened after a failure knew
    /// nothing of it.
    private(set) var updateError: String?
    private(set) var updateProblem: Problem?
    /// The last check got no usable answer: Settings says so instead of "up to date".
    private(set) var lastCheckFailed = false

    let currentVersion: String
    @ObservationIgnored private let updateStatusURL: URL
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private let defaults: UserDefaults
    /// Nil where nothing may be asked (tests, `swift run`): checks do nothing.
    @ObservationIgnored private let feed: (any ReleaseFeed)?
    @ObservationIgnored private let app: URL
    @ObservationIgnored private let identifier: String
    /// The last thing before leaving for the new version: the app wires the reopen and the quit (`AppDelegate`).
    @ObservationIgnored var onReady: () -> Void = {}
    @ObservationIgnored private var lastChecked: Date?
    /// The last check that found nothing (offline, rate limited): the next waits `failedCheckInterval`, not the next
    /// popover opening. Unauthenticated, GitHub allows 60 calls an hour.
    @ObservationIgnored private var lastFailedCheck: Date?
    static let failedCheckInterval: TimeInterval = 600
    /// The check under way: a second one waits for its answer (the owner, 2026-11-18: "Vérifier" clicked while the
    /// popover's own check ran said up to date at once, the update found a moment later).
    @ObservationIgnored private var checkInFlight: Task<Void, Never>?

    static let skippedVersionKey = "skippedUpdateVersion"

    init(currentVersion: String? = nil, clock: @escaping () -> Date = Date.init, defaults: UserDefaults = .standard,
         updateStatusURL: URL = AppStatePaths.directory().appendingPathComponent("update-status"),
         feed: (any ReleaseFeed)? = UpdateChecker.liveFeed(),
         app: URL = Bundle.main.bundleURL, identifier: String = Bundle.main.bundleIdentifier ?? "") {
        self.currentVersion = currentVersion
            ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")
        self.clock = clock
        self.defaults = defaults
        self.updateStatusURL = updateStatusURL
        self.feed = feed
        self.app = app
        self.identifier = identifier
        updateError = Self.recentUpdateError(at: updateStatusURL, now: clock())
    }

    /// GitHub for the real app; a folder that plays it with `PTB_UPDATE_FEED`; nothing for `swift test` or a raw
    /// binary, which must not ask the network.
    nonisolated static func liveFeed() -> (any ReleaseFeed)? {
        if let folder = AppEnv.updateFeedFolder { return FolderFeed(folder: folder) }
        return AppEnv.isBundledApp ? WebFeed() : nil
    }

    /// The error the update left, if it was written within the last hour: an older one is no news.
    nonisolated static func recentUpdateError(at url: URL, now: Date) -> String? {
        guard let content = try? String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
              content.hasPrefix("error"),
              let written = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date,
              now.timeIntervalSince(written) < 3600 else { return nil }
        return content
    }

    /// Hides the failure, for this launch and the next ones.
    func dismissUpdateError() {
        updateError = nil
        updateProblem = nil
        writeStatus("dismissed")
    }

    var settingsNotice: SettingsNotice {
        if let available { return .offer(available.version) }
        if let skipped { return .skipped(skipped.version) }
        return lastCheckFailed ? .checkFailed : .current
    }

    /// Release Settings can install. A skip hides the banner; it does not throw the release away.
    var updateTarget: Release? { available ?? skipped }

    /// Asks for the latest release. A skipped version stays out of the banner (`available`), in Settings (`skipped`).
    func check(minInterval: TimeInterval = 1800) async {
        guard let feed else { return }
        if let running = checkInFlight { await running.value; return }
        if let last = lastChecked, clock().timeIntervalSince(last) < minInterval { return }
        if let failed = lastFailedCheck, clock().timeIntervalSince(failed) < min(minInterval, Self.failedCheckInterval) {
            return
        }
        let running = Task { await fetchAndConsider(feed) }
        checkInFlight = running
        await running.value
        checkInFlight = nil
    }

    /// Only an answer that reads as a release starts the cooldown: a failure, a tag that is not a plain version or an
    /// archive without its digest is a failed check, tried again ten minutes later.
    private func fetchAndConsider(_ feed: any ReleaseFeed) async {
        guard let data = try? await feed.latest(), let release = Release(data) else {
            lastFailedCheck = clock()
            lastCheckFailed = true
            return
        }
        lastChecked = clock()
        lastFailedCheck = nil
        lastCheckFailed = false
        consider(release)
    }

    /// Applies one release GitHub told of: offered when it is newer than this build, by version number.
    func consider(_ release: Release) {
        guard Release.isNewer(release.version, than: currentVersion) else {
            available = nil
            skipped = nil
            return
        }
        if release.version == defaults.string(forKey: Self.skippedVersionKey) {
            available = nil
            skipped = release
        } else {
            available = release
            skipped = nil
        }
    }

    /// Hide the banner for this version. Settings can still see it and install it.
    func skipCurrent() {
        guard let release = available else { return }
        defaults.set(release.version, forKey: Self.skippedVersionKey)
        skipped = release
        available = nil
    }

    /// Undo a skip so the banner can show the same release again.
    func showSkippedAgain() {
        defaults.removeObject(forKey: Self.skippedVersionKey)
        if let release = skipped {
            available = release
            skipped = nil
        }
    }

    /// One press: downloads, checks, puts in place, and leaves (`onReady`); the new version opens by itself.
    @discardableResult
    func applyUpdate() -> Task<Void, Never>? {
        guard let release = updateTarget, let feed, !isUpdating else { return nil }
        isUpdating = true
        updateError = nil
        updateProblem = nil
        return Task { await install(release, from: feed) }
    }

    /// The update itself. The app that runs is untouched until the new one passed every check, and comes back if the
    /// swap fails halfway.
    func install(_ release: Release, from feed: any ReleaseFeed) async {
        isUpdating = true
        writeStatus("running")
        let files = FileManager.default
        let folder = files.temporaryDirectory.appendingPathComponent("Tokedex-update-\(UUID().uuidString)", isDirectory: true)
        defer { try? files.removeItem(at: folder) }
        do {
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
            let archive = folder.appendingPathComponent(Release.archive)
            do { try await feed.download(release, to: archive) } catch {
                fail(.unreachable, "error: the download of \(release.version) failed (\(error.localizedDescription))")
                return
            }
            let app = app, identifier = identifier
            try await Task.detached(priority: .userInitiated) {
                try Installer.swap(Installer.unpack(archive, release, identifier: identifier, in: folder), into: app)
            }.value
            writeStatus("success")
            AppLog.write("update: \(release.version) installed in place of \(currentVersion)")
            onReady()
        } catch Installer.Failure.cannotWrite {
            fail(.cannotWrite, "error: \(app.deletingLastPathComponent().path) cannot be written to")
        } catch {
            fail(.damaged, "error: the download of \(release.version) was refused (\(error))")
        }
    }

    private func fail(_ problem: Problem, _ message: String) {
        AppLog.write("update: \(message)")
        writeStatus(message)
        updateProblem = problem
        updateError = message
        isUpdating = false
    }

    private func writeStatus(_ status: String) {
        try? status.write(to: updateStatusURL, atomically: true, encoding: .utf8)
    }
}
