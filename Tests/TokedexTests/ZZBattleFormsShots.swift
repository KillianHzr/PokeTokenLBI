import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: the Battle Forms screen and the Pokédex header on a copy of the owner's save (PTB_SAVE_COPY).
@MainActor
final class ZZBattleFormsShots: XCTestCase {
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

    func testBattleFormsScreen() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"],
              let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzforms-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        print("FORMS won \(store.dungeonProgress.battleForms.sorted())")
        for form in BattleForms.all + BattleForms.extras {
            _ = await SpriteLoader.image(speciesID: form.speciesID, shiny: false, form: form.form)
        }
        for key in store.dungeonProgress.battleForms {
            guard let form = BattleForms.form(key: key) else { continue }
            let resource = PokemonNameResource(kind: .pokemonSpecies, name: String(form.speciesID))
            _ = await PokemonNameDisplayStore.shared.load(resource, provider: PokemonNameClient.shared)
        }
        for wonOnly in [false, true] {
            let screen = BattleFormsScreen(store: store, wonOnly: .constant(wonOnly), onBack: {}, onOpen: { _, _ in })
            try await shot(screen, height: 520, name: "forms-\(wonOnly ? "won" : "all").png", out: out)
        }
        let nav = PopoverNavigation()
        nav.tab = .collection
        try await shot(CollectionView(store: store, navigation: nav), height: 520, name: "dex-header.png", out: out)
    }
}
