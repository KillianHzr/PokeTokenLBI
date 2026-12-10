import XCTest
@testable import Tokedex

/// Infinite Fusion's rules, checked against fusions of that game.
final class FusionRulesTests: XCTestCase {
    func testTypesTakeTheHeadsFirstAndTheBodysSecond() {
        // Umbreon head, Gyarados body: Dark, then Gyarados's Flying.
        XCTAssertEqual(FusionRules.types(head: [.dark], body: [.water, .flying]), [.dark, .flying])
        // A single-typed body gives its only type.
        XCTAssertEqual(FusionRules.types(head: [.grass, .poison], body: [.fire]), [.grass, .fire])
        // The body's second type repeating the head's: its first instead.
        XCTAssertEqual(FusionRules.types(head: [.flying], body: [.normal, .flying]), [.flying, .normal])
        // A Normal/Flying head counts as Flying (Pidgey's head on Charmander: Flying/Fire).
        XCTAssertEqual(FusionRules.types(head: [.normal, .flying], body: [.fire]), [.flying, .fire])
        // A species with itself keeps its types; a mono type stays single.
        XCTAssertEqual(FusionRules.types(head: [.fire], body: [.fire]), [.fire])
        XCTAssertEqual(FusionRules.types(head: [.water, .flying], body: [.water, .flying]), [.water, .flying])
    }

    func testStatsLeanOnTheHeadForSpecialAndOnTheBodyForPhysical() {
        let bulbasaur = [45, 49, 49, 65, 65, 45], charmander = [39, 52, 43, 60, 50, 65]
        // HP, Sp. Atk, Sp. Def: 2/3 head + 1/3 body; Attack, Defense, Speed: 2/3 body + 1/3 head, integer parts.
        XCTAssertEqual(FusionRules.baseStats(head: bulbasaur, body: charmander), [43, 50, 44, 63, 59, 58])
        XCTAssertEqual(FusionRules.baseStats(head: bulbasaur, body: bulbasaur), [45, 48, 48, 64, 64, 45],
                       "the game rounds each third down, so a self-fusion can lose a point")
    }

    func testNamesJoinTheHeadsStartAndTheBodysEnd() {
        XCTAssertEqual(FusionRules.name(head: "Bulbasaur", body: "Charmander",
                                        headSplit: ("Bulba", "saur"), bodySplit: ("Char", "mander")), "Bulbamander")
        XCTAssertEqual(FusionRules.name(head: "Bulbizarre", body: "Salamèche"), "Bulbimèche")
        XCTAssertEqual(FusionRules.name(head: "フシギダネ", body: "ヒトカゲ"), "フシギカゲ")
        XCTAssertEqual(FusionRules.name(head: "Pikachu", body: "Ursaring",
                                        headSplit: ("Pika", "chu"), bodySplit: ("Ursa", "ring")), "Pikaring")
        XCTAssertEqual(FusionRules.name(head: "Ab", body: "Cd"), "AbCd", "too short to cut: whole names")
    }

    /// A fusion meets the badges with its own types: Charmander's head on Ivysaur's body is Fire/Poison, weak to
    /// Psychic through its Poison half, which Charmander alone is not.
    func testAFusionsWeaknessesAreItsTypes() {
        let types = FusionKey(head: 4, body: 2).types
        XCTAssertEqual(types, [.fire, .poison])
        XCTAssertTrue(PokemonTypeData.isWeak(to: .ground, types: types))
        XCTAssertFalse(PokemonTypeData.isWeak(to: .grass, types: types))
        XCTAssertTrue(PokemonTypeData.isWeak(to: .psychic, types: types), "the Poison half")
        XCTAssertFalse(PokemonTypeData.isWeak(to: .psychic, speciesID: 4, form: nil), "Charmander alone is not")
    }

    func testTheSameLetterIsNotDoubledWhereTheHalvesMeet() {
        XCTAssertEqual(FusionRules.name(head: "x", body: "y", headSplit: ("Pika", "chu"), bodySplit: ("Bulba", "asaur")),
                       "Pikasaur")
    }
}
