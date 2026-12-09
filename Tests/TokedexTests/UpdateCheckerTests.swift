import XCTest
@testable import Tokedex

/// A feed whose answers the test decides, one at a time, and can hold until it says so.
@MainActor
private final class ScriptedFeed: ReleaseFeed {
    var answers: [Data?]
    private(set) var fetches = 0
    var holdsNextAnswer = false
    private(set) var held: CheckedContinuation<Void, Never>?

    init(_ answers: [Data?]) { self.answers = answers }

    func latest() async throws -> Data {
        fetches += 1
        if holdsNextAnswer {
            holdsNextAnswer = false
            await withCheckedContinuation { held = $0 }
        }
        let answer = answers.isEmpty ? nil : answers.removeFirst()
        guard let answer else { throw URLError(.notConnectedToInternet) }
        return answer
    }

    func release() { held?.resume() }

    func download(_ release: Release, to file: URL) async throws { throw URLError(.notConnectedToInternet) }
}

@MainActor
final class UpdateCheckerTests: XCTestCase {
    private let files = FileManager.default
    private let identifier = "io.github.killianhzr.tokedex"
    nonisolated(unsafe) private var root = URL(fileURLWithPath: "/")

    override func setUp() async throws {
        root = files.temporaryDirectory.appendingPathComponent("ptb-update-\(UUID().uuidString)", isDirectory: true)
        try files.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.appendingPathComponent("apps").path)
        try? files.removeItem(at: root)
    }

    private func isolatedDefaults() -> UserDefaults {
        let suite = "UpdateCheckerTests.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }
        return UserDefaults(suiteName: suite)!
    }

    private func checker(_ version: String = "2.5.6", feed: (any ReleaseFeed)?, app: URL? = nil,
                         clock: @escaping () -> Date = Date.init, defaults: UserDefaults? = nil) -> UpdateChecker {
        UpdateChecker(currentVersion: version, clock: clock, defaults: defaults ?? isolatedDefaults(),
                      updateStatusURL: root.appendingPathComponent("update-status"), feed: feed,
                      app: app ?? root.appendingPathComponent("apps/Tokedex.app"), identifier: identifier)
    }

    // MARK: For real (asks GitHub, read only)

    /// The latest release reads as one, and what it holds passes every check the update makes. Asked for by hand:
    /// `PTB_LIVE_RELEASE=1 swift test --filter testTheLatestReleaseOnGitHubIsInstallable`.
    func testTheLatestReleaseOnGitHubIsInstallable() async throws {
        guard ProcessInfo.processInfo.environment["PTB_LIVE_RELEASE"] == "1" else { throw XCTSkip("asks GitHub") }
        let data = try await WebFeed().latest()
        let release = try XCTUnwrap(Release(data), String(decoding: data, as: UTF8.self))
        let archive = root.appendingPathComponent(Release.archive)
        try await WebFeed().download(release, to: archive)
        let app = try Installer.unpack(archive, release, identifier: identifier, in: root)
        let signature = try Self.output("/usr/bin/codesign", ["-d", "-r-", app.path])
        XCTAssertTrue(signature.contains("certificate leaf"), "signed with the release certificate, not ad hoc: \(signature)")
        print("latest:", release.version)
    }

    /// An older Tokedex someone has, updated over the web without any account, the way the button does it. Asked for
    /// by hand: `PTB_LIVE_UPDATE=<an older Tokedex.app> swift test --filter testAnOlderAppBecomesTheLatest`.
    func testAnOlderAppBecomesTheLatest() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_LIVE_UPDATE"] else { throw XCTSkip("asks GitHub") }
        // A copy of it: the one given stays as it is.
        try files.createDirectory(at: root.appendingPathComponent("apps"), withIntermediateDirectories: true)
        let app = root.appendingPathComponent("apps/Tokedex.app")
        try files.copyItem(at: URL(fileURLWithPath: path), to: app)
        let before = try version(of: app), updater = checker(before, feed: WebFeed(), app: app)
        var isReady = false
        updater.onReady = { isReady = true }
        await updater.check(minInterval: 0)
        let release = try XCTUnwrap(updater.available, "\(updater.settingsNotice)")
        await updater.applyUpdate()?.value
        XCTAssertTrue(isReady, updater.updateError ?? "")
        XCTAssertEqual(try version(of: app), release.version)
        try Installer.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        print("updated:", before, "to", release.version)
    }

    // MARK: Told by GitHub

    private func answer(_ tag: String, digest: String?, name: String = Release.archive, url: String? = nil) -> Data {
        let asset: [String: Any] = [
            "name": name, "label": NSNull(), "digest": digest.map { "sha256:" + $0 } ?? NSNull(),
            "browser_download_url": url ?? "https://github.com/KillianHzr/Tokedex/releases/download/\(tag)/\(name)",
        ]
        return try! JSONSerialization.data(withJSONObject: ["tag_name": tag, "body": NSNull(), "assets": [asset]])
    }

    func testAReleaseIsRead() throws {
        let digest = String(repeating: "ab", count: 32)
        let release = try XCTUnwrap(Release(answer("v2.5.7", digest: digest.uppercased())))
        XCTAssertEqual(release.version, "2.5.7")
        XCTAssertEqual(release.digest, digest)
        XCTAssertEqual(release.url.absoluteString, "https://github.com/KillianHzr/Tokedex/releases/download/v2.5.7/Tokedex.zip")
        XCTAssertNil(Release(answer("v2.5.7", digest: nil)), "nothing to check it with")
        XCTAssertNil(Release(answer("v2.5.7", digest: "abc")), "not a SHA-256")
        XCTAssertNil(Release(answer("v2.5.7", digest: digest, name: "Source.zip")), "nothing to install")
        XCTAssertNil(Release(answer("v2.5.7", digest: digest, url: "http://evil.example/Tokedex.zip")), "not on github.com")
        XCTAssertNil(Release(answer("v2.6.0-beta.1", digest: digest)), "a prerelease is not a version")
        XCTAssertNil(Release(Data("{\"message\": \"Not Found\"}".utf8)))
    }

    func testVersionsAreCompared() {
        for (one, other) in [("2.10.0", "2.9.9"), ("3.0", "2.99.99"), ("2.6.1", "2.6"), ("10.0.0", "9.0.0"),
                             ("2.0.10", "2.0.9"), ("2.5.7", "2.5.6"), ("2.1.0", "2.0.9")] {
            XCTAssertTrue(Release.isNewer(one, than: other), "\(one) \(other)")
            XCTAssertFalse(Release.isNewer(other, than: one), "\(other) \(one)")
        }
        XCTAssertFalse(Release.isNewer("2.6", than: "2.6.0"))
        XCTAssertFalse(Release.isNewer("2.5.6", than: "2.5.6"))
        XCTAssertFalse(Release.isNewer("3.0.0", than: "dev"), "a build run from the sources stays what it is")
        XCTAssertFalse(Release.isNewer("nightly", than: "2.6.0"))
        XCTAssertFalse(Release.isNewer("", than: "2.6.0"))
    }

    func testOnlyAPlainTagIsAVersion() {
        XCTAssertEqual(Release.version(fromTag: "v2.5.5"), "2.5.5")
        XCTAssertEqual(Release.version(fromTag: "2.5.10"), "2.5.10")
        XCTAssertEqual(Release.version(fromTag: " V2.05.10\n"), "2.5.10", "trimmed, prefix and leading zeros dropped")
        for bad in ["", "latest", "v", "v2.5", "2.5.5.1", "v2..5", "2.5.x", "release-2.5.5", "v 2.5.5", "v2.6.0-beta.1",
                    "2.6.0-rc1", "v2.6.0+build.5", "v-2.6.0", "v1234567890.0.0", "v٢.٥.٥"] {
            XCTAssertNil(Release.version(fromTag: bad), bad.debugDescription)
        }
    }

    // MARK: Checking

    /// The builds made before releases all say 2.5.6 (`build-app.sh`): the first release is newer, and offered. A build
    /// run from the sources without a version is offered nothing.
    func testABuildFromBeforeReleasesIsOfferedTheFirstOne() async {
        let digest = String(repeating: "0", count: 64)
        let old = checker("2.5.6", feed: ScriptedFeed([answer("v2.5.7", digest: digest)]))
        await old.check(minInterval: 0)
        XCTAssertEqual(old.available?.version, "2.5.7")
        XCTAssertEqual(old.settingsNotice, .offer("2.5.7"))
        let source = checker("dev", feed: ScriptedFeed([answer("v2.5.7", digest: digest)]))
        await source.check(minInterval: 0)
        XCTAssertNil(source.available)
        XCTAssertEqual(source.settingsNotice, .current)
        let nowhere = checker("2.5.6", feed: nil)
        await nowhere.check(minInterval: 0)
        XCTAssertNil(nowhere.available, "no feed, no question: tests and raw binaries ask nothing")
    }

    /// A failed lookup must not start the 30-minute cooldown, but neither is it retried at every popover opening:
    /// unauthenticated, GitHub allows 60 calls an hour. It is retried ten minutes later, and Settings says it failed.
    func testFailedCheckWaitsTenMinutesNotThirty() async {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        let feed = ScriptedFeed([nil, nil, nil])
        let updater = checker("2.5.3", feed: feed, clock: { now })
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 1)
        XCTAssertNil(updater.available)
        XCTAssertEqual(updater.settingsNotice, .checkFailed, "not up to date: nobody answered")
        now = now.addingTimeInterval(5)
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 1, "not again at the next opening")
        now = now.addingTimeInterval(UpdateChecker.failedCheckInterval)
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 2, "ten minutes on, well before the half-hour cooldown")
        await updater.check(minInterval: 0)
        XCTAssertEqual(feed.fetches, 3, "asked for in Settings, at once")
    }

    func testSuccessfulCheckStartsTheCooldownAndAppliesTheRelease() async {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        let digest = String(repeating: "1", count: 64)
        let feed = ScriptedFeed([answer("v2.5.5", digest: digest), answer("v2.5.5", digest: digest)])
        let updater = checker("2.5.3", feed: feed, clock: { now })
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 1)
        XCTAssertEqual(updater.available?.version, "2.5.5")
        now = now.addingTimeInterval(60)
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 1, "a successful check honours minInterval")
        now = now.addingTimeInterval(1_800)
        await updater.check(minInterval: 1_800)
        XCTAssertEqual(feed.fetches, 2, "after the cooldown the next check fetches again")
    }

    /// An answer that does not read as a release (a bad tag, a prerelease, a download elsewhere than github.com) is a
    /// failed check: nothing is applied, and ten minutes later a valid release applies at once.
    func testAnAnswerThatIsNotAReleaseIsAFailedCheck() async {
        let digest = String(repeating: "2", count: 64)
        let bad = [answer("latest", digest: digest), answer("v2.6.0-beta.1", digest: digest), answer("v2.5", digest: digest),
                   answer("v2.5.5", digest: digest, url: "http://evil.example/Tokedex.zip"), Data("[]".utf8)]
        for data in bad {
            var now = Date(timeIntervalSince1970: 1_700_000_000)
            let feed = ScriptedFeed([data, answer("v2.5.5", digest: digest)])
            let updater = checker("2.5.3", feed: feed, clock: { now })
            await updater.check(minInterval: 1_800)
            XCTAssertNil(updater.available)
            XCTAssertEqual(updater.settingsNotice, .checkFailed)
            now = now.addingTimeInterval(UpdateChecker.failedCheckInterval)
            await updater.check(minInterval: 1_800)
            XCTAssertEqual(feed.fetches, 2, "it did not start the cooldown")
            XCTAssertEqual(updater.available?.version, "2.5.5")
        }
    }

    /// With no early stamp, overlapping popover opens would each ask GitHub: one fetch at a time, and a check clicked
    /// while another runs reads its answer (the owner, 2026-11-18: "Vérifier" said up to date at once).
    func testOverlappingChecksShareOneFetch() async {
        let feed = ScriptedFeed([answer("v2.5.7", digest: String(repeating: "3", count: 64))])
        feed.holdsNextAnswer = true
        let updater = checker("2.5.6", feed: feed)
        let popover = Task { await updater.check() }
        while feed.held == nil { await Task.yield() }
        let click = Task { () -> Release? in
            await updater.check(minInterval: 0)
            return updater.available
        }
        for _ in 0..<5 { await Task.yield() }
        XCTAssertEqual(feed.fetches, 1, "a check while one is in flight does not fetch")
        feed.release()
        let seen = await click.value
        await popover.value
        XCTAssertEqual(seen?.version, "2.5.7", "the click reads the answer of the check under way")
        XCTAssertEqual(feed.fetches, 1)
    }

    /// "Skip this version" hides the banner, but Settings still knows the release exists and can install it; a newer
    /// one comes back to the banner.
    func testSkippedReleaseStaysVisibleAndANewerOneReturnsToTheBanner() throws {
        let defaults = isolatedDefaults(), updater = checker("2.5.3", feed: nil, defaults: defaults)
        let digest = String(repeating: "4", count: 64)
        func release(_ version: String) throws -> Release { try XCTUnwrap(Release(answer("v" + version, digest: digest))) }

        updater.consider(try release("2.5.4"))
        XCTAssertEqual(updater.settingsNotice, .offer("2.5.4"))
        updater.skipCurrent()
        XCTAssertNil(updater.available, "the popover banner stays hidden")
        XCTAssertEqual(updater.settingsNotice, .skipped("2.5.4"))
        XCTAssertEqual(defaults.string(forKey: UpdateChecker.skippedVersionKey), "2.5.4")
        XCTAssertEqual(updater.updateTarget?.version, "2.5.4", "Settings can still install a skipped release")

        updater.consider(try release("2.5.4"))
        XCTAssertEqual(updater.settingsNotice, .skipped("2.5.4"), "a skipped version is not the latest installed")
        updater.consider(try release("2.5.5"))
        XCTAssertEqual(updater.settingsNotice, .offer("2.5.5"))
        updater.consider(try release("2.5.3"))
        XCTAssertEqual(updater.settingsNotice, .current, "the installed release is the latest")

        updater.consider(try release("2.5.5"))
        updater.skipCurrent()
        updater.showSkippedAgain()
        XCTAssertEqual(updater.available?.version, "2.5.5")
        XCTAssertNil(defaults.string(forKey: UpdateChecker.skippedVersionKey))
    }

    // MARK: Installed

    private func version(of app: URL) throws -> String {
        let info = try PropertyListSerialization.propertyList(
            from: Data(contentsOf: app.appendingPathComponent("Contents/Info.plist")), format: nil) as? [String: Any]
        return try XCTUnwrap(info?["CFBundleShortVersionString"] as? String)
    }

    private func word(_ app: URL) -> String? {
        try? String(contentsOf: app.appendingPathComponent("Contents/Resources/word.txt"), encoding: .utf8)
    }

    private func feedFolder(_ version: String, claims: String? = nil, identifier: String? = nil,
                            spoil: ((URL) throws -> Void)? = nil, digest: String? = nil) throws -> URL {
        try ReleaseFixture.feedFolder(in: root, version, claims: claims, identifier: identifier, spoil: spoil, digest: digest)
    }

    private func installed() throws -> URL {
        let apps = root.appendingPathComponent("apps")
        try? files.removeItem(at: apps)
        try files.createDirectory(at: apps, withIntermediateDirectories: true)
        return try ReleaseFixture.app("2.5.6", "old", in: apps)
    }

    func testOnePressInstallsTheNewVersion() async throws {
        let place = try installed()
        let updater = checker("2.5.6", feed: FolderFeed(folder: try feedFolder("2.5.7")), app: place)
        var left = 0
        updater.onReady = { left += 1 }
        await updater.check()
        XCTAssertEqual(updater.available?.version, "2.5.7")
        XCTAssertEqual(word(place), "old", "nothing happens before the player says so")
        let pressed = updater.applyUpdate()
        XCTAssertTrue(updater.isUpdating, "the menu bar shows it at once")
        XCTAssertNil(updater.applyUpdate(), "a second press while it runs does nothing")
        await pressed?.value
        XCTAssertEqual(left, 1)
        XCTAssertEqual(word(place), "new")
        XCTAssertEqual(try version(of: place), "2.5.7")
        XCTAssertEqual(try files.contentsOfDirectory(atPath: place.deletingLastPathComponent().path), ["Tokedex.app"],
                       "nothing left behind")
        XCTAssertEqual(try String(contentsOf: root.appendingPathComponent("update-status"), encoding: .utf8), "success")
        try Installer.run("/usr/bin/codesign", ["--verify", "--strict", place.path])
    }

    func testTheLatestVersionHasNothingToInstall() async throws {
        for version in ["2.5.7", "2.5.8"] {
            let updater = checker(version, feed: FolderFeed(folder: try feedFolder("2.5.7")), app: try installed())
            await updater.check()
            XCTAssertEqual(updater.settingsNotice, .current)
            XCTAssertNil(updater.applyUpdate())
            XCTAssertFalse(updater.isUpdating)
        }
    }

    /// Whatever is wrong with what comes, the app that runs is left as it was, and the failure is shown.
    func testABadUpdateChangesNothing() async throws {
        for (name, folder) in try ReleaseFixture.badFeeds(in: root) {
            let place = try installed(), updater = checker("2.5.6", feed: FolderFeed(folder: folder), app: place)
            updater.onReady = { XCTFail(name) }
            await updater.check()
            await updater.applyUpdate()?.value
            XCTAssertEqual(updater.updateProblem, .damaged, name)
            XCTAssertFalse(updater.isUpdating, name)
            XCTAssertEqual(word(place), "old", name)
            XCTAssertTrue(updater.updateError?.hasPrefix("error: ") == true, name)
        }
        // Nothing to download: told, and the same press tries again.
        let place = try installed(), missing = try feedFolder("2.5.7")
        let updater = checker("2.5.6", feed: FolderFeed(folder: missing), app: place)
        await updater.check()
        try files.removeItem(at: missing.appendingPathComponent(Release.archive))
        await updater.applyUpdate()?.value
        XCTAssertEqual(updater.updateProblem, .unreachable)
        XCTAssertEqual(word(place), "old")
    }

    /// Where the app cannot be replaced (an app opened from Downloads runs from a read-only copy), it says so, changes
    /// nothing, and the same press works once it can.
    func testAnAppThatCannotBeReplacedSaysToMoveIt() async throws {
        let place = try installed(), apps = place.deletingLastPathComponent()
        let updater = checker("2.5.6", feed: FolderFeed(folder: try feedFolder("2.5.7")), app: place)
        var left = 0
        updater.onReady = { left += 1 }
        try files.setAttributes([.posixPermissions: 0o555], ofItemAtPath: apps.path)
        await updater.check()
        await updater.applyUpdate()?.value
        XCTAssertEqual(updater.updateProblem, .cannotWrite)
        XCTAssertEqual(word(place), "old")
        XCTAssertEqual(left, 0)
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: apps.path)
        await updater.applyUpdate()?.value
        XCTAssertEqual(word(place), "new")
        XCTAssertEqual(left, 1)
        XCTAssertNil(updater.updateProblem)
    }

    /// The builds before releases quit the app before installing: the app reopened after a failure reads the error
    /// the update left, if it is recent. "success", an old error or a dismissed one show nothing. A failure of this
    /// update is written there too.
    func testAFailedUpdateIsShownAfterTheAppReopens() async throws {
        let status = root.appendingPathComponent("update-status")
        let now = Date()
        func reopened() -> UpdateChecker { checker(feed: nil, clock: { now }) }
        try "error: build failed".write(to: status, atomically: true, encoding: .utf8)
        let failed = reopened()
        XCTAssertEqual(failed.updateError, "error: build failed")
        failed.dismissUpdateError()
        XCTAssertNil(failed.updateError)
        XCTAssertNil(reopened().updateError, "dismissed")

        try "error: install failed".write(to: status, atomically: true, encoding: .utf8)
        try files.setAttributes([.modificationDate: now.addingTimeInterval(-7_200)], ofItemAtPath: status.path)
        XCTAssertNil(reopened().updateError, "two hours old")
        try "success".write(to: status, atomically: true, encoding: .utf8)
        XCTAssertNil(reopened().updateError)

        let place = try installed()
        let updater = checker("2.5.6", feed: FolderFeed(folder: try feedFolder("2.5.7", identifier: "somebody.else")),
                              app: place, clock: { now })
        await updater.check()
        await updater.applyUpdate()?.value
        XCTAssertNotNil(updater.updateError)
        XCTAssertEqual(reopened().updateError, updater.updateError, "the failure outlives a relaunch within the hour")
    }

    func testIsUpdatingState() {
        let updater = checker(feed: nil)
        XCTAssertFalse(updater.isUpdating)
        XCTAssertNil(updater.updateError)
        XCTAssertNil(updater.applyUpdate(), "nothing to install")
    }

    // MARK: Notes

    /// A release's notes are the What's New entries the previous release did not have: English first, then every other
    /// language they are written in. Nothing new is said in one English line.
    func testTheNotesHoldTheNewEntriesInEveryLanguage() throws {
        let entries = Changelog.entries
        let newest = try XCTUnwrap(entries.first)
        let notes = Release.notes(excluding: Changelog.ids.subtracting([newest.id]))
        XCTAssertTrue(notes.hasPrefix("### English\n- " + newest.text(L(.en)) + "\n"))
        for language in AppLanguage.allCases {
            XCTAssertTrue(notes.contains("### \(language.label)\n- " + newest.text(L(language))), language.label)
        }
        XCTAssertFalse(notes.contains(entries[1].text(L(.en))), "an entry the previous release had is not repeated")
        XCTAssertEqual(notes.components(separatedBy: "### ").count - 1, AppLanguage.allCases.count)
        XCTAssertEqual(Release.notes(excluding: Changelog.ids), "### English\n- No change you can see in this version.\n")
        XCTAssertEqual(Release.ids(listed: "a\n b \n\nc\n"), ["a", "b", "c"])
    }

    // MARK: Helpers

    static func output(_ path: String, _ arguments: [String]) throws -> String {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}

/// Signed stand-ins for Tokedex and folders that play GitHub, shared by the app's tests and the scripts' tests.
enum ReleaseFixture {
    static let identifier = "io.github.killianhzr.tokedex"

    /// A signed app with a word inside, to tell one from the other.
    static func app(_ version: String, _ word: String, identifier: String? = nil, in folder: URL) throws -> URL {
        let files = FileManager.default
        let app = folder.appendingPathComponent("Tokedex.app"), contents = app.appendingPathComponent("Contents")
        try files.createDirectory(at: contents.appendingPathComponent("MacOS"), withIntermediateDirectories: true)
        try files.createDirectory(at: contents.appendingPathComponent("Resources"), withIntermediateDirectories: true)
        try files.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: contents.appendingPathComponent("MacOS/Tokedex"))
        try Data(word.utf8).write(to: contents.appendingPathComponent("Resources/word.txt"))
        let info: [String: Any] = ["CFBundleIdentifier": identifier ?? Self.identifier, "CFBundleExecutable": "Tokedex",
                                   "CFBundleShortVersionString": version, "CFBundlePackageType": "APPL"]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: contents.appendingPathComponent("Info.plist"))
        try Installer.run("/usr/bin/codesign", ["--force", "--sign", "-", app.path])
        return app
    }

    static func answer(_ tag: String, digest: String) -> Data {
        let asset: [String: Any] = [
            "name": Release.archive, "label": NSNull(), "digest": "sha256:" + digest,
            "browser_download_url": "https://github.com/KillianHzr/Tokedex/releases/download/\(tag)/\(Release.archive)",
        ]
        return try! JSONSerialization.data(withJSONObject: ["tag_name": tag, "body": NSNull(), "assets": [asset]])
    }

    /// `release.json` and `Tokedex.zip`, as `FolderFeed` and `PTB_RELEASE_FEED` read them. `claims`: the version the
    /// answer gives.
    static func feedFolder(in root: URL, _ version: String, claims: String? = nil, identifier: String? = nil,
                           spoil: ((URL) throws -> Void)? = nil, digest: String? = nil) throws -> URL {
        let folder = root.appendingPathComponent("feed-\(UUID().uuidString)"), made = folder.appendingPathComponent("made")
        try FileManager.default.createDirectory(at: made, withIntermediateDirectories: true)
        let app = try app(version, "new", identifier: identifier, in: made)
        try spoil?(app)
        let archive = folder.appendingPathComponent(Release.archive)
        try Installer.run("/usr/bin/ditto", ["-c", "-k", "--keepParent", app.path, archive.path])
        try answer("v" + (claims ?? version), digest: digest ?? Installer.digest(archive))
            .write(to: folder.appendingPathComponent("release.json"))
        return folder
    }

    /// Every way what comes can be wrong: another file than GitHub told of, another app, another version, an app
    /// changed since it was signed.
    static func badFeeds(in root: URL) throws -> [(String, URL)] {
        [
            ("another file", try feedFolder(in: root, "2.5.7", digest: String(repeating: "0", count: 64))),
            ("another app", try feedFolder(in: root, "2.5.7", identifier: "somebody.else")),
            ("another version", try feedFolder(in: root, "2.5.5", claims: "2.5.7")),
            ("touched since it was signed", try feedFolder(in: root, "2.5.7", spoil: {
                try Data("bad".utf8).write(to: $0.appendingPathComponent("Contents/Resources/word.txt"))
            })),
        ]
    }
}
