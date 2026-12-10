import Foundation

/// Fusions (`.notes/fusion/conception.md`): they open at half the Pokédex graduated, then Home chooses whether the
/// eggs make Pokémon or fusions, until the eggs have nothing left to give and only fusions hatch.
extension CompanionStore {
    var fusionsOpen: Bool { graduatedSpeciesIDs.count >= FusionCatalog.unlockSpeciesCount }

    /// The eggs have nothing left to give: every Egg Form Key held, and every species held shiny.
    var fusionsForced: Bool {
        guard fusionsOpen, holdsEveryEggFormKey else { return false }
        return PokemonAssets.animatedSpeciesIDs.allSatisfy { id in
            PokemonOdds.dungeonOnly.contains(id) || state.ownsShinySpecies(id)
        }
    }

    /// Whether the next ordinary egg (after a graduation) is a fusion egg.
    var nextEggIsFusion: Bool { fusionsOpen && (fusionsForced || state.hatchMode == .fusion) }

    var isRaisingFusion: Bool { state.active?.fusion != nil }

    /// The fusion raised now, for Home, the menu bar and the floating pet to draw.
    var activeFusionKey: FusionKey? { state.active?.fusionKey }

    /// An egg with nothing of its own: the one a graduation gives.
    var incubatesOrdinaryEgg: Bool {
        state.eggTier == nil && state.eggTypeGuarantee == nil && state.eggEvent == nil && !state.eggFromTypeNullEgg
            && !state.eggFromLegendaryEgg && !state.eggFromBirthdayEgg && !state.eggFromFossilEgg
            && state.eggFromDungeon == nil && state.eggFromCostume == nil && state.eggFromWearer == nil
    }

    // MARK: Fusion Pokédex

    /// Fusions had, a shiny one counting once with its plain one.
    var fusionDexCount: Int { Set(state.fusionDex.map(\.key)).count }
    var shinyFusionCount: Int { Set(state.fusionDex.filter(\.isShiny).map(\.key)).count }

    // MARK: Names

    /// The raised fusion's name now, nil for a Pokémon or while a half's name is not loaded.
    var activeFusionName: String? { state.active?.fusionKey.flatMap { fusionName($0, language: state.language) } }

    /// The start of the head's name and the end of the body's, in the app's language: Infinite Fusion's own cut in
    /// English, a syllable near the middle otherwise.
    func fusionName(_ key: FusionKey, language: AppLanguage) -> String? {
        guard let head = speciesName(key.head, language), let body = speciesName(key.body, language) else { return nil }
        if language == .en {
            return FusionRules.name(head: head, body: body, headSplit: FusionData.englishSplits[key.head],
                                    bodySplit: FusionData.englishSplits[key.body])
        }
        return FusionRules.name(head: head, body: body)
    }

    private func speciesName(_ id: Int, _ language: AppLanguage) -> String? {
        if let names = currentLine?.names[id], let name = language.resolveName(names) { return name }
        let resource = PokemonNameResource(kind: .pokemonSpecies, name: "\(id)")
        return PokemonNameDisplayStore.shared.names[resource].flatMap(language.resolveName)
    }

    /// Whether the fusion raised, at its stage and shine, was first had during this raise (Home's "New"), or had
    /// before (a duplicate); nil without a fusion raised, or for a raise that kept no hatch date.
    var activeFusionIsNew: Bool? {
        guard let a = state.active, let key = a.fusionKey, let hatchedAt = a.raising?.hatchedAt,
              let first = state.fusionDex.first(where: { $0.key == key && $0.isShiny == a.isShiny })?.firstAt else { return nil }
        return first >= hatchedAt
    }

    /// The names of the fusions the raised one's line can become, for its evolution track.
    func loadActiveFusionStageNames() async {
        guard let partner = state.active?.fusion, let line = currentLine else { return }
        let form = state.active?.form
        for id in line.names.keys { await loadFusionNames(partner.key(raisedID: id, raisedForm: form)) }
    }

    /// Loads both halves' names of a fusion, for its title and messages.
    func loadFusionNames(_ key: FusionKey) async {
        await loadFormNames([key.head, key.body].map { PokemonNameResource(kind: .pokemonSpecies, name: "\($0)") })
    }
}
