import Foundation

/// A graduated Pokémon as a dungeon's rules see it.
struct DungeonCandidate: Sendable, Equatable {
    /// Its Pokédex entry (`DexEntry.id`).
    let entryID: String
    /// The species it graduated as.
    let speciesID: Int
    let baseID: Int
    let form: PokemonForm?
    let rarity: Rarity
    let isShiny: Bool
    /// A graduated fusion's halves (`GraduatedFusion`): its own types, its head's region, a starter if either half is.
    var fusion: FusionKey?

    var types: [PokemonType] { fusion?.types ?? PokemonTypeData.types(forSpeciesID: speciesID, form: form) }
    var generation: Int { SpeciesInfo.all[fusion?.head ?? speciesID]?.generation ?? 0 }
    var isLegendary: Bool { rarity == .legendary }
    var isStarter: Bool {
        let ids = fusion.map { [$0.head, $0.body] } ?? [baseID, speciesID]
        return ids.contains { CollectorBonus.starterLines.contains($0) || CollectorBonus.starterLines.contains(SpeciesInfo.baseID(of: $0)) }
    }
    /// The battle form it fights in, if its form is one (a Mega, a Primal, a Gigantamax). A fusion has none.
    var battleFormKind: BattleFormKind? {
        guard fusion == nil else { return nil }
        return form.flatMap { BattleForms.form(speciesID: speciesID, form: $0)?.kind }
    }
    /// One per team: its species, or its fusion (`DexEntry.teamKey`).
    var teamKey: Int { fusion.map(FusionCatalog.teamKey) ?? speciesID }

    init(entryID: String, speciesID: Int, baseID: Int, form: PokemonForm?, rarity: Rarity, isShiny: Bool) {
        self.entryID = entryID
        self.speciesID = speciesID
        self.baseID = baseID
        self.form = form
        self.rarity = rarity
        self.isShiny = isShiny
    }

    init(_ entry: DexEntry) {
        self.init(entryID: entry.id, speciesID: entry.finalID, baseID: entry.baseID, form: entry.form,
                  rarity: entry.rarity, isShiny: entry.isShiny)
        fusion = entry.fusion
    }
}

/// The rules of a team (Q5, Q6, Q7): its size, one Pokémon per species, and the dungeon's rules, each checked on its
/// own so the team screen ticks them as the team forms.
enum DungeonTeamRules {
    /// Whether this Pokémon may join at all: a rule it breaks alone keeps it out. The rules on the whole team (a
    /// shared type, one region, a single legendary) are checked with `holds`.
    static func admits(_ candidate: DungeonCandidate, rules: [DungeonRule]) -> Bool {
        rules.allSatisfy { rule in
            switch rule {
            case .noLegendary: !candidate.isLegendary
            case .onlyLegendaries: candidate.isLegendary
            case .onlyStarters: candidate.isStarter
            case .maxRarity(let cap): candidate.rarity.sortRank <= cap.sortRank
            case .bannedType(let type): !candidate.types.contains(type)
            case .onlyShinies: candidate.isShiny
            case .shinyOrBattleForm: candidate.isShiny || candidate.battleFormKind != nil
            case .atMostOneLegendary, .sharedType, .oneRegion, .atLeastShinies, .needsBattleForm: true
            }
        }
    }

    /// Whether a rule holds for the team as it stands.
    static func holds(_ rule: DungeonRule, for team: [DungeonCandidate]) -> Bool {
        switch rule {
        case .atMostOneLegendary:
            return team.filter(\.isLegendary).count <= 1
        case .sharedType:
            guard let first = team.first else { return true }
            return !team.dropFirst().reduce(Set(first.types)) { $0.intersection($1.types) }.isEmpty
        case .oneRegion:
            return Set(team.map(\.generation)).count <= 1
        case .atLeastShinies(let count):
            return team.filter(\.isShiny).count >= count
        case .needsBattleForm(let kinds):
            return team.contains { member in member.battleFormKind.map(kinds.contains) ?? false }
        default:
            return team.allSatisfy { admits($0, rules: [rule]) }
        }
    }

    /// One species once (Q6).
    static func distinctSpecies(_ team: [DungeonCandidate]) -> Bool {
        Set(team.map(\.teamKey)).count == team.count
    }

    /// Whether the team may set off: its exact size, one species once, every rule held.
    static func isValid(_ team: [DungeonCandidate], size: Int, rules: [DungeonRule]) -> Bool {
        team.count == size && distinctSpecies(team) && rules.allSatisfy { holds($0, for: team) }
    }
}
