import XCTest
@testable import Tokedex

/// The scripts around published releases: what an app from before releases installs (`fetch-release.sh`, run by
/// `build-app.sh` in the updater's copy of the sources), the version the next release takes (`next-version.sh`), and
/// the notes `publish-release.sh` writes.
final class ReleaseScriptsTests: XCTestCase {
    private let files = FileManager.default
    nonisolated(unsafe) private var root = URL(fileURLWithPath: "/")

    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    override func setUpWithError() throws {
        root = files.temporaryDirectory.appendingPathComponent("ptb-scripts-\(UUID().uuidString)", isDirectory: true)
        try files.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? files.removeItem(at: root)
    }

    private struct Run {
        let status: Int32
        let output: String
        let errors: String
    }

    private func run(_ script: String, _ arguments: [String] = [], in folder: URL? = nil,
                     environment: [String: String] = [:]) throws -> Run {
        let process = Process(), output = Pipe(), errors = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [script] + arguments
        process.currentDirectoryURL = folder ?? Self.repository
        process.environment = ProcessInfo.processInfo.environment.merging(environment) { $1 }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = errors
        try process.run()
        let out = output.fileHandleForReading.readDataToEndOfFile(), err = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return Run(status: process.terminationStatus, output: String(decoding: out, as: UTF8.self),
                   errors: String(decoding: err, as: UTF8.self))
    }

    private func source(_ relative: String) throws -> String {
        try String(contentsOf: Self.repository.appendingPathComponent(relative), encoding: .utf8)
    }

    // MARK: fetch-release.sh

    /// An app from before releases installs what this script fetched: it must check what it fetched as the app does,
    /// and say nothing but the checked app's path.
    func testFetchReleaseHandsOverOnlyACheckedRelease() throws {
        let script = Self.repository.appendingPathComponent("scripts/fetch-release.sh").path
        let good = try ReleaseFixture.feedFolder(in: root, "2.5.7")
        let fetched = try run(script, [root.appendingPathComponent("fetched").path], environment: ["PTB_RELEASE_FEED": good.path])
        XCTAssertEqual(fetched.status, 0, fetched.errors)
        let app = URL(fileURLWithPath: fetched.output.trimmingCharacters(in: .whitespacesAndNewlines))
        XCTAssertEqual(app.lastPathComponent, "Tokedex.app")
        XCTAssertEqual(try String(contentsOf: app.appendingPathComponent("Contents/Resources/word.txt"), encoding: .utf8), "new")

        var bad = try ReleaseFixture.badFeeds(in: root)
        let prerelease = try ReleaseFixture.feedFolder(in: root, "2.6.0")
        try ReleaseFixture.answer("v2.6.0-beta.1", digest: Installer.digest(prerelease.appendingPathComponent(Release.archive)))
            .write(to: prerelease.appendingPathComponent("release.json"))
        bad.append(("a prerelease", prerelease))
        let noDigest = try ReleaseFixture.feedFolder(in: root, "2.5.7")
        try Data("{\"tag_name\": \"v2.5.7\", \"assets\": [{\"name\": \"Tokedex.zip\", \"digest\": null}]}".utf8)
            .write(to: noDigest.appendingPathComponent("release.json"))
        bad.append(("no digest", noDigest))
        for (name, folder) in bad {
            let refused = try run(script, [root.appendingPathComponent("refused").path], environment: ["PTB_RELEASE_FEED": folder.path])
            XCTAssertNotEqual(refused.status, 0, name)
            XCTAssertEqual(refused.output, "", "\(name): no app handed over")
            XCTAssertTrue(refused.errors.contains("release:"), "\(name): \(refused.errors)")
        }
    }

    // MARK: build-app.sh

    /// The updaters of the builds before releases run `build-app.sh` in their own copy of the sources: there, and only
    /// there, it installs the published release instead of building. Tokedex's copy and the one from before the
    /// rename are both recognized; a checkout anywhere else builds as always.
    func testOnlyAnUpdaterCopyOfTheSourcesInstallsTheRelease() throws {
        let script = try source("scripts/build-app.sh")
        let start = try XCTUnwrap(script.range(of: "from_an_updater_copy() {"))
        let end = try XCTUnwrap(script.range(of: "\n}\n", range: start.upperBound..<script.endIndex))
        let function = String(script[start.lowerBound..<end.upperBound])
        let home = root.appendingPathComponent("home")
        let support = home.appendingPathComponent("Library/Application Support")
        let probe = root.appendingPathComponent("probe.sh")
        try (function + "\ncd \"$1\" && from_an_updater_copy").write(to: probe, atomically: true, encoding: .utf8)
        for (folder, isUpdater) in [("Tokedex/src", true), ("PokeTokenBar/src", true), ("Tokedex/elsewhere", false)] {
            let dir = support.appendingPathComponent(folder)
            try files.createDirectory(at: dir, withIntermediateDirectories: true)
            let result = try run(probe.path, [dir.path], environment: ["HOME": home.path, "PTB_INSTALL_RELEASE": "0"])
            XCTAssertEqual(result.status == 0, isUpdater, folder)
        }
        let developer = try run(probe.path, [Self.repository.path], environment: ["HOME": home.path, "PTB_INSTALL_RELEASE": "0"])
        XCTAssertNotEqual(developer.status, 0, "a developer's checkout builds")

        // There, the release is installed as a build is, then the switch from the app before the rename runs.
        let mode = try XCTUnwrap(script.components(separatedBy: "if [[ -z \"${PTB_VERSION:-}\" && ! -f \"$LOCAL_PATCH\" ]] && from_an_updater_copy; then").last)
        let block = try XCTUnwrap(mode.components(separatedBy: "\nfi\n").first)
        XCTAssertTrue(block.contains("./scripts/fetch-release.sh"))
        let install = try XCTUnwrap(block.range(of: "install_app")), switchOver = try XCTUnwrap(block.range(of: "switch_from_pre_rename_app"))
        XCTAssertLessThan(install.lowerBound, switchOver.lowerBound)
        XCTAssertTrue(block.contains("exit 0"), "nothing is built after the release is in place")
        let tail = try XCTUnwrap(script.components(separatedBy: "PTB_NO_INSTALL:-0").last)
        XCTAssertLessThan(try XCTUnwrap(tail.range(of: "\ninstall_app\n")).lowerBound,
                          try XCTUnwrap(tail.range(of: "\nswitch_from_pre_rename_app\n")).lowerBound)
    }

    // MARK: next-version.sh

    /// Every push to main is the next patch: the latest plain `v*` tag plus one in the last place, compared as numbers,
    /// never at or below the version local builds have (build-app.sh's default, 2.5.6 in this test).
    func testTheNextVersionIsTheLatestTagPlusOne() throws {
        let repo = try nextVersionRepo(floor: "2.5.6")
        func git(_ arguments: String...) throws {
            let result = try run("-c", ["git \"$@\"", "git"] + arguments, in: repo,
                                 environment: ["GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t",
                                               "GIT_COMMITTER_EMAIL": "t@t", "GIT_CONFIG_GLOBAL": "/dev/null"])
            XCTAssertEqual(result.status, 0, result.errors)
        }
        func next() throws -> String {
            try run("scripts/next-version.sh", in: repo).output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        try git("init", "-q")
        try git("commit", "-q", "--allow-empty", "-m", "first")
        XCTAssertEqual(try next(), "2.5.7", "the first release comes after every build made so far")
        try git("tag", "v1.0.0")
        XCTAssertEqual(try next(), "2.5.7", "an older tag does not go below it")
        try git("tag", "v2.5.7")
        XCTAssertEqual(try next(), "2.5.8")
        try git("tag", "v2.5.9")
        try git("tag", "v2.5.10")
        XCTAssertEqual(try next(), "2.5.11", "2.5.10 comes after 2.5.9")
        try git("tag", "v2.6.0-beta.1")
        try git("tag", "nightly")
        XCTAssertEqual(try next(), "2.5.11", "only a plain version counts")
        try git("tag", "v2.6.0")
        XCTAssertEqual(try next(), "2.6.1")
    }

    /// A major step raises build-app.sh's default: Tokedex 3, the fusions (Killian, 2026-12-09), is published as 3.0.1
    /// after 2.5.8, local builds saying 3.0.0.
    func testTheFusionsAreTokedexThree() throws {
        let repo = try nextVersionRepo(floor: nil)
        let result = try run("-c", ["git init -q && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m first "
                                    + "&& git tag v2.5.8 && scripts/next-version.sh"], in: repo,
                             environment: ["GIT_CONFIG_GLOBAL": "/dev/null"])
        XCTAssertEqual(result.output.trimmingCharacters(in: .whitespacesAndNewlines), "3.0.1", result.errors)
    }

    /// A folder with next-version.sh and build-app.sh, the latter's default version set to `floor` (the real one when
    /// nil).
    private func nextVersionRepo(floor: String?) throws -> URL {
        let repo = root.appendingPathComponent("repo"), scripts = repo.appendingPathComponent("scripts")
        try files.createDirectory(at: scripts, withIntermediateDirectories: true)
        for name in ["next-version.sh", "build-app.sh"] {
            try files.copyItem(at: Self.repository.appendingPathComponent("scripts/\(name)"), to: scripts.appendingPathComponent(name))
        }
        if let floor {
            let build = scripts.appendingPathComponent("build-app.sh")
            let text = try String(contentsOf: build, encoding: .utf8)
                .replacingOccurrences(of: #"VERSION="\$\{PTB_VERSION:-[0-9.]+\}""#,
                                      with: "VERSION=\"${PTB_VERSION:-\(floor)}\"", options: .regularExpression)
            try text.write(to: build, atomically: true, encoding: .utf8)
        }
        return repo
    }

    // MARK: publish-release.sh

    /// The notes are the entries whose ids the previous release's Changelog.swift did not hold: the script reads them
    /// with a pattern, which must find every id there is and nothing else.
    func testThePublishScriptReadsEveryWhatsNewID() throws {
        let script = try source("scripts/publish-release.sh")
        let quoted = try XCTUnwrap(script.components(separatedBy: "grep -oE '").dropFirst().first?.components(separatedBy: "'").first)
        let pattern = try NSRegularExpression(pattern: quoted)
        let changelog = try source("Sources/Tokedex/Core/Changelog.swift")
        let found = Set(pattern.matches(in: changelog, range: NSRange(changelog.startIndex..., in: changelog)).map {
            String(changelog[Range($0.range, in: changelog)!]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        })
        XCTAssertEqual(found, Changelog.ids)
    }

    /// The workflow publishes from main only, in this repository only, after the tests, signed with the release
    /// certificate.
    func testTheReleaseWorkflowPublishesAfterTheTestsWithTheCertificate() throws {
        let workflow = try source(".github/workflows/release.yml")
        XCTAssertTrue(workflow.contains("branches: [main]"))
        XCTAssertTrue(workflow.contains("if: github.repository == 'KillianHzr/Tokedex'"))
        XCTAssertTrue(workflow.contains("CODESIGN_IDENTITY: Tokedex Releases"))
        let tests = try XCTUnwrap(workflow.range(of: "./scripts/test-gate.sh"))
        let publish = try XCTUnwrap(workflow.range(of: "./scripts/publish-release.sh"))
        XCTAssertLessThan(tests.lowerBound, publish.lowerBound)
        let script = try source("scripts/publish-release.sh")
        XCTAssertTrue(script.contains("certificate leaf"), "an app not signed with the certificate is never published")
        XCTAssertTrue(script.contains("PTB_REQUIRE_STABLE_SIGN=1"), "never signed ad hoc")
    }
}
