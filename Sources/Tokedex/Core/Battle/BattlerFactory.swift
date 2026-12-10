import Foundation

extension BattlerSpec {
    /// A battler from the species' table (`SpeciesBattleTable`): its stats at `level` with these IVs and nature, its
    /// first ability unless one is given, its loop unless one is given. Nil for a species the table lacks.
    static func make(id: String, speciesID: Int, form: PokemonForm? = nil, level: Int, ivs: [Int] = Array(repeating: 31, count: 6),
                     evs: [Int] = [], nature: PokemonNature? = nil, ability: String? = nil, moves: [String]? = nil,
                     isShiny: Bool = false, isBoss: Bool = false, hpFactor: Double = 1, statFactor: Double = 1) -> BattlerSpec? {
        guard let data = SpeciesBattleTable.data(speciesID: speciesID, form: form) else { return nil }
        var stats = BattleStats.computed(base: data.baseStats, ivs: ivs, evs: evs, level: level, nature: nature, speciesID: speciesID)
        if hpFactor != 1 || statFactor != 1 { stats = stats.scaled(hp: hpFactor, stats: statFactor) }
        let loop = (moves ?? data.loop).filter { MoveTable.move($0) != nil }
        var spec = BattlerSpec(id: id, speciesID: speciesID, form: form, level: level,
                               types: PokemonTypeData.types(forSpeciesID: speciesID, form: form).isEmpty
                                   ? data.types : PokemonTypeData.types(forSpeciesID: speciesID, form: form),
                               stats: stats, hp: stats.hp, ability: ability ?? data.abilities.first?.slug,
                               moves: loop.isEmpty ? ["struggle"] : Array(loop.prefix(4)), isShiny: isShiny, isBoss: isBoss)
        spec.hiddenPowerType = BattlerSpec.hiddenPowerType(ivs: ivs)
        return spec
    }

    /// A fusion's battler (Infinite Fusion's rules, `FusionRules`): its stats from both halves' base stats, its own
    /// types, the head's first ability unless one is given, a loop from both halves' moves unless one is given. Its
    /// species is its body's, whose shape and weight it has. Nil when either half is missing from the table.
    static func make(id: String, fusion: FusionKey, level: Int, ivs: [Int] = Array(repeating: 31, count: 6),
                     nature: PokemonNature? = nil, ability: String? = nil, moves: [String]? = nil,
                     isShiny: Bool = false, isBoss: Bool = false, hpFactor: Double = 1,
                     statFactor: Double = 1) -> BattlerSpec? {
        guard let head = SpeciesBattleTable.data(speciesID: fusion.head, form: fusion.headForm),
              let body = SpeciesBattleTable.data(speciesID: fusion.body, form: fusion.bodyForm) else { return nil }
        let base = FusionRules.baseStats(head: head.baseStats, body: body.baseStats)
        var stats = BattleStats.computed(base: base, ivs: ivs, evs: [], level: level, nature: nature, speciesID: fusion.body)
        if hpFactor != 1 || statFactor != 1 { stats = stats.scaled(hp: hpFactor, stats: statFactor) }
        let loop = (moves ?? FusionMoves.loop(head: head, body: body)).filter { MoveTable.move($0) != nil }
        var spec = BattlerSpec(id: id, speciesID: fusion.body, form: fusion.bodyForm, level: level, types: fusion.types,
                               stats: stats, hp: stats.hp, ability: ability ?? head.abilities.first?.slug,
                               moves: loop.isEmpty ? ["struggle"] : Array(loop.prefix(4)), isShiny: isShiny, isBoss: isBoss)
        spec.hiddenPowerType = BattlerSpec.hiddenPowerType(ivs: ivs)
        spec.fusion = fusion
        return spec
    }
}

/// A fusion's moves: both halves' (Infinite Fusion's `calculate_moveset`, the body's first).
enum FusionMoves {
    /// A fusion as the battle table would list it: fused base stats, its types, both halves' abilities (the head's
    /// first), moves and loop, the body's weight.
    static func battleData(_ key: FusionKey) -> SpeciesBattleData? {
        guard let head = SpeciesBattleTable.data(speciesID: key.head, form: key.headForm),
              let body = SpeciesBattleTable.data(speciesID: key.body, form: key.bodyForm) else { return nil }
        return SpeciesBattleData(pokemonID: body.pokemonID, speciesID: key.body,
                                 baseStats: FusionRules.baseStats(head: head.baseStats, body: body.baseStats),
                                 types: key.types, abilities: head.abilities + body.abilities,
                                 loop: loop(head: head, body: body), pool: pool(head: head, body: body), weight: body.weight)
    }

    /// The pool a fusion's moves are chosen from.
    static func pool(head: SpeciesBattleData, body: SpeciesBattleData) -> [String] {
        var seen = Set<String>()
        return (body.pool + head.pool).filter { seen.insert($0).inserted }
    }

    /// Its default loop: the halves' loops taken in turn, the body's first.
    static func loop(head: SpeciesBattleData, body: SpeciesBattleData) -> [String] {
        var seen = Set<String>(), out: [String] = []
        for i in 0..<max(head.loop.count, body.loop.count) {
            let pair = [i < body.loop.count ? body.loop[i] : nil, i < head.loop.count ? head.loop[i] : nil]
            for move in pair.compactMap({ $0 }) where seen.insert(move).inserted {
                out.append(move)
            }
        }
        return out
    }
}
