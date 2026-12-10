import XCTest
@testable import Tokedex

final class ZZMoveProbeTests: XCTestCase {
    func testWhichMovesDoNothing() throws {
        guard ProcessInfo.processInfo.environment["PTB_PROBE"] != nil else { throw XCTSkip("probe") }
        let all = MoveTable.all.values
        let none = all.filter { !$0.hasEffect }.sorted { $0.slug < $1.slug }
        print("PROBE total=\(all.count) damaging=\(all.filter(\.isDamaging).count) noEffect=\(none.count)")
        let kinds = Dictionary(grouping: none) { "\(BattleSimulation.statusKind($0))" }
        for (k, v) in kinds.sorted(by: { $0.value.count > $1.value.count }) {
            print("PROBE kind=\(k) n=\(v.count): \(v.map(\.slug).joined(separator: ","))")
        }
        let zero = all.filter { $0.isDamaging && $0.power == 0 }.map(\.slug).sorted()
        print("PROBE zeroPower n=\(zero.count): \(zero.joined(separator: ","))")
        let special = ["counter", "mirror-coat", "metal-burst", "bide", "hidden-power", "transform", "sketch", "mimic",
                       "metronome", "fly", "dig", "dive", "bounce", "phantom-force", "shadow-force", "solar-beam", "hyper-beam",
                       "u-turn", "volt-switch", "baton-pass", "substitute", "harden", "splash", "teleport", "seismic-toss",
                       "endeavor", "super-fang", "outrage", "rollout", "fake-out", "sucker-punch", "focus-punch", "future-sight"]
        for slug in special {
            if let m = MoveTable.move(slug) {
                print("PROBE move=\(slug) damaging=\(m.isDamaging) power=\(m.power) effect=\(m.hasEffect) kind=\(BattleSimulation.statusKind(m))")
            } else { print("PROBE move=\(slug) MISSING") }
        }
    }
}
