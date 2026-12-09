import Foundation

/// Where releases come from.
protocol ReleaseFeed: Sendable {
    /// What GitHub answers about the latest one.
    func latest() async throws -> Data
    func download(_ release: Release, to file: URL) async throws
}

/// The web, as anyone can read it: no account, nothing about the player, a plain question. Unauthenticated, GitHub
/// allows 60 calls an hour, which the checker's cooldowns keep well under.
struct WebFeed: ReleaseFeed {
    func latest() async throws -> Data {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(Release.repository)/releases/latest")!,
                                 cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Tokedex", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.fileDoesNotExist) }
        return data
    }

    func download(_ release: Release, to file: URL) async throws {
        guard release.url.scheme == "https", release.url.host == "github.com" else { throw URLError(.unsupportedURL) }
        let (temporary, response) = try await URLSession.shared.download(from: release.url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        try FileManager.default.moveItem(at: temporary, to: file)
    }
}

/// A folder that plays GitHub, to rehearse an update: `PTB_UPDATE_FEED=<folder>` with `release.json` and the archive.
/// `scripts/fetch-release.sh` reads the same folder through `PTB_RELEASE_FEED`.
struct FolderFeed: ReleaseFeed {
    let folder: URL

    func latest() async throws -> Data { try Data(contentsOf: folder.appendingPathComponent("release.json")) }

    func download(_ release: Release, to file: URL) async throws {
        try FileManager.default.copyItem(at: folder.appendingPathComponent(Release.archive), to: file)
    }
}
