import XCTest
@testable import Tokedex

/// Not committed: replays the saved expeditions' battles and prints each entry of the player's side with the bench's
/// matchup scores against the foe in front (2026-11-09, the owner's report of a Fire Pokémon sent at Water foes).
final class ZZSwitchProbe: XCTestCase {
    func testProbe() throws {
        let env = ProcessInfo.processInfo.environment
        guard let path = env["PTB_PROBE_SAVE"] else { throw XCTSkip("set PTB_PROBE_SAVE") }
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        func name(_ id: Int) -> String { "\(id)" }
        for record in state.dungeons.history.suffix(Int(env["PTB_PROBE_RUNS"] ?? "") ?? 1) {
            print("PROBE ===== \(record.dungeon.rawValue) won=\(record.won)")
            for entry in record.log ?? [] {
                guard case .battle(let battle) = entry.kind else { continue }
                let outcome = BattleEngine.run(battle.setup)
                let specs = battle.setup.sides.flatMap { $0.battlers }
                func spec(_ id: String) -> BattlerSpec? { specs.first { $0.id == id } }
                func label(_ id: String) -> String {
                    guard let s = spec(id) else { return id }
                    return "\(s.speciesID)[\(s.types.map(\.rawValue).joined(separator: "/"))]"
                }
                print("PROBE -- floor \(entry.floor) \(battle.kind) won=\(battle.won) mine=\(battle.setup.sides[0].battlers.map { label($0.id) }) foes=\(battle.setup.sides[1].battlers.map { label($0.id) })")
                var front: [Int: String] = [:]
                var fainted: Set<String> = []
                for timed in outcome.events {
                    switch timed.event {
                    case .enter(let side, let slot, let id):
                        front[side] = id
                        if side == 0, let foe = front[1], let foeSpec = spec(foe) {
                            let bench = battle.setup.sides[0].battlers.filter { $0.id != id && !fainted.contains($0.id) && $0.id != front[0] }
                            let scores = ([spec(id)!] + bench).map { "\(label($0.id))=\(String(format: "%.3f", BattleMatchup.score($0, against: foeSpec)))" }
                            print("PROBE t=\(timed.time) IN \(label(id)) vs \(label(foe)) | \(scores.joined(separator: " "))")
                        } else {
                            print("PROBE t=\(timed.time) \(side == 0 ? "IN" : "FOE") \(label(id)) slot \(slot)")
                        }
                    case .faint(let id):
                        fainted.insert(id)
                        print("PROBE t=\(timed.time) KO \(label(id))")
                    case .leave(let id):
                        print("PROBE t=\(timed.time) LEAVE \(label(id))")
                    default: break
                    }
                }
            }
        }
    }
}
