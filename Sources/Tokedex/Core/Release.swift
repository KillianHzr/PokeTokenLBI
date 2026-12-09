import Foundation

/// A published version of Tokedex, as GitHub tells it: what the in-app update downloads and installs. Every push to
/// `main` publishes one (`.github/workflows/release.yml`).
struct Release: Equatable, Sendable {
    static let repository = "KillianHzr/Tokedex"
    static let archive = "Tokedex.zip"

    let version: String
    /// The archive's SHA-256, in lowercase hexadecimal: what is downloaded has to match it.
    let digest: String
    let url: URL

    init(version: String, digest: String, url: URL) {
        self.version = version
        self.digest = digest
        self.url = url
    }
}

extension Release {
    private struct Answer: Decodable {
        struct Asset: Decodable {
            let name: String
            let digest: String?
            let browser_download_url: URL
        }

        let tag_name: String
        let assets: [Asset]
    }

    /// GitHub's answer about a release. Nothing without a plain version, an archive to install, a digest to check it
    /// with, and a download on github.com.
    init?(_ data: Data) {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data),
              let version = Release.version(fromTag: answer.tag_name),
              let asset = answer.assets.first(where: { $0.name == Release.archive }),
              let digest = asset.digest?.lowercased(), digest.hasPrefix("sha256:"),
              digest.dropFirst(7).count == 64, digest.dropFirst(7).allSatisfy(\.isHexDigit),
              asset.browser_download_url.scheme == "https", asset.browser_download_url.host == "github.com"
        else { return nil }
        self.init(version: version, digest: String(digest.dropFirst(7)), url: asset.browser_download_url)
    }

    /// A tag as a version (`v2.5.10` is `2.5.10`), or nil when it is not a plain `MAJOR.MINOR.PATCH`: a prerelease
    /// (`v2.6.0-beta.1`) or a bad tag would otherwise compare as something it is not.
    static func version(fromTag tag: String) -> String? {
        var version = Substring(tag.trimmingCharacters(in: .whitespacesAndNewlines))
        if version.first == "v" || version.first == "V" { version = version.dropFirst() }
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts.allSatisfy({ part in
                  !part.isEmpty && part.count <= 9 && part.allSatisfy { $0.isASCII && $0.isNumber }
              }) else { return nil }
        return parts.map { String(Int($0)!) }.joined(separator: ".")
    }

    /// 2.10 comes after 2.9, and 2.6 is 2.6.0. What is not a version (`dev`, a build run from the sources) is never
    /// newer, nor older.
    static func isNewer(_ one: String, than other: String) -> Bool {
        func parts(_ version: String) -> [Int]? {
            let parts = version.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
            return parts.isEmpty || parts.contains(nil) ? nil : parts.compactMap { $0 }
        }
        guard let a = parts(one), let b = parts(other) else { return false }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    // MARK: Notes

    /// The notes a release goes out with (`Tokedex --release-notes <seen ids>`): the What's New entries the previous
    /// release did not have, in English first, then in every other language they are written in.
    static func notes(excluding seen: Set<String>) -> String {
        let new = Changelog.entries.filter { !seen.contains($0.id) }
        guard !new.isEmpty else { return "### English\n- No change you can see in this version.\n" }
        let languages = [AppLanguage.en] + AppLanguage.allCases.filter { $0 != .en }
        return languages.map { language in
            "### \(language.label)\n" + new.map { "- " + $0.text(L(language)) }.joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    /// The ids listed one per line, as `scripts/publish-release.sh` reads them from the previous release's
    /// `Changelog.swift`.
    static func ids(listed: String) -> Set<String> {
        Set(listed.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }
}
