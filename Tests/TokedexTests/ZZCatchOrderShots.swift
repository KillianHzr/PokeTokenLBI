import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: the catch log's "Most caught" order, before (the previous comparator) and after (the app's sort),
/// drawn as rows with the app's sprites and Badge.
@MainActor
final class ZZCatchOrderShots: XCTestCase {
    func testRender() async throws {
        guard let dir = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("set PTB_SHOT_DIR") }
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        func caught(_ id: String, _ chain: [Int], _ hour: Double, released: Bool = false) -> DexEntry {
            var e = DexEntry(id: id, baseID: chain[0], finalID: chain.last!, chainOrder: chain, rarity: .common,
                             caughtAt: start.addingTimeInterval(hour * 3600))
            if released { e.releasedAt = e.caughtAt }
            return e
        }
        var dex: [DexEntry] = []
        for h in 1...6 { dex.append(caught("pidgeot\(h)", [16, 17, 18], Double(h))) }
        dex.append(caught("pidgey", [16], 7, released: true))
        for h in 8...10 { dex.append(caught("pidgeot\(h)", [16, 17, 18], Double(h))) }
        for h in 11...19 { dex.append(caught("seedot\(h)", [273], Double(h), released: true)) }
        var state = CompanionState()
        state.language = .en
        state.dex = dex
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("zzcatch-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: file)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: file)
        let ranks = store.dexCatchRanks, counts = store.dexCatchCounts
        let after = store.sortDexEntries(store.dexEntries, by: .countDesc)
        // The comparator before the fix: the species' count first.
        let before = store.dexEntries.sorted {
            let c0 = counts[$0.finalID] ?? 0, c1 = counts[$1.finalID] ?? 0
            if c0 != c1 { return c0 > c1 }
            if $0.finalID != $1.finalID { return $0.finalID < $1.finalID }
            return ($0.caughtAt ?? .distantPast) > ($1.caughtAt ?? .distantPast)
        }
        let names = [16: "Pidgey", 18: "Pidgeot", 273: "Seedot"]
        func row(_ e: DexEntry) -> some View {
            let label = store.l.dexDuplicate.uppercased() + " " + store.l.catchCount(ranks[e.id] ?? 1)
            return HStack(spacing: 10) {
                SpriteView(speciesID: e.finalID, size: 34, sameScale: true)
                Text(names[e.finalID] ?? "#\(e.finalID)").font(.callout.weight(.medium))
                Spacer(minLength: 4)
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(Color.secondary.opacity(0.14))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.06)))
        }
        for (name, list) in [("order-before", before), ("order-after", after)] {
            let rows: [DexEntry] = Array(list.prefix(6))
            let view = VStack(alignment: .leading, spacing: 6) {
                Text("Catch log · Most caught").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                ForEach(rows, id: \.id) { e in row(e) }
            }
            .padding(14)
            .frame(width: PopoverMetrics.contentWidth, alignment: .leading)
            .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
            .environment(\.colorScheme, .dark)
            let host = NSHostingView(rootView: view)
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.contentWidth, height: host.fittingSize.height)
            let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: host.frame.width, height: host.frame.height),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            for _ in 0..<3 { host.layoutSubtreeIfNeeded(); try await Task.sleep(nanoseconds: 1_200_000_000) }
            let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: rep)
            try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
            window.close()
        }
    }
}
