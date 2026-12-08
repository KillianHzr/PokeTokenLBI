import Foundation

/// What the app was called before the rename of 2026-12-08, kept only to bring a player's data over. macOS files an
/// app's settings under its bundle identifier: the new one started empty, so the daily token history, the records and
/// every setting looked lost while they sat under the old identifier.
enum LegacyInstall {
    static let folderName = "PokeTokenBar"
    static let bundleID = "io.github.chattymin.poketokenbar"
    /// The `format` of the saves exported, and of the snapshots taken, before the rename.
    static let saveFormatID = "poketokenbar.save"
    static let settingsDoneKey = "legacySettingsBroughtOver"

    /// What the first launch of `UsageStore` writes by itself: a value still equal to it was not chosen by the player,
    /// so the old one wins.
    private static let firstLaunchValues = [
        "showTokensInMenu": false, "showCostInMenu": false, "showEvolutionInMenu": true, "showShopInMenu": true,
    ]

    /// Once, before anything reads the settings. The old domain is only read, never changed. What the renamed app
    /// already recorded is merged, not replaced: a day never goes down, a setting chosen since stays.
    @MainActor
    static func bringSettingsOver(into defaults: UserDefaults = .standard, domain: String,
                                  from legacyDomain: String = bundleID) {
        guard !defaults.bool(forKey: settingsDoneKey),
              let values = defaults.persistentDomain(forName: legacyDomain), !values.isEmpty,
              let old = UserDefaults(suiteName: legacyDomain) else { return }

        var ledger = UsageLedger.load(from: defaults)
        ledger.merge(UsageLedger.load(from: old))
        var costs = CostLedger.load(from: defaults)
        costs.merge(CostLedger.load(from: old))
        var records = StatsRecords.Kept.load(from: defaults)
        records.merge(StatsRecords.Kept.load(from: old))
        let seen = Set(defaults.stringArray(forKey: UsageStore.changelogSeenKey) ?? [])
            .union(old.stringArray(forKey: UsageStore.changelogSeenKey) ?? [])

        // The app's own domain, not `object(forKey:)`, which also answers from the system-wide settings.
        let current = defaults.persistentDomain(forName: domain) ?? [:]
        for (key, value) in values {
            let untouched = firstLaunchValues[key].map { $0 == current[key] as? Bool } ?? false
            if current[key] == nil || untouched { defaults.set(value, forKey: key) }
        }
        ledger.save(to: defaults)
        costs.save(to: defaults)
        if !records.isEmpty { records.save(to: defaults) }
        if !seen.isEmpty { defaults.set(seen.sorted(), forKey: UsageStore.changelogSeenKey) }
        defaults.set(true, forKey: settingsDoneKey)
        AppLog.write("rename: settings and \(ledger.tokensByDay.count) days of history brought over")
    }
}
