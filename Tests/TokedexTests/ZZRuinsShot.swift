import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: the Ruins of Alph's card once every legendary and mythical is owned, for the PR.
@MainActor
final class ZZRuinsShot: XCTestCase {
    func testClosedRuinsCard() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        var st = CompanionState()
        st.language = .fr
        st.installBaselineSet = true
        st.dex = (1...1025).map { id in
            DexEntry(baseID: id, finalID: id, chainOrder: [id],
                     rarity: SpeciesGoal.legendaries.contains(id) ? .legendary : .common, caughtAt: nil)
        }
        st.inventory = [ItemKind.treasureMap.rawValue: 1]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zzruins-\(UUID()).json")
        try JSONEncoder().encode(st).write(to: url)
        let store = CompanionStore(provider: StubProvider(value: EvoLine(baseID: 16, tree: EvoNode(speciesID: 16, children: []),
                                                                         rarity: .common, names: [:])),
                                   fileURL: url, rng: SeededRNG(seed: 3), difficulty: 0.1)
        print("RUINS open=\(store.isDungeonOpen(.ruinsOfAlph)) unmet=\(store.unmetUnlocks(.ruinsOfAlph))")
        let width = PopoverMetrics.width
        let host = NSHostingView(rootView: DungeonCard(store: store, id: .ruinsOfAlph) {}
            .padding(PopoverMetrics.padding)
            .frame(width: width)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, .dark))
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        window.orderFront(nil)
        try await Task.sleep(for: .seconds(2))
        host.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            .write(to: URL(fileURLWithPath: out).appendingPathComponent("ruins-closed.png"))
        window.close()
    }
}
