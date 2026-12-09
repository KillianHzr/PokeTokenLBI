import Foundation

/// A big update's showcase: a banner that cannot be closed, then a sequence over the whole popover (Killian,
/// 2026-12-09). Tokedex 3's is the fusions. It plays for a player who updated, never for one who installs, on Tokedex
/// 3.0 and its fixes (3.0.x) only, and once: the save keeps it seen (`CompanionState.showcasesSeen`), so it travels
/// with the save and never comes back.
enum UpdateShowcase {
    static let current = "2026-12-09-tokedex-3-fusions"

    /// TEMPORARY, to try it on Killian's Mac (2026-12-09), removed before it ships: with `defaults write
    /// io.github.killianhzr.tokedex showcaseDebug -bool YES`, the banner stays for good, the app usable beside it, and
    /// "See" plays the showcase again each time.
    @MainActor static var debug = UserDefaults.standard.bool(forKey: "showcaseDebug")

    /// The app's version, set by tests.
    @MainActor static var appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    /// Tokedex 3.0 and its fixes: from 3.1 it never plays, an urgent 3.0.x still plays it for one who has not seen it.
    static func playsOn(version: String) -> Bool {
        let parts = version.split(separator: ".").map { Int($0) }
        return parts.count >= 2 && parts[0] == 3 && parts[1] == 0
    }
}

extension CompanionStore {
    /// Whether the showcase waits: on 3.0.x, not seen in this save.
    func showcasePending(version: String? = nil) -> Bool {
        UpdateShowcase.playsOn(version: version ?? UpdateShowcase.appVersion)
            && !state.showcasesSeen.contains(UpdateShowcase.current)
    }

    /// At launch. `hadSave`: a save was there before this launch, so the player updated; an install's first launch
    /// counts the showcase seen, so it never comes, then or later. Returns whether it waits, for the popover to open
    /// by itself.
    func settleShowcase(hadSave: Bool, version: String? = nil) -> Bool {
        if !hadSave { markShowcaseSeen() }
        return showcasePending(version: version)
    }
}
