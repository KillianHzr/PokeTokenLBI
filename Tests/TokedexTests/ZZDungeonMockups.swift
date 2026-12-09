import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: three looks for the Dungeons tab (the owner, 2026-11-10: "plus vibrant, vraiment stylé, là on dirait
/// un terminal"), drawn with the app's own pieces: the dioramas large, the hero cards of Home and of the Shop's professor.
@MainActor
final class ZZDungeonMockups: XCTestCase {
    private let env = ProcessInfo.processInfo.environment

    func testRenderMockups() async throws {
        guard let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else {
            XCTFail("run with CFFIXED_USER_HOME at an empty folder")
            return
        }
        let now = Date()
        var s = CompanionState()
        s.language = .fr
        s.installBaselineSet = true
        s.lastDate = LocalUsageReader.todayKey()
        s.usedSinceInstall = 412_000_000
        s.active = MonState(baseID: 246, pathIDs: [246], plannedPathIDs: [246, 247, 248], stageIndex: 0,
                            usedAtStage: 20_000_000, rarity: .rare, totalForms: 3, nature: .brave)
        s.dex = [143, 130, 6, 448, 59, 94, 149, 248, 9, 3, 25].enumerated().map { i, id in
            var e = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common,
                             caughtAt: now.addingTimeInterval(-Double(i) * 86_400))
            e.id = "g\(id)"
            return e
        }
        s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2,
                           "seafoamIslands": 1]
        s.dungeons.bossesBeaten = ["viridianForest:12", "viridianForest:15", "mtMoon:35"]
        s.dungeons.bossesReached = ["viridianForest:12", "viridianForest:15", "mtMoon:35", "mtMoon:36", "diglettsCave:51"]
        s.inventory["legendaryKey"] = 2
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("zzmock-\(UUID()).json")
        try JSONEncoder().encode(s).write(to: file)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: file)
        let opened = DungeonID.allCases.filter { !$0.isChallenge && $0 != .ruinsOfAlph }
        let ids = Array(opened.prefix(4)) + (opened.first { !store.isDungeonOpen($0) }.map { [$0] } ?? [])
        for variant in (env["PTB_VARIANTS"] ?? "A,B,C").split(separator: ",").map(String.init) {
            let view = MockTab(store: store, variant: variant, ids: ids)
                .padding(PopoverMetrics.padding)
                .frame(width: PopoverMetrics.width, alignment: .top)
            try await render(view, height: Double(env["PTB_H"] ?? "") ?? 1500, to: "\(out)/mock-\(variant).png")
        }
    }

    private func render(_ view: some View, height: Double, to path: String) async throws {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, .dark)
            .frame(width: PopoverMetrics.width, height: height, alignment: .top)
            .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1))))
        host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: height)
        let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: PopoverMetrics.width, height: height),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        window.orderFront(nil)
        try await Task.sleep(for: .milliseconds(3500))
        host.layoutSubtreeIfNeeded()
        let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: path))
        window.close()
    }
}

@MainActor
private struct MockTab: View {
    let store: CompanionStore
    let variant: String
    let ids: [DungeonID]

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                SectionTitle(text: l.dungeonsTab, systemImage: "map.fill")
                Spacer(minLength: 4)
                Image(systemName: "person.3.fill"); Image(systemName: "tablecells"); Image(systemName: "clock.arrow.circlepath")
                ItemIconView(kind: .legendaryKey, size: 16)
                Text("×\(store.itemCount(.legendaryKey))").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            .foregroundStyle(.secondary)
            switch variant {
            case "A":
                HStack(alignment: .top, spacing: 8) {
                    MockChallenge(store: store, id: .daily, style: .hero)
                    MockChallenge(store: store, id: .weekly, style: .hero)
                }
                ForEach(ids, id: \.self) { HeroDungeonCard(store: store, id: $0) }
            case "B":
                HStack(alignment: .top, spacing: 8) {
                    MockChallenge(store: store, id: .daily, style: .rays)
                    MockChallenge(store: store, id: .weekly, style: .rays)
                }
                ForEach(ids, id: \.self) { BannerDungeonCard(store: store, id: $0) }
            default:
                FeaturedDungeon(store: store, id: ids[2])
                HStack(alignment: .top, spacing: 8) {
                    MockChallenge(store: store, id: .daily, style: .rays)
                    MockChallenge(store: store, id: .weekly, style: .rays)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(ids.filter { $0 != ids[2] }, id: \.self) { DungeonTile(store: store, id: $0) }
                }
            }
        }
    }
}

@MainActor
private func themeColors(_ id: DungeonID) -> [Color] {
    let colors = DungeonCatalog.dungeon(id).themeTypes.prefix(2).map(\.color)
    return colors.isEmpty ? [.gray] : Array(colors)
}

@MainActor
private func bossRow(_ store: CompanionStore, _ id: DungeonID, size: CGFloat) -> some View {
    let slots = BossSlots(store: store, id: id, dungeon: DungeonCatalog.dungeon(id), size: size, shownAtMost: 4)
    return HStack(spacing: 2) {
        ForEach(Array(slots.slots.enumerated()), id: \.offset) { _, slot in slot.view(size: size, language: store.language) }
        if slots.hidden > 0 { Text("+\(slots.hidden)").font(.caption.weight(.semibold)).foregroundStyle(.secondary) }
    }
}

/// A: each dungeon a hero card like Home's, washed with its types' colors, its diorama large on the left.
@MainActor
private struct HeroDungeonCard: View {
    let store: CompanionStore
    let id: DungeonID

    var body: some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let open = store.isDungeonOpen(id)
        let wins = store.dungeonProgress.wins(id)
        let (size, rules) = store.teamRules(id)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                DungeonIcon(id: id, size: 96)
                    .shadow(color: themeColors(id)[0].opacity(0.6), radius: 10)
                    .grayscale(open ? 0 : 1).opacity(open ? 1 : 0.5)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Badge("T\(dungeon.tier.rawValue)", tint: .secondary, style: .solid, size: 10)
                        if !open {
                            Label(l.dungeonLocked, systemImage: "lock.fill").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        } else if wins > 0 {
                            Text(l.dungeonWins(wins)).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        }
                    }
                    Text(l.dungeonName(id)).font(.system(size: 19, weight: .bold, design: .rounded)).lineLimit(2)
                    HStack(spacing: 3) {
                        ForEach(dungeon.themeTypes, id: \.self) { Badge(l.typeName($0).uppercased(), tint: .type($0), size: 10) }
                    }
                    Text(([l.dungeonTeamSize(size)] + rules.map(l.dungeonRule)).joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack {
                bossRow(store, id, size: 30)
                Spacer(minLength: 4)
                Text(TokenFormatter.compact(store.dungeonCost(id))).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Button(wins > 0 ? l.dungeonGoAgain : l.dungeonPrepare) {}.buttonStyle(.pill(prominent: true)).disabled(!open)
            }
        }
        .heroCard(colors: open ? themeColors(id) : [.gray])
    }
}

/// B: a banner on top, its diorama blown up on its types' colors with the name over it; the rest below.
@MainActor
private struct BannerDungeonCard: View {
    let store: CompanionStore
    let id: DungeonID

    var body: some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let open = store.isDungeonOpen(id)
        let wins = store.dungeonProgress.wins(id)
        let (size, rules) = store.teamRules(id)
        let colors = open ? themeColors(id) : [.gray]
        let shape = RoundedRectangle(cornerRadius: Design.cornerRadius + 2, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text("T\(dungeon.tier.rawValue)").font(.system(size: 11, weight: .heavy))
                        .padding(.horizontal, 6).padding(.vertical, 2).background(.black.opacity(0.35), in: Capsule())
                    if !open { Image(systemName: "lock.fill").font(.caption2) }
                    else if wins > 0 { Text(l.dungeonWins(wins)).font(.caption2.weight(.semibold)) }
                }
                Text(l.dungeonName(id)).font(.system(size: 21, weight: .heavy, design: .rounded))
                    .shadow(color: .black.opacity(0.5), radius: 3, y: 1)
                HStack(spacing: 3) {
                    ForEach(dungeon.themeTypes, id: \.self) { Badge(l.typeName($0).uppercased(), tint: .type($0), size: 10) }
                }
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 132, maxHeight: 132, alignment: .bottomLeading)
            .background {
                ZStack {
                    LinearGradient(colors: [colors[0].opacity(0.85), (colors.count > 1 ? colors[1] : colors[0]).opacity(0.45),
                                            Color.black.opacity(0.35)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [Color.white.opacity(0.35), .clear], center: UnitPoint(x: 0.78, y: 0.5),
                                   startRadius: 4, endRadius: 90)
                }
            }
            .overlay(alignment: .trailing) {
                DungeonIcon(id: id, size: 128)
                    .grayscale(open ? 0 : 1).opacity(open ? 1 : 0.55)
                    .shadow(color: .black.opacity(0.45), radius: 8, y: 6)
                    .padding(.trailing, 4)
            }
            .clipped()
            VStack(alignment: .leading, spacing: 6) {
                Text(([l.dungeonTeamSize(size)] + rules.map(l.dungeonRule)
                      + [l.dungeonCost(TokenFormatter.compact(store.dungeonCost(id)))]).joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    bossRow(store, id, size: 28)
                    Spacer(minLength: 4)
                    Button(wins > 0 ? l.dungeonGoAgain : l.dungeonPrepare) {}.buttonStyle(.pill(prominent: true)).disabled(!open)
                }
            }
            .padding(10)
        }
        .background(Color.primary.opacity(0.045))
        .clipShape(shape)
        .overlay(shape.strokeBorder(LinearGradient(colors: colors.map { $0.opacity(0.55) } + [colors[0].opacity(0.2)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)))
    }
}

/// C: the next dungeon to beat in a large card, the others as tiles two by two.
@MainActor
private struct FeaturedDungeon: View {
    let store: CompanionStore
    let id: DungeonID

    var body: some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let colors = themeColors(id)
        VStack(spacing: 6) {
            HStack {
                Text("À TENTER").font(.system(size: 11, weight: .heavy)).kerning(0.8).foregroundStyle(colors[0])
                Spacer()
                Badge("T\(dungeon.tier.rawValue)", tint: .secondary, style: .solid, size: 10)
            }
            ZStack {
                DungeonIcon(id: id, size: 128).shadow(color: colors[0].opacity(0.7), radius: 14)
            }
            .frame(height: 132)
            Text(l.dungeonName(id)).font(.system(size: 22, weight: .heavy, design: .rounded))
            HStack(spacing: 3) {
                ForEach(dungeon.themeTypes, id: \.self) { Badge(l.typeName($0).uppercased(), tint: .type($0), size: 10) }
            }
            HStack {
                bossRow(store, id, size: 30)
                Spacer()
                Button(l.dungeonPrepare) {}.buttonStyle(.pill(prominent: true))
            }
        }
        .padding(Design.cardPadding)
        .background(RaysBackground(color: colors[0], second: colors.count > 1 ? colors[1] : nil, center: UnitPoint(x: 0.5, y: 0.36)))
    }
}

@MainActor
private struct DungeonTile: View {
    let store: CompanionStore
    let id: DungeonID

    var body: some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(id)
        let open = store.isDungeonOpen(id)
        let wins = store.dungeonProgress.wins(id)
        VStack(spacing: 4) {
            HStack {
                Badge("T\(dungeon.tier.rawValue)", tint: .secondary, style: .solid, size: 9)
                Spacer()
                if !open { Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary) }
                else if wins > 0 { Text("×\(wins)").font(.caption2.weight(.bold)).foregroundStyle(.secondary) }
            }
            DungeonIcon(id: id, size: 64).shadow(color: themeColors(id)[0].opacity(0.5), radius: 8)
                .grayscale(open ? 0 : 1).opacity(open ? 1 : 0.5)
            Text(l.dungeonName(id)).font(.system(size: 14, weight: .bold, design: .rounded)).lineLimit(2)
                .multilineTextAlignment(.center).frame(height: 36)
            HStack(spacing: 3) {
                ForEach(dungeon.themeTypes.prefix(2), id: \.self) { Badge(l.typeName($0).uppercased(), tint: .type($0), size: 9) }
            }
            Button(wins > 0 ? l.dungeonGoAgain : l.dungeonPrepare) {}.buttonStyle(.pill(prominent: open)).disabled(!open)
        }
        .heroCard(colors: open ? themeColors(id) : [.gray], padding: 10)
    }
}

/// The daily and weekly cards: their boss large on a glow (A), or on turning rays (B and C).
@MainActor
private struct MockChallenge: View {
    enum Style { case hero, rays }
    let store: CompanionStore
    let id: DungeonID
    let style: Style

    var body: some View {
        let l = store.l
        let color = id == .daily ? Color(.sRGB, red: 1.0, green: 0.62, blue: 0.25) : Color(.sRGB, red: 0.62, green: 0.40, blue: 1.0)
        let boss = store.challengeBoss(id)
        let content = VStack(spacing: 4) {
            Text(l.dungeonName(id).uppercased()).font(.system(size: 10, weight: .heavy)).kerning(0.6).foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let boss {
                SpriteView(speciesID: boss.speciesID, size: 96, form: boss.form)
                    .frame(width: 100, height: 96)
                    .shadow(color: color.opacity(0.7), radius: 12)
                BattleFormTitle(form: boss, language: store.language)
                    .font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(2).multilineTextAlignment(.center)
            }
            Button(l.dungeonPrepare) {}.buttonStyle(.pill(prominent: true)).padding(.top, 2)
        }
        Group {
            switch style {
            case .hero: content.heroCard(colors: [color], padding: 10)
            case .rays: content.padding(10).background(RaysBackground(color: color, second: nil, center: UnitPoint(x: 0.5, y: 0.42)))
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The legendary card's rays and glow, centred where the picture is.
@MainActor
private struct RaysBackground: View {
    let color: Color
    let second: Color?
    let center: UnitPoint

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Design.cornerRadius + 2, style: .continuous)
        GeometryReader { geo in
            let point = CGPoint(x: geo.size.width * center.x, y: geo.size.height * center.y)
            ZStack {
                shape.fill(LinearGradient(colors: [color.opacity(0.40), LegendaryHeroBackground.gold.opacity(0.08),
                                                   (second ?? color).opacity(second == nil ? 0.10 : 0.26)],
                                          startPoint: .topLeading, endPoint: .bottomTrailing))
                AngularGradient(gradient: Gradient(stops: LegendaryHeroBackground.rayStops), center: .center)
                    .mask(RadialGradient(colors: [.white, .white.opacity(0.6), .clear], center: .center,
                                         startRadius: 4, endRadius: 100))
                    .frame(width: 220, height: 220)
                    .position(point)
                RadialGradient(colors: [color.opacity(0.55), .clear], center: .center, startRadius: 2, endRadius: 60)
                    .frame(width: 120, height: 120)
                    .position(point)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(LinearGradient(colors: [color.opacity(0.55), (second ?? color).opacity(0.35)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)))
    }
}

