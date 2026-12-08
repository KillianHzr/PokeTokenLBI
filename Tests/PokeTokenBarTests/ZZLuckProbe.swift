import AppKit
import SwiftUI
import XCTest
@testable import PokeTokenBar

/// Not committed: the new Luck on a copy of the owner's save (PTB_SAVE_COPY), its time, its numbers and its renders.
@MainActor
final class ZZLuckProbe: XCTestCase {
    private func shot<V: View>(_ view: V, height: CGFloat, name: String, out: String) async throws {
        let size = NSSize(width: PopoverMetrics.width, height: height)
        let host = NSHostingView(rootView: view
            .frame(width: size.width, height: size.height)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, .dark))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        window.orderFront(nil)
        try await Task.sleep(for: .seconds(3))
        host.layoutSubtreeIfNeeded()
        let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            .write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
        window.close()
    }

    func testLuck() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"] else { throw XCTSkip("no copy") }
        let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzluck-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        print("LUCK journal saved=\(store.state.dungeons.luckDraws != nil) lines=\(store.luckJournal.count) "
              + "history=\(store.state.dungeons.history.count)")
        for kind in LuckDrawKind.allCases {
            let lines = store.luckJournal.filter { $0.kind == kind }
            guard !lines.isEmpty else { continue }
            print("LUCK draw \(kind.rawValue) trials=\(lines.reduce(0) { $0 + $1.trials }) hits=\(lines.reduce(0) { $0 + $1.hits }) "
                  + "expected=\(lines.reduce(0) { $0 + Double($1.trials) * $1.odds })")
        }
        let started = Date()
        await store.loadHatchLuck()
        let luck = try XCTUnwrap(store.hatchLuck)
        print("LUCK time \(Date().timeIntervalSince(started))s hatches=\(luck.hatches.count) steps=\(luck.steps.count)")
        if let index = store.hatchIndex {
            let inputs = store.luckInputs
            let replay = Date()
            _ = HatchLuck(entries: inputs.entries, includesActive: store.state.active != nil, today: store.state, index: index,
                          draws: inputs.draws, expeditions: inputs.expeditions, now: Date(), players: 1)
            print("LUCK replay alone \(Date().timeIntervalSince(replay))s")
        }
        print("LUCK score \(luck.score) families \(luck.families)")
        for result in luck.criteria {
            print("LUCK criterion \(result.criterion.rawValue) \(Int((result.percentile * 100).rounded()))% hits=\(result.hits) "
                  + "expected=\(result.expected) tiers=\(result.tiers.map { "\($0.rarity):\($0.hits)/\($0.expected)" }) "
                  + "ivs=\(String(describing: result.averageIVs)) since=\(String(describing: result.sinceLast))")
        }
        if let recent = luck.recent {
            print("LUCK recent \(recent.score) hatches=\(recent.hatchCount) days=\(recent.journalDays) families \(recent.families)")
        }
        for h in luck.highlights {
            print("LUCK highlight \(h.criterion.rawValue) odds=\(h.odds) hatch=\(String(describing: h.hatch.map { luck.hatches[$0].entry.baseID })) "
                  + "draw=\(String(describing: h.draw)) date=\(String(describing: h.date))")
        }
        guard let out else { return }
        let nav = PopoverNavigation()
        nav.showingLuck = true
        let screen = { LuckScreen(store: store, nav: nav) {} }
        nav.luckTab = .summary
        try await shot(screen(), height: 540, name: "luck-summary.png", out: out)
        nav.luckTab = .curves
        try await shot(screen(), height: 540, name: "luck-curves.png", out: out)
        let card = LuckCard(store: store, luck: luck, period: luck.period, recent: false) { entry, id in
            store.language.resolveName(entry.names?[id] ?? [:]) ?? "#\(id)"
        }
        try await shot(card.padding(CatchBanner.margin), height: 520, name: "luck-card.png", out: out)
    }
}
