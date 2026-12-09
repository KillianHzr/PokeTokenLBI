import Foundation

/// One fusion: a head species and a body species, each in a form or not. The head gives the face and the special
/// stats, the body the shape and the physical stats, as in Infinite Fusion. Bulbasaur's head on Charmander's body is
/// another fusion than the reverse, and a species fused with itself is one too.
struct FusionKey: Codable, Hashable, Sendable {
    var head: Int
    var headForm: PokemonForm?
    var body: Int
    var bodyForm: PokemonForm?

    init(head: Int, headForm: PokemonForm? = nil, body: Int, bodyForm: PokemonForm? = nil) {
        self.head = head
        self.headForm = headForm
        self.body = body
        self.bodyForm = bodyForm
    }
}

/// Infinite Fusion's rules (`Data/Scripts/048_Fusion/FusedSpecies.rb`, version 6.2.4), so that a fusion here has the
/// types and stats a player of that game expects.
enum FusionRules {
    /// The head's first type (Flying for a Normal/Flying head, which would otherwise be plain Normal), then the body's
    /// second type, or its first when it has one type or its second repeats the head's.
    static func types(head: [PokemonType], body: [PokemonType]) -> [PokemonType] {
        guard let headFirst = head.first, let bodyFirst = body.first else { return head.isEmpty ? body : head }
        let first = head.count > 1 && headFirst == .normal && head[1] == .flying ? PokemonType.flying : headFirst
        var second = body.count > 1 ? body[1] : bodyFirst
        if second == first { second = bodyFirst }
        return second == first ? [first] : [first, second]
    }

    /// Base stats in PokéAPI's order (HP, Attack, Defense, Sp. Atk, Sp. Def, Speed): two thirds of the dominant
    /// parent's and a third of the other's, the head ruling HP and the special stats, the body the physical ones and
    /// Speed. Integer arithmetic, as the game rounds.
    static func baseStats(head: [Int], body: [Int]) -> [Int] {
        guard head.count == 6, body.count == 6 else { return head.count == 6 ? head : body }
        func fused(_ dominant: Int, _ other: Int) -> Int { (2 * dominant) / 3 + other / 3 }
        return (0..<6).map { stat in
            let headRules = stat == 0 || stat == 3 || stat == 4
            return headRules ? fused(head[stat], body[stat]) : fused(body[stat], head[stat])
        }
    }

    /// The start of the head's name and the end of the body's. `split` gives a name's two halves where a hand-made cut
    /// exists (Infinite Fusion's, in English); other names are cut at a syllable near their middle. A letter where the
    /// halves meet is not doubled ("Bulba" and "asaur" would give "Bulbasaur", not "Bulbaasaur").
    static func name(head: String, body: String, headSplit: (String, String)? = nil,
                     bodySplit: (String, String)? = nil) -> String {
        var prefix = headSplit?.0 ?? halves(of: head).0
        let suffix = bodySplit?.1 ?? halves(of: body).1
        if let last = prefix.last, let first = suffix.first, String(last).lowercased() == String(first).lowercased() {
            prefix.removeLast()
        }
        return prefix + suffix
    }

    /// A name cut in two near its middle: in an alphabet with vowels, just before a consonant that follows a vowel
    /// (Bulbi|zarre, Sala|mèche); in kana or hangul, in the middle (each sign is a syllable).
    static func halves(of name: String) -> (String, String) {
        let letters = Array(name)
        guard letters.count > 2 else { return (name, name) }
        let middle = (letters.count + 1) / 2
        let vowels = Set("aeiouyàâäéèêëîïôöùûüAEIOUYÉÈаеёиоуыэюяАЕЁИОУЫЭЮЯ")
        let hasVowels = letters.contains { vowels.contains($0) }
        guard hasVowels else { return (String(letters[..<middle]), String(letters[(letters.count / 2)...])) }
        let cuts = (2...(letters.count - 2)).filter { i in
            vowels.contains(letters[i - 1]) && letters[i].isLetter && !vowels.contains(letters[i])
        }
        let cut = cuts.min { abs($0 - middle) < abs($1 - middle) } ?? middle
        return (String(letters[..<cut]), String(letters[cut...]))
    }
}
