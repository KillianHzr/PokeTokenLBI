import AppKit
import SwiftUI
import XCTest
@testable import PokeTokenBar

/// Issue #205: a six-place dungeon's team cards, each member of two types, were wider than the popover (two type badges
/// side by side are 54 pt, a sixth of the row 49): the whole team screen lost its margins.
@MainActor
final class TeamMemberRowWidthTests: XCTestCase {
    func testSixDualTypeCardsFitThePopover() throws {
        // Charizard, Venusaur, Gyarados, Butterfree, Pidgeot, Dragonite.
        let ids = [6, 3, 130, 12, 18, 149]
        XCTAssertTrue(ids.allSatisfy { PokemonTypeData.types(forSpeciesID: $0, form: nil).count == 2 }, "two types each")
        let dex = ids.map { id -> DexEntry in
            var entry = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common, caughtAt: Date())
            entry.id = "e\(id)"
            return entry
        }
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = "d"
        st.claimedTodayTokensByProvider = ["test": 0]
        st.language = .fr
        st.dex = dex
        st.active = MonState(baseID: 16, pathIDs: [16, 17, 18], stageIndex: 0, usedAtStage: 0, rarity: .common, totalForms: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("team-row-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let store = CompanionStore(provider: StubProvider(value: EvoLine(baseID: 16, tree: EvoNode(speciesID: 16, children: []),
                                                                         rarity: .common, names: [:])),
                                   fileURL: url)
        let row = TeamMemberRow(store: store, picked: dex, size: 6, dungeon: nil, team: .constant(dex.map(\.id)),
                                focus: .constant(nil), editingSlot: .constant(nil))
        // The popover's content, less the team card's padding (`DungeonTeamScreen`, 8 pt a side).
        let room = PopoverMetrics.contentWidth - 16
        let size = NSHostingController(rootView: row).sizeThatFits(in: CGSize(width: room, height: 400))
        XCTAssertLessThanOrEqual(size.width, room, "six cards fit the row")
        XCTAssertGreaterThan(size.height, 0)
    }
}
