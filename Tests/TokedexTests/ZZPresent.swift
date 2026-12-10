import AppKit
import XCTest
@testable import Tokedex

/// Not committed: the dungeons' dioramas and French data for the friends' presentation page.
@MainActor
final class ZZPresent: XCTestCase {
    func testExport() throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_PRESENT_DIR"] else { throw XCTSkip("set PTB_PRESENT_DIR") }
        let l = L(.fr)
        var st = CompanionState(); st.installBaselineSet = true
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzpresent-\(UUID()).json")
        try JSONEncoder().encode(st).write(to: url)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: url)
        var rows: [[String: Any]] = []
        for id in DungeonID.allCases {
            let d = DungeonCatalog.dungeon(id)
            if !id.isChallenge, let image = DungeonSprites.image(id) {
                let rep = NSBitmapImageRep(cgImage: image)
                try XCTUnwrap(rep.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: out).appendingPathComponent("d-\(id.rawValue).png"))
            }
            let (size, rules) = store.teamRules(id)
            rows.append([
                "id": id.rawValue, "name": l.dungeonName(id), "tier": d.tier.rawValue, "team": size, "floors": d.floors,
                "rules": rules.map(l.dungeonRule), "types": d.themeTypes.map { l.typeName($0) },
                "cost": TokenFormatter.compact(id.isChallenge ? 0 : d.tier.cost(difficulty: store.growthDifficulty)),
                "unlocks": d.unlocks.map(l.dungeonUnlock), "bosses": Array(d.bosses.prefix(6)), "bossCount": d.bosses.count,
                "keys": store.keysToEnter(id),
                "wild": d.wild,
                "bossInfo": d.bosses.prefix(10).map { ["id": $0, "legendary": SpeciesInfo.all[$0]?.isLegendary ?? false,
                                                       "rarity": SpeciesInfo.lineRarity(of: $0).rawValue] },
                "wildRarity": Dictionary(d.wild.map { (String($0), SpeciesInfo.lineRarity(of: $0).rawValue) }, uniquingKeysWith: { a, _ in a }),
            ])
        }
        let data = try JSONSerialization.data(withJSONObject: ["dungeons": rows, "intro": l.dungeonsIntro], options: [.prettyPrinted, .sortedKeys])
        try data.write(to: URL(fileURLWithPath: out).appendingPathComponent("data.json"))
    }
}
