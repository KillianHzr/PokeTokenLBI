import Foundation

/// A big update's showcase: a banner that cannot be closed, then pages over the whole popover, once, for a player who
/// played before the update (Killian, 2026-12-09). Tokedex 3's is the fusions. The ids seen are kept on this Mac, as
/// the changelog's (`UsageStore.showcasesSeen`).
enum UpdateShowcase {
    static let current = "2026-12-09-tokedex-3-fusions"

    /// Whether the showcase waits for this player: not seen yet, and they played before the update. A new player
    /// meets fusions as the game goes, and never gets it (`UsageStore.settleShowcase`).
    static func isPending(seen: Set<String>, hasPlayed: Bool) -> Bool { hasPlayed && !seen.contains(current) }
}

extension CompanionStore {
    /// Whether this player played before: a Pokémon or a fusion graduated.
    var hasPlayedBefore: Bool { !state.dex.isEmpty || !state.graduatedFusions.isEmpty }
}
