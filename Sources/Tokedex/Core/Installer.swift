import CryptoKit
import Foundation

/// Puts a downloaded version in place of the one that runs. Nothing is touched before everything has been checked, and
/// the old app comes back if the last step fails (defect log: never quit or delete the working app before the new one
/// is in place).
enum Installer {
    enum Failure: Error, Equatable { case wrongDigest, notTokedex, wrongVersion, unsigned, cannotWrite }

    static func digest(_ file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let part = try handle.read(upToCount: 1 << 20), !part.isEmpty { hash.update(data: part) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// Opens the archive in `folder` and makes sure of what is inside: the very file GitHub told of, this app, that
    /// version, its signature whole.
    static func unpack(_ archive: URL, _ release: Release, identifier: String, in folder: URL) throws -> URL {
        guard try digest(archive) == release.digest else { throw Failure.wrongDigest }
        let opened = folder.appendingPathComponent("opened", isDirectory: true)
        do { try run("/usr/bin/ditto", ["-x", "-k", archive.path, opened.path]) } catch { throw Failure.notTokedex }
        let app = opened.appendingPathComponent("Tokedex.app", isDirectory: true)
        guard let data = try? Data(contentsOf: app.appendingPathComponent("Contents/Info.plist")),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              info["CFBundleIdentifier"] as? String == identifier, let name = info["CFBundleExecutable"] as? String,
              FileManager.default.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/\(name)").path)
        else { throw Failure.notTokedex }
        guard info["CFBundleShortVersionString"] as? String == release.version else { throw Failure.wrongVersion }
        do { try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path]) } catch { throw Failure.unsigned }
        return app
    }

    /// Copied beside the old one first: a full disk must not leave the player without an app. A folder the app cannot
    /// write to (an app opened from Downloads runs from a read-only copy macOS made of it) is refused before anything.
    static func swap(_ new: URL, into place: URL) throws {
        let files = FileManager.default, folder = place.deletingLastPathComponent(), name = place.lastPathComponent
        let staged = folder.appendingPathComponent(".\(name).new"), old = folder.appendingPathComponent(".\(name).old")
        guard files.isWritableFile(atPath: folder.path) else { throw Failure.cannotWrite }
        for left in [staged, old] where files.fileExists(atPath: left.path) { try? files.removeItem(at: left) }
        do { try files.copyItem(at: new, to: staged) } catch {
            try? files.removeItem(at: staged)
            throw Failure.cannotWrite
        }
        do { try files.moveItem(at: place, to: old) } catch {
            try? files.removeItem(at: staged)
            throw Failure.cannotWrite
        }
        do { try files.moveItem(at: staged, to: place) } catch {
            try? files.moveItem(at: old, to: place)
            try? files.removeItem(at: staged)
            throw Failure.cannotWrite
        }
        try? files.removeItem(at: old)
    }

    /// Opens the app again once this process has left: waited for by its pid, not by its name, which a duplicate
    /// instance would hold (defect log, #175).
    static func reopen(_ app: URL, after pid: Int32 = ProcessInfo.processInfo.processIdentifier) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "while /bin/kill -0 \"$0\" 2>/dev/null; do /bin/sleep 0.2; done; exec /usr/bin/open \"$1\"",
                             "\(pid)", app.path]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    struct CommandFailed: Error { let status: Int32 }

    /// A tool run to its end.
    static func run(_ path: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw CommandFailed(status: process.terminationStatus) }
    }
}
