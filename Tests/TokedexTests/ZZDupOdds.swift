import XCTest
@testable import Tokedex

/// Not committed: the share of an egg's draws that lands on a complete line (a 100% duplicate), at divisors 2, 3, 4.
@MainActor
final class ZZDupOdds: XCTestCase {
    func testDuplicateOdds() throws {
        let env = ProcessInfo.processInfo.environment
        guard let savePath = env["PTB_SAVE"], let indexPath = env["PTB_INDEX"] else { throw XCTSkip("set PTB_SAVE and PTB_INDEX") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: savePath)))
        struct Index: Decodable { let entries: [BaseSpecies] }
        let index = try JSONDecoder().decode(Index.self, from: Data(contentsOf: URL(fileURLWithPath: indexPath))).entries
        let items = Set(ItemKind.drawItems.filter { (state.inventory[$0.rawValue] ?? 0) > 0 })
        let draw = HatchDraw(collection: state, items: items)
        let graduated = GraduatedForms(state.dex, includingReleased: !draw.rules.has(.graduatedForms))
        print("DUP items: \(items.map(\.rawValue).sorted()) index \(index.count)")
        let eggs: [(String, CompanionStore.EggSpec)] = [("plain", .init()), ("uncommon+", .init(tier: .uncommon)),
                                                         ("rare+", .init(tier: .rare)), ("legendary egg", .init(legendaryEgg: true))]
        for (name, egg) in eggs {
            let pool = draw.hatchPool(index, egg: egg)
            func complete(_ id: Int) -> Bool {
                draw.rules.has(.completeLines)
                    ? state.isLineComplete(baseID: id, forms: draw.rules.rollableForms(baseID: id), graduated: graduated)
                    : state.hasCollectedFinal(forBaseID: id)
            }
            let total = Double(pool.reduce(0) { $0 + $1.weight })
            let done = Double(pool.filter { complete($0.base.id) }.reduce(0) { $0 + $1.weight })
            let lines = pool.filter { complete($0.base.id) }.count
            var text = "DUP \(name): \(pool.count) lines, \(lines) complete"
            for d in [2.0, 3.0, 4.0] {
                let c = done * 2 / d
                text += String(format: " | ÷%.0f: %.1f%%", d, 100 * c / (total - done + c))
            }
            print(text)
        }
    }
}
