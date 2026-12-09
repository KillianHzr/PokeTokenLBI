import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: three new layouts for Home while a team explores (the owner, 2026-11-10: "revois complètement l'ui",
/// like the capture card and Prof. Oak's), drawn with the app's own pieces and a real expedition.
@MainActor
final class ZZHomeMockups: XCTestCase {
    private let env = ProcessInfo.processInfo.environment

    private func member(_ species: Int, hp: Double) -> ExpeditionMember {
        var entry = DexEntry(baseID: species, finalID: species, chainOrder: [species], rarity: .common, caughtAt: nil)
        entry.id = "e\(species)"
        var spec = DungeonTeamBuilder.spec(for: entry, theme: DungeonCatalog.dungeon(.ceruleanCave).themeTypes)!
        spec.hp = Int(Double(spec.stats.hp) * hp)
        return ExpeditionMember(entryID: entry.id, spec: spec)
    }

    func testRenderHomeMockups() async throws {
        guard let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else { XCTFail("CFFIXED_USER_HOME"); return }
        let now = Date()
        let dungeon = DungeonCatalog.dungeon(.ceruleanCave)
        let team = [member(248, hp: 1), member(635, hp: 0.94), member(94, hp: 0.5), member(445, hp: 0.51),
                    member(373, hp: 0.18), member(130, hp: 0)]
        let context = ExpeditionContext(tier: .t4, shinyDenominator: 64, now: now)
        var e = ExpeditionEngine.start(dungeon: dungeon, team: team, rules: dungeon.rules, teamSize: 6, seed: 7, cost: 600_000_000,
                                       berries: [.sitrus: 2], revives: ["revive": 1], context: context)
        while e.floor < 6, !e.isOver {
            if case .awaitingHeal = e.phase { ExpeditionEngine.answerHeal(&e, paid: false, context: context) }
            ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context)
        }
        e.phase = .exploring
        e.floorTokens = e.floorCost * 63 / 100
        for i in e.team.indices { e.team[i].spec.hp = Int(Double(e.team[i].spec.stats.hp) * [1, 0.94, 0.5, 0.51, 0.18, 0][i]) }
        var s = CompanionState()
        s.language = .fr
        s.installBaselineSet = true
        s.lastDate = LocalUsageReader.todayKey()
        s.active = MonState(baseID: 246, pathIDs: [246], plannedPathIDs: [246, 247, 248], stageIndex: 0,
                            usedAtStage: 20_000_000, rarity: .rare, totalForms: 3, nature: .brave)
        s.dungeons.expedition = e
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("zzhome-\(UUID()).json")
        try JSONEncoder().encode(s).write(to: file)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: file)
        let nav = PopoverNavigation()
        for variant in (env["PTB_VARIANTS"] ?? "A,B,C").split(separator: ",").map(String.init) {
            let view = VStack(spacing: Design.sectionSpacing) {
                switch variant {
                case "A": TrackCard(store: store, nav: nav, e: e)
                case "B": SceneCard(store: store, nav: nav, e: e)
                default: NarratorCard(store: store, nav: nav, e: e)
                }
                PausedCompanionStrip(store: store)
            }
            .padding(PopoverMetrics.padding)
            .frame(width: PopoverMetrics.width, alignment: .top)
            try await render(view, height: 900, to: "\(out)/home-\(variant).png")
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
        try await Task.sleep(for: .milliseconds(4000))
        host.layoutSubtreeIfNeeded()
        let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: path))
        window.close()
    }
}

// MARK: Shared pieces

@MainActor
private func colors(_ e: Expedition) -> [Color] {
    let c = DungeonCatalog.dungeon(e.dungeon).themeTypes.prefix(2).map(\.color)
    return c.isEmpty ? [.gray] : Array(c)
}

/// A team member in a ring of its HP, as the evolution track's circles: blue, orange under a quarter, grey and crossed
/// once down.
@MainActor
private struct HPRing: View {
    let member: ExpeditionMember
    var size: CGFloat = 46

    var body: some View {
        let share = Double(max(0, member.spec.hp)) / Double(max(1, member.spec.stats.hp))
        let color: Color = member.isFainted ? .gray : share < 0.25 ? .orange : Design.actionColor
        ZStack {
            Circle().fill(Color.primary.opacity(0.06))
            Circle().stroke(Color.primary.opacity(0.12), lineWidth: 3)
            Circle().trim(from: 0, to: share).stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            SpriteView(speciesID: member.spec.speciesID, size: size - 10, shiny: member.spec.isShiny, form: member.spec.form,
                       sameScale: true)
                .grayscale(member.isFainted ? 1 : 0).opacity(member.isFainted ? 0.4 : 1)
            if member.isFainted {
                Image(systemName: "xmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(.secondary)
            } else if share < 0.25 {
                Text("!").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 15, height: 15).background(Circle().fill(.orange)).offset(x: size / 2 - 6, y: -size / 2 + 6)
            }
        }
        .frame(width: size, height: size)
    }
}

@MainActor
private func teamRow(_ e: Expedition, size: CGFloat = 46) -> some View {
    HStack(spacing: 4) {
        ForEach(Array(e.team.enumerated()), id: \.offset) { _, m in HPRing(member: m, size: size) }
    }
    .frame(maxWidth: .infinity)
}

/// The floors as the evolution track: circles at the entry, the Pokémon Center, the branches and the boss, bars between
/// them filling as the team walks; the team's leader in the circle it is at.
@MainActor
private struct FloorTrack: View {
    let e: Expedition

    var body: some View {
        let floor = min(e.floor, e.floors)
        let stops = Array(Set([1, e.floors / 2] + stride(from: 3, to: e.floors, by: 3).map { $0 } + [e.floors])).sorted()
        let lead = e.team.first { !$0.isFainted } ?? e.team[0]
        HStack(spacing: 0) {
            ForEach(Array(stops.enumerated()), id: \.offset) { i, stop in
                if i > 0 {
                    let from = stops[i - 1]
                    let share = floor >= stop ? 1 : floor <= from ? 0
                        : (Double(floor - from) + Double(e.floorTokens) / Double(max(1, e.floorCost))) / Double(stop - from)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.12))
                            Capsule().fill(Design.actionColor).frame(width: geo.size.width * min(1, share))
                        }
                    }
                    .frame(height: 5)
                }
                let here = stop == stops.last(where: { $0 <= floor })
                ZStack {
                    Circle().fill(here ? Design.actionColor.opacity(0.25) : Color.primary.opacity(0.06))
                    Circle().strokeBorder(here ? Design.actionColor : Color.primary.opacity(floor >= stop ? 0.35 : 0.18),
                                          style: StrokeStyle(lineWidth: here ? 2.5 : 1.5, dash: floor >= stop ? [] : [3, 3]))
                    if here {
                        SpriteView(speciesID: lead.spec.speciesID, size: 30, form: lead.spec.form, sameScale: true)
                    } else if stop == e.floors {
                        Image(systemName: "crown.fill").font(.system(size: 13)).foregroundStyle(.secondary)
                    } else if stop == e.floors / 2 {
                        Image(systemName: "cross.case.fill").font(.system(size: 12)).foregroundStyle(.secondary)
                    } else if stop == 1 {
                        Image(systemName: "flag.fill").font(.system(size: 11)).foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "dice").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                .frame(width: here ? 40 : 28, height: here ? 40 : 28)
            }
        }
    }
}

@MainActor
private func lastEvent(_ store: CompanionStore, _ nav: PopoverNavigation, _ e: Expedition) -> some View {
    let entry = e.log.last { if case .battle = $0.kind { return true }; return false } ?? e.log.last!
    return ExpeditionLogRow(store: store, nav: nav, entry: entry, team: e.team, floors: e.floors)
}

@MainActor
private func footer(_ store: CompanionStore) -> some View {
    HStack {
        Text(store.l.dungeonWholeLog).font(.caption.weight(.semibold)).foregroundStyle(Design.actionColor)
        Spacer()
        Text(store.l.dungeonAbandon).font(.caption).foregroundStyle(.secondary)
    }
}

// MARK: A, the capture card's layout: the diorama as the Pokémon, the floors as its evolution track

@MainActor
private struct TrackCard: View {
    let store: CompanionStore
    let nav: PopoverNavigation
    let e: Expedition

    var body: some View {
        let l = store.l
        let dungeon = DungeonCatalog.dungeon(e.dungeon)
        let floor = min(e.floor, e.floors)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                DungeonIcon(id: e.dungeon, size: 96).shadow(color: colors(e)[0].opacity(0.6), radius: 10)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        LiveDot()
                        Text(l.expeditionLive.uppercased()).font(.system(size: 10, weight: .heavy)).kerning(0.6)
                            .foregroundStyle(Design.actionColor)
                    }
                    Text(l.dungeonName(e.dungeon)).font(.system(size: 21, weight: .bold, design: .rounded))
                    HStack(spacing: 4) {
                        Badge("T\(dungeon.tier.rawValue)", tint: .secondary, style: .solid, size: 10)
                        ForEach(dungeon.themeTypes, id: \.self) { Badge(l.typeName($0).uppercased(), tint: .type($0), size: 10) }
                    }
                    Label(l.dungeonPath(risky: e.risky), systemImage: e.risky ? "dice.fill" : "dice")
                        .font(.caption.weight(.semibold)).foregroundStyle(e.risky ? Color.readableOrange : .secondary)
                }
            }
            FloorTrack(e: e)
            HStack {
                Text("\(TokenFormatter.compact(e.floorTokens)) / \(TokenFormatter.compact(e.floorCost))").font(.callout.weight(.bold))
                    + Text("  avant l'étage \(floor + 1)").font(.callout).foregroundColor(.secondary)
                Spacer()
                Text(l.dungeonFloorOf(floor, e.floors)).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            teamRow(e)
            lastEvent(store, nav, e)
                .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.06)))
            footer(store)
        }
        .heroCard(colors: colors(e))
    }
}

// MARK: B, a scene: the diorama large as the stage, the team walking on it toward the boss

@MainActor
private struct SceneCard: View {
    let store: CompanionStore
    let nav: PopoverNavigation
    let e: Expedition

    var body: some View {
        let l = store.l
        let floor = min(e.floor, e.floors)
        let progress = (Double(floor - 1) + Double(e.floorTokens) / Double(max(1, e.floorCost))) / Double(max(1, e.floors - 1))
        let shape = RoundedRectangle(cornerRadius: Design.cornerRadius + 2, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(maxWidth: .infinity).frame(height: 170).overlay(alignment: .topLeading) { ZStack(alignment: .topLeading) {
                LinearGradient(colors: [colors(e)[0].opacity(0.9), Color.black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                DungeonIcon(id: e.dungeon, size: 192).opacity(0.55).blur(radius: 1.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).offset(y: -18)
                // The path: a line at the team's feet, the boss waiting at its end.
                GeometryReader { geo in
                    let y = geo.size.height - 46
                    Path { p in p.move(to: CGPoint(x: 18, y: y + 14)); p.addLine(to: CGPoint(x: geo.size.width - 18, y: y + 14)) }
                        .stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                    let x = 18 + (geo.size.width - 90) * progress
                    HStack(spacing: -10) {
                        ForEach(Array(e.team.filter { !$0.isFainted }.prefix(5).enumerated()), id: \.offset) { _, m in
                            SpriteView(speciesID: m.spec.speciesID, size: 34, form: m.spec.form, sameScale: true, bottomAligned: true)
                        }
                    }
                    .position(x: x + 40, y: y)
                    Image(systemName: "questionmark").font(.system(size: 22, weight: .heavy)).foregroundStyle(.white.opacity(0.85))
                        .frame(width: 40, height: 40).background(Circle().fill(.black.opacity(0.45)))
                        .overlay(alignment: .top) { Image(systemName: "crown.fill").font(.system(size: 12)).foregroundStyle(.yellow).offset(y: -10) }
                        .position(x: geo.size.width - 30, y: y - 4)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        LiveDot()
                        Text(l.expeditionLive.uppercased()).font(.system(size: 10, weight: .heavy)).kerning(0.6)
                    }
                    Text(l.dungeonName(e.dungeon)).font(.system(size: 22, weight: .heavy, design: .rounded))
                        .shadow(color: .black.opacity(0.5), radius: 3)
                    Text(l.dungeonFloorOf(floor, e.floors)).font(.caption.weight(.bold))
                }
                .foregroundStyle(.white).padding(12)
                Label(l.dungeonPath(risky: e.risky), systemImage: e.risky ? "dice.fill" : "dice")
                    .font(.caption2.weight(.bold)).foregroundStyle(.white)
                    .padding(.horizontal, 7).padding(.vertical, 3).background(Capsule().fill(e.risky ? Color.orange : .black.opacity(0.4)))
                    .frame(maxWidth: .infinity, alignment: .trailing).padding(12)
            } }
            .clipped()
            VStack(alignment: .leading, spacing: 10) {
                teamRow(e, size: 44)
                // The latest news in a bubble, from the team's leader.
                lastEvent(store, nav, e)
                    .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.06)))
                Text("31.5M / 50M avant l'étage 7 · 318.5M avant le boss").font(.caption).foregroundStyle(.secondary)
                footer(store)
            }
            .padding(12)
        }
        .background(Color.primary.opacity(0.045))
        .clipShape(shape)
        .overlay(shape.strokeBorder(colors(e)[0].opacity(0.6)))
    }
}

// MARK: C, a narrator as Prof. Oak's card: a guide's bust telling how it goes, the track and the team under it

@MainActor
private struct NarratorCard: View {
    let store: CompanionStore
    let nav: PopoverNavigation
    let e: Expedition

    var body: some View {
        let l = store.l
        let floor = min(e.floor, e.floors)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                LiveDot()
                Text((l.expeditionLive + " · " + l.dungeonName(e.dungeon)).uppercased())
                    .font(.system(size: 10, weight: .heavy)).kerning(0.6).foregroundStyle(Design.actionColor)
            }
            HStack(alignment: .top, spacing: 4) {
                PortraitBust(name: "merchant-stones", width: 84)
                    .frame(width: 84, height: 100, alignment: .top).clipped()
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.risky ? "CHEMIN RISQUÉ" : "TOUT VA BIEN").font(.system(size: 10, weight: .heavy))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill((e.risky ? Color.orange : Color.green).opacity(0.25)))
                        .foregroundStyle(e.risky ? Color.orange : Color.green)
                    Text("Ton équipe a passé l'étage \(floor - 1) de la \(l.dungeonName(e.dungeon)). Léviator est K.O. et Mégagnathe faiblit : le boss t'attend à l'étage \(e.floors).")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 8).padding(.trailing, 10).padding(.leading, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(SpeechBubble(tail: 6).fill(Color(nsColor: .textBackgroundColor).opacity(0.85)))
            }
            FloorTrack(e: e)
            teamRow(e)
            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(e.log.suffix(2).reversed().enumerated()), id: \.offset) { _, entry in
                    ExpeditionLogRow(store: store, nav: nav, entry: entry, team: e.team, floors: e.floors)
                }
            }
            footer(store)
        }
        .heroCard(colors: colors(e))
    }
}
