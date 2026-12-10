import Foundation

/// The Pokémon a raised fusion is fused with: fixed for good, at the stage it was drawn at, while the raised one
/// evolves as any Pokémon (Killian's choice, 2026-12-09: Charmander and Ivysaur, then Charmeleon and Ivysaur, then
/// Charizard and Ivysaur). `isHead` tells which half it gives: drawn at random, so that both orders exist.
struct FusionPartner: Codable, Hashable, Sendable {
    var speciesID: Int
    var form: PokemonForm?
    var isHead: Bool

    /// The fusion this partner makes with the raised species.
    func key(raisedID: Int, raisedForm: PokemonForm?) -> FusionKey {
        isHead ? FusionKey(head: speciesID, headForm: form, body: raisedID, bodyForm: raisedForm)
            : FusionKey(head: raisedID, headForm: raisedForm, body: speciesID, bodyForm: form)
    }
}

/// A fusion the player has had: written when it hatches and at each evolution, never removed. The fusion Pokédex
/// lists only these (Killian, 2026-12-09: no list of the missing ones).
struct FusionDexEntry: Codable, Hashable, Sendable {
    var key: FusionKey
    var isShiny: Bool
    var firstAt: Date
}

/// A graduated fusion: the individual a fusion's raise leaves, which can join a dungeon team like a graduated Pokémon.
/// Kept apart from the Pokémon Pokédex (`CompanionState.dex`), whose counters never count a fusion.
struct GraduatedFusion: Codable, Equatable, Sendable, Identifiable {
    /// Its profile's `instanceID`, prefixed so a team never mistakes it for a Pokémon's entry.
    var id: String
    var key: FusionKey
    var isShiny: Bool
    var rarity: Rarity
    var nature: PokemonNature?
    var profile: PokemonProfile?
    var caughtAt: Date
    /// How it was raised (`RaisingRecord`), shown on its page as a Pokémon's.
    var raising: RaisingRecord? = nil

    static let idPrefix = "fusion-"
    static func isFusionID(_ id: String) -> Bool { id.hasPrefix(idPrefix) }

    /// It as a dungeon team candidate: the teams, their rules and battles read Pokédex entries. Its species is its
    /// body's; `fusion` tells the rest.
    var teamEntry: DexEntry {
        var entry = DexEntry(id: id, baseID: SpeciesInfo.baseID(of: key.body), finalID: key.body, chainOrder: [key.body],
                             rarity: rarity, caughtAt: caughtAt, isShiny: isShiny, nature: nature, profile: profile,
                             form: key.bodyForm)
        entry.fusion = key
        entry.raising = raising
        return entry
    }
}

/// Whether the eggs make Pokémon or fusions, chosen on Home once fusions are open.
enum HatchMode: String, Codable, Sendable {
    case pokemon, fusion
}

/// The species Infinite Fusion knows, the only ones that fuse (Killian, 2026-12-09): each fusion then has a real
/// sprite, drawn by its community or composed by the game.
enum FusionCatalog {
    /// Fusions open at half the national Pokédex graduated (Killian, 2026-12-09).
    static let unlockSpeciesCount = 513

    private struct Slot: Hashable {
        let id: Int
        let form: String?
    }

    private static let numbers: [Slot: Int] = {
        var table: [Slot: Int] = [:]
        for (index, entry) in FusionData.species.enumerated() { table[Slot(id: entry.id, form: entry.form)] = index + 1 }
        return table
    }()

    /// Every species and form that fuses.
    static let members: [(id: Int, form: PokemonForm?)] = FusionData.species.map { entry in (entry.id, entry.form.map { PokemonForm($0) }) }

    static let memberIDs: Set<Int> = Set(FusionData.species.map(\.id))

    /// Every fusion there is: each member as head with each member as body, itself included.
    static var total: Int { FusionData.species.count * FusionData.species.count }

    /// Infinite Fusion's number for a species in a form: its own entry for a form it lists apart (Pom-Pom Oricorio),
    /// otherwise the species' plain entry.
    static func number(speciesID: Int, form: PokemonForm?) -> Int? {
        if let form, let own = numbers[Slot(id: speciesID, form: form.rawValue)] { return own }
        return numbers[Slot(id: speciesID, form: nil)]
            ?? FusionData.species.firstIndex { $0.id == speciesID }.map { $0 + 1 }
    }

    static func contains(_ speciesID: Int) -> Bool { memberIDs.contains(speciesID) }

    /// A fusion as one number: its head's and body's Infinite Fusion numbers (`BattlerSpec.fusionCode`).
    static func code(_ key: FusionKey) -> Int? {
        guard let head = key.headNumber, let body = key.bodyNumber else { return nil }
        return head * 1_000 + body
    }

    static func key(code: Int) -> FusionKey? {
        let head = code / 1_000, body = code % 1_000
        guard FusionData.species.indices.contains(head - 1), FusionData.species.indices.contains(body - 1) else { return nil }
        let h = FusionData.species[head - 1], b = FusionData.species[body - 1]
        return FusionKey(head: h.id, headForm: h.form.map { PokemonForm($0) }, body: b.id, bodyForm: b.form.map { PokemonForm($0) })
    }

    /// A fusion's key in a team, below zero so that it never meets a species' number.
    static func teamKey(_ key: FusionKey) -> Int {
        -((key.headNumber ?? key.head) * 1_000 + (key.bodyNumber ?? key.body))
    }

    /// The raised half's path, cut at its first evolution Infinite Fusion lacks: a fusion stops evolving there.
    static func fusablePath(_ path: [Int]) -> [Int] {
        Array(path.prefix { contains($0) })
    }

    /// The species that can be the raised half: a first stage, or a species whose previous stage does not fuse.
    static let raisedStarts: [Int] = memberIDs.filter { id in
        guard let parent = SpeciesInfo.all[id]?.evolvesFrom else { return true }
        return !contains(parent)
    }.sorted()
}

/// Infinite Fusion's spelling of a fusion number, which its sprite sheets use: the body's row in the head's sheet.
extension FusionKey {
    /// Its types by Infinite Fusion's rule (`FusionRules.types`).
    var types: [PokemonType] {
        FusionRules.types(head: PokemonTypeData.types(forSpeciesID: head, form: headForm),
                          body: PokemonTypeData.types(forSpeciesID: body, form: bodyForm))
    }
    var headNumber: Int? { FusionCatalog.number(speciesID: head, form: headForm) }
    /// Its rarity: the rarer half's line (`FusionDraw.rarity`), as the fusion Pokédex sorts and filters it.
    var rarity: Rarity {
        let (a, b) = (SpeciesInfo.lineRarity(of: head), SpeciesInfo.lineRarity(of: body))
        return b.sortRank > a.sortRank ? b : a
    }
    var bodyNumber: Int? { FusionCatalog.number(speciesID: body, form: bodyForm) }
}

/// A fusion egg's draw: the raised half among the species that start a fusing line, the partner among every species
/// and stage that fuses, each weighted as the eggs weigh its line's rarity (`PokemonOdds.hatchWeight`). No item
/// changes these weights: items stay pure bonuses.
enum FusionDraw {
    struct Candidate: Equatable {
        let id: Int
        let form: PokemonForm?
        let weight: Int
    }

    static let raisedPool: [Candidate] = FusionCatalog.members
        .filter { FusionCatalog.raisedStarts.contains($0.id) }
        .map { Candidate(id: $0.id, form: $0.form, weight: PokemonOdds.hatchWeight(SpeciesInfo.lineRarity(of: $0.id))) }

    static let partnerPool: [Candidate] = FusionCatalog.members
        .map { Candidate(id: $0.id, form: $0.form, weight: PokemonOdds.hatchWeight(SpeciesInfo.lineRarity(of: $0.id))) }

    /// The candidate a roll lands on, by weight.
    static func pick(_ pool: [Candidate], roll: UInt64) -> Candidate? {
        let total = pool.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return pool.first }
        var r = Int(roll % UInt64(total))
        for candidate in pool {
            r -= candidate.weight
            if r < 0 { return candidate }
        }
        return pool.last
    }

    /// A fusion's rarity: its rarer half's, which sets what it costs to graduate.
    static func rarity(raised: Rarity, partnerID: Int) -> Rarity {
        let partner = SpeciesInfo.lineRarity(of: partnerID)
        return partner.sortRank > raised.sortRank ? partner : raised
    }
}

/// The fusion achievements (Killian, 2026-12-09), counted on the graduated fusions as the Pokémon ones count the
/// graduated Pokémon. Each gives an artifact, the first shiny one Fusion Candies.
enum FusionGoal: String, Equatable, Sendable, CaseIterable {
    /// Every final starter fused with another starter.
    case starters
    /// One fusion of each pair of types, single types included: 18 + 153 = 171.
    case typePairs
    /// One fusion with a member of each group of legendaries Infinite Fusion lists.
    case legendaryGroups
    /// A first shiny fusion.
    case firstShiny
    /// A hundred fusions graduated (Mew's DNA).
    case hundredFusions
    /// The Cinnabar Lab's fused boss caught once (Mewtwo's Gene).
    case labBoss

    /// The final starters that fuse: the last stage of each starter line Infinite Fusion lists.
    static let starterFinals: [Int] = {
        let parents = Set(FusionCatalog.memberIDs.compactMap { SpeciesInfo.all[$0]?.evolvesFrom })
        return FusionCatalog.memberIDs.filter { id in
            CollectorBonus.starterLines.contains(SpeciesInfo.baseID(of: id)) && !parents.contains(id)
        }.sorted()
    }()

    /// The legendary groups, the members Infinite Fusion lists, the empty ones left out.
    static let legendaryGroupMembers: [[Int]] = [
        [144, 145, 146], [243, 244, 245], [249, 250], [150, 151], [377, 378, 379, 486], [380, 381], [382, 383, 384],
        [480, 481, 482], [483, 484, 487], [638, 639, 640, 647], [641, 642, 645, 905], [643, 644, 646],
        [716, 717, 718], [785, 786, 787, 788], [789, 790, 791, 792, 800],
    ].map { $0.filter(FusionCatalog.contains) }.filter { !$0.isEmpty }

    static let allTypePairs: Int = {
        let n = PokemonType.allCases.count
        return n + n * (n - 1) / 2
    }()

    /// How far the save takes this goal: what is done, out of what is asked.
    func progress(_ state: CompanionState) -> (count: Int, needed: Int) {
        let graduated = state.graduatedFusions
        switch self {
        case .hundredFusions:
            return (graduated.count, 100)
        case .labBoss:
            return (state.fusionBossesCaught, 1)
        case .starters:
            let finals = Set(Self.starterFinals)
            let done = graduated.reduce(into: Set<Int>()) { done, fusion in
                guard finals.contains(fusion.key.head), finals.contains(fusion.key.body), fusion.key.head != fusion.key.body
                else { return }
                done.insert(fusion.key.head)
                done.insert(fusion.key.body)
            }
            return (done.count, finals.count)
        case .typePairs:
            let pairs = Set(graduated.map { fusion -> [PokemonType] in
                fusion.key.types.sorted { $0.rawValue < $1.rawValue }
            })
            return (pairs.count, Self.allTypePairs)
        case .legendaryGroups:
            let done = Self.legendaryGroupMembers.filter { group in
                graduated.contains { group.contains($0.key.head) || group.contains($0.key.body) }
            }
            return (done.count, Self.legendaryGroupMembers.count)
        case .firstShiny:
            return (graduated.contains(where: \.isShiny) ? 1 : 0, 1)
        }
    }
}

/// A link to a fusion's page where the Pokédex links name a Pokémon's by its collection id: Home's sprite of a fusion
/// raised (`PopoverNavigation.openDexLink`).
enum FusionLink {
    static let prefix = "fusion:"

    static func target(_ key: FusionKey) -> String? { FusionCatalog.code(key).map { "\(prefix)\($0)" } }

    static func key(_ target: String) -> FusionKey? {
        guard target.hasPrefix(prefix), let code = Int(target.dropFirst(prefix.count)) else { return nil }
        return FusionCatalog.key(code: code)
    }
}
