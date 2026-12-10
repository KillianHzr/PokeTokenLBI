import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: issue #181, a dungeon's page in the Pokémon page's look, two concepts on a copy of the owner's save
/// (PTB_SAVE_COPY), into PTB_SHOT_DIR.
@MainActor
final class ZZDungeonPageMockupsTests: XCTestCase {
    func testRenderDungeonPageConcepts() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzpage-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        for id in [DungeonID.mtMoon, .ceruleanCave] {
            let dungeon = DungeonCatalog.dungeon(id)
            for species in dungeon.bosses + dungeon.wild { _ = await SpriteLoader.image(speciesID: species) }
            let shots: [(String, AnyView)] = [
                ("A", AnyView(PageA(store: store, id: id))),
                ("B-boss", AnyView(PageB(store: store, id: id, tab: 0))),
                ("B-loot", AnyView(PageB(store: store, id: id, tab: 1))),
                ("B-floors", AnyView(PageB(store: store, id: id, tab: 2))),
            ]
            for (name, view) in shots {
                let renderer = ImageRenderer(content: view
                    .frame(width: PopoverMetrics.scrollContentWidth)
                    .padding(PopoverMetrics.padding)
                    .background(Color(nsColor: .windowBackgroundColor))
                    .environment(\.colorScheme, .dark))
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.cgImage)
                try XCTUnwrap(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: out).appendingPathComponent("\(id.rawValue)-\(name).png"))
            }
        }
    }
}

@MainActor
final class ZZDungeonPageBuiltTests: XCTestCase {
    /// The page as built, from the save, at three places of its scroll.
    func testRenderBuiltDungeonPage() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        state.language = .fr
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzbuilt-\(UUID()).json")
        try JSONEncoder().encode(state).write(to: copy)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
        for id in [DungeonID.mtMoon, .ceruleanCave, .victoryRoad] {
            let dungeon = DungeonCatalog.dungeon(id)
            for species in dungeon.bosses + dungeon.wild.prefix(16) { _ = await SpriteLoader.image(speciesID: species) }
            let size = NSSize(width: PopoverMetrics.width, height: 520)
            let host = NSHostingView(rootView: DungeonDetailScreen(store: store, nav: PopoverNavigation(), id: id, onBack: {}, onPrepare: {})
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
            try await Task.sleep(for: .seconds(2))
            func scrollView(_ view: NSView) -> NSScrollView? {
                if let s = view as? NSScrollView { return s }
                for sub in view.subviews { if let s = scrollView(sub) { return s } }
                return nil
            }
            for (i, share) in [0.0, 0.5, 1.0].enumerated() {
                if let scroll = scrollView(host), let doc = scroll.documentView {
                    let maxY = max(0, doc.frame.height - scroll.contentView.bounds.height)
                    scroll.contentView.scroll(to: NSPoint(x: 0, y: doc.isFlipped ? maxY * share : maxY * (1 - share)))
                    scroll.reflectScrolledClipView(scroll.contentView)
                }
                try await Task.sleep(for: .milliseconds(600))
                host.layoutSubtreeIfNeeded()
                let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
                host.cacheDisplay(in: host.bounds, to: bitmap)
                try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: out).appendingPathComponent("built-\(id.rawValue)-\(i).png"))
            }
            window.close()
        }
    }
}

// MARK: Shared pieces, the Pokémon page's: a hero card, then cards under small capital titles

@MainActor
private enum PagePieces {
    static func title(_ text: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text.uppercased()).font(.system(size: 10, weight: .bold, design: .rounded)).tracking(0.6).foregroundStyle(.secondary)
            Spacer(minLength: 4)
            if let trailing { Text(trailing).font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
        }
    }

    static func topBar(_ store: CompanionStore) -> some View {
        HStack {
            Label(store.l.back, systemImage: "chevron.left").foregroundStyle(Design.actionColor)
            Spacer()
        }
    }

    /// The dungeon as the Pokémon's identity: its diorama large, its tier, name, types, what it is.
    static func hero(_ store: CompanionStore, _ id: DungeonID) -> some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let wins = store.dungeonProgress.wins(id)
        let (size, _) = store.teamRules(id)
        return HStack(spacing: 14) {
            DungeonIcon(id: id, size: 92, animated: false)
                .frame(width: 100, height: 100)
                .background(alignment: .bottom) {
                    Ellipse().fill(Color.black.opacity(0.22)).frame(width: 70, height: 12).blur(radius: 2)
                }
            VStack(alignment: .leading, spacing: 5) {
                Badge("T\(dungeon.tier.rawValue)", tint: .secondary).fixedSize()
                Text(l.dungeonName(id)).font(.system(size: 18, weight: .bold, design: .rounded))
                    .lineLimit(2).minimumScaleFactor(0.85)
                HStack(spacing: 3) {
                    ForEach(dungeon.themeTypes, id: \.self) { type in
                        Badge(l.typeName(type).uppercased(), tint: .type(type)).fixedSize()
                    }
                }
                Text("\(dungeon.floors) étages · \(l.dungeonTeamSize(size))").font(.caption).foregroundStyle(.secondary)
                if wins > 0 {
                    Label("Fini ×\(wins)", systemImage: "checkmark.seal.fill").font(.caption.weight(.semibold))
                        .foregroundStyle(Design.actionColor)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .heroCard(colors: DungeonCard.colors(id))
    }

    /// The bosses as the evolution line shows a family: a portrait each, whole once caught here, its name under it.
    static func bosses(_ store: CompanionStore, _ id: DungeonID) -> some View {
        let dungeon = DungeonCatalog.dungeon(id)
        let slots = BossSlots(store: store, id: id, dungeon: dungeon, size: 44, shownAtMost: 8)
        let caught = dungeon.bosses.filter { store.dungeonProgress.caughtInDungeon(id, $0) }.count
        return VStack(alignment: .leading, spacing: 8) {
            title("Boss", trailing: "\(caught)/\(dungeon.bosses.count) capturés")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 8) {
                ForEach(Array(slots.slots.enumerated()), id: \.offset) { _, slot in
                    VStack(spacing: 3) {
                        slot.view(size: 44, language: store.language)
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(Color.black.opacity(0.18)))
                        if case .met(let species, let beaten, _) = slot {
                            Image(systemName: beaten ? "checkmark.circle.fill" : "eye.fill").font(.system(size: 10))
                                .foregroundStyle(beaten ? Design.actionColor : .secondary)
                            Text(store.dexSpecies.first { $0.id == species }?.name ?? "???").font(.system(size: 10, weight: .semibold))
                                .lineLimit(1).minimumScaleFactor(0.7)
                        } else {
                            Text("Pas encore vu").font(.system(size: 9)).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .designCard()
    }

    /// What it gives as the Bag shows items: an icon each, its name, how much or how often.
    static func loot(_ store: CompanionStore, _ id: DungeonID) -> some View {
        let l = store.l
        let tier = DungeonCatalog.dungeon(id).tier
        let candies = ExpeditionEngine.candyRange(tier)
        let items = ExpeditionEngine.itemTable(tier).reduce(into: [ItemKind]()) { if !$0.contains($1) { $0.append($1) } }
        let eggs = ExpeditionEngine.chestEggOdds(tier)
        let extras = CompanionStore.victoryExtraOdds(tier)
        var tiles: [(ItemKind, String)] = [(.rareCandy, "\(candies.lowerBound) à \(candies.upperBound)")]
        tiles += eggs.map { ($0.egg, l.oddsPercent(Double($0.perMille) / 10)) }
        tiles += extras.map { ($0.item, l.oddsPercent($0.percent) + " boss") }
        return VStack(alignment: .leading, spacing: 8) {
            title("Butin")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { _, tile in
                    VStack(spacing: 3) {
                        ItemIconView(kind: tile.0, size: 26)
                        Text(l.itemName(tile.0)).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(tile.1).font(.system(size: 10)).foregroundStyle(.secondary).monospacedDigit()
                    }
                    .padding(.vertical, 6).frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.16)))
                }
            }
            title("Dans les coffres")
            HStack(spacing: 8) {
                ForEach(items.prefix(7), id: \.self) { kind in ItemIconView(kind: kind, size: 24).hoverTip(l.itemName(kind)) }
            }
            Label("1re victoire : butin doublé", systemImage: "star.fill").font(.caption.weight(.semibold))
                .foregroundStyle(Color.yellow)
        }
        .designCard()
    }

    /// The floors: the two paths and what changes, the odds folded away.
    static func floors(_ store: CompanionStore, _ id: DungeonID, open: Bool) -> some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let safe = ExpeditionEngine.eventOdds(tier: dungeon.tier, risky: false)
        let risky = ExpeditionEngine.eventOdds(tier: dungeon.tier, risky: true)
        return VStack(alignment: .leading, spacing: 8) {
            title("Étages", trailing: "\(dungeon.floors)")
            HStack(spacing: 6) {
                pathPill(l.dungeonPath(risky: false), "dé 1 à 3", "dice", Design.actionColor)
                pathPill(l.dungeonPath(risky: true), "dé 4 à 6 · ×1,4 combats", "dice.fill", .readableOrange)
            }
            if open {
                Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 3) {
                    ForEach(Array(safe.enumerated()), id: \.offset) { i, item in
                        GridRow {
                            Text(l.dungeonEventName(item.kind)).font(.caption)
                            Text(l.oddsPercent(item.percent)).font(.caption).monospacedDigit().foregroundStyle(Design.actionColor)
                            Text(l.oddsPercent(risky[i].percent)).font(.caption).monospacedDigit().foregroundStyle(Color.readableOrange)
                        }
                    }
                }
            } else {
                Label("Voir les chances de chaque étage", systemImage: "chevron.down").font(.caption.weight(.semibold))
                    .foregroundStyle(Design.actionColor)
            }
        }
        .designCard()
    }

    private static func pathPill(_ name: String, _ detail: String, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.system(size: 11, weight: .bold))
                Text(detail).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 9).fill(color.opacity(0.14)))
    }

    static func wild(_ store: CompanionStore, _ id: DungeonID) -> some View {
        let dungeon = DungeonCatalog.dungeon(id)
        return VStack(alignment: .leading, spacing: 8) {
            title("Pokémon sauvages", trailing: "\(dungeon.wild.count)")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 8), spacing: 4) {
                ForEach(dungeon.wild.prefix(16), id: \.self) { species in SpriteView(speciesID: species, size: 32, sameScale: true) }
            }
            if dungeon.wild.count > 16 {
                Text("+\(dungeon.wild.count - 16) autres").font(.caption).foregroundStyle(.secondary)
            }
        }
        .designCard()
    }

    static func record(_ store: CompanionStore, _ id: DungeonID) -> some View {
        let runs = store.runs(of: id)
        let wins = store.dungeonProgress.wins(id)
        let best = runs.map(\.floor).max() ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            title("Tes expéditions")
            HStack(spacing: 18) {
                pair("Parties", "\(runs.count)")
                pair("Gagnées", "\(wins)")
                pair("Meilleur étage", best > 0 ? "\(best)" : "-")
                pair("Coût", TokenFormatter.compact(store.dungeonCost(id)))
            }
        }
        .designCard()
    }

    private static func pair(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(size: 15, weight: .bold)).monospacedDigit()
        }
    }

    static func prepare(_ store: CompanionStore) -> some View {
        HStack {
            Spacer()
            Text(store.l.dungeonPrepare).font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                .padding(.horizontal, 22).padding(.vertical, 8).background(Capsule().fill(Design.actionColor))
        }
    }
}

// MARK: A, the page: everything on one scroll, the Pokémon page's order

@MainActor
private struct PageA: View {
    let store: CompanionStore
    let id: DungeonID

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PagePieces.topBar(store)
            PagePieces.hero(store, id)
            PagePieces.bosses(store, id)
            PagePieces.loot(store, id)
            PagePieces.floors(store, id, open: false)
            PagePieces.record(store, id)
            PagePieces.wild(store, id)
            PagePieces.prepare(store)
        }
    }
}

// MARK: B, the tabs: the identity, then one subject at a time

@MainActor
private struct PageB: View {
    let store: CompanionStore
    let id: DungeonID
    let tab: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PagePieces.topBar(store)
            PagePieces.hero(store, id)
            HStack(spacing: 4) {
                ForEach(Array(["Boss", "Butin", "Étages", "Historique"].enumerated()), id: \.offset) { i, name in
                    Text(name).font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(i == tab ? .white : .secondary)
                        .padding(.vertical, 6).frame(maxWidth: .infinity)
                        .background(Capsule().fill(i == tab ? Design.actionColor : Color.primary.opacity(0.08)))
                }
            }
            switch tab {
            case 0:
                PagePieces.bosses(store, id)
                PagePieces.wild(store, id)
            case 1: PagePieces.loot(store, id)
            default: PagePieces.floors(store, id, open: true)
            }
            PagePieces.prepare(store)
        }
    }
}
