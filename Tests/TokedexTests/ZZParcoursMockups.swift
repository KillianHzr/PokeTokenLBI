import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// Not committed: the owner's 2026-11-16 redesign of Home's expedition card, three concepts for what sits under Prof.
/// Oak's bubble (the track, the team, the journal), drawn with the app's components on a copy of his save
/// (PTB_SAVE_COPY), into PTB_SHOT_DIR.
@MainActor
final class ZZParcoursMockupsTests: XCTestCase {
    func testRenderParcoursConcepts() async throws {
        guard let path = ProcessInfo.processInfo.environment["PTB_SAVE_COPY"], let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"]
        else { throw XCTSkip("no copy") }
        for (dungeon, floors) in [(DungeonID.ceruleanCave, 5), (.diglettsCave, 2)] {
            var state = try JSONDecoder().decode(CompanionState.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
            state.language = .fr
            state.dungeons.expedition = nil
            // A boss never met in Diglett's Cave: the card keeps its "?".
            if dungeon == .diglettsCave { state.dungeons.bossesReached = state.dungeons.bossesReached.filter { !$0.hasPrefix("diglettsCave:") } }
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("zzparcours-\(UUID()).json")
            try JSONEncoder().encode(state).write(to: copy)
            let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: copy)
            let team = store.composeTeam(for: dungeon)
            guard store.startExpedition(dungeon, team: team) else { print("PARCOURS no start \(dungeon)"); continue }
            let tier = DungeonCatalog.dungeon(dungeon).tier
            let context = ExpeditionContext(tier: tier, shinyDenominator: 64, now: Date())
            store.changeDungeons { progress in
                guard var e = progress.expedition else { return }
                for _ in 0..<floors { _ = ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context) }
                _ = ExpeditionEngine.feed(&e, tokens: e.floorCost * 6 / 10, context: context)
                // A member worn down, one fainted: the states the team shows.
                if e.team.count > 2 {
                    e.team[1].spec.hp = e.team[1].spec.stats.hp / 5
                    e.team[2].spec.hp = 0
                }
                progress.expedition = e
            }
            guard let e = store.expedition else { continue }
            for m in e.team { _ = await SpriteLoader.image(speciesID: m.spec.speciesID, shiny: m.spec.isShiny, form: m.spec.form) }
            _ = await SpriteLoader.image(speciesID: e.boss.speciesID, shiny: false, form: e.boss.form)
            print("PARCOURS \(dungeon) floor \(e.floor)/\(e.floors) team \(e.team.count) log \(e.log.count)")
            let concepts: [(String, AnyView)] = [
                ("A", AnyView(MockCard(store: store, e: e) { TrailConcept(store: store, e: e) })),
                ("B", AnyView(MockCard(store: store, e: e) { FriezeConcept(store: store, e: e) })),
                ("C", AnyView(MockCard(store: store, e: e) { TilesConcept(store: store, e: e) })),
                ("now", AnyView(ExpeditionCard(store: store, nav: PopoverNavigation()))),
            ]
            for (name, view) in concepts {
                let renderer = ImageRenderer(content: view
                    .frame(width: PopoverMetrics.scrollContentWidth)
                    .padding(PopoverMetrics.padding)
                    .background(Color(nsColor: .windowBackgroundColor))
                    .environment(\.colorScheme, .dark))
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.cgImage)
                try XCTUnwrap(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: out).appendingPathComponent("\(dungeon.rawValue)-\(name).png"))
            }
        }
    }
}

// MARK: The card around a concept: the live title and Prof. Oak's bubble as they are, then the concept

@MainActor
private struct MockCard<Body: View>: View {
    let store: CompanionStore
    let e: Expedition
    @ViewBuilder let content: () -> Body

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                LiveDot()
                Text(l.expeditionLive.uppercased())
                    .font(.system(size: 10, weight: .heavy)).kerning(0.6).foregroundStyle(Design.actionColor)
                Spacer(minLength: 4)
                Image(systemName: CatchCopyButton.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            }
            ExpeditionGuideHeader(store: store, e: e)
            content()
            HStack {
                Text(l.dungeonWholeLog).font(.caption.weight(.semibold)).foregroundStyle(Design.actionColor)
                Spacer()
                Text(l.dungeonAbandon).font(.caption).foregroundStyle(.secondary)
            }
        }
        .heroCard(colors: DungeonCard.colors(e.dungeon))
    }
}

// MARK: Shared pieces

@MainActor
private enum Parcours {
    /// The floor's main event, as a kind, its symbol and color.
    static func event(_ n: Int, _ e: Expedition) -> (kind: ExpeditionEventKind?, symbol: String, color: Color)? {
        guard let (symbol, color) = ExpeditionLogText.symbol(floor: n, log: e.log) else { return nil }
        let kinds = e.log.filter { $0.floor == n }.map(\.kind)
        let kind: ExpeditionEventKind? = kinds.lazy.compactMap { kind -> ExpeditionEventKind? in
            switch kind {
            case .shiny: .shiny
            case .chest: .chest
            case .battle(let b): b.kind
            case .trap: .trap
            case .spring: .spring
            case .center: .center
            case .lost: .lost
            default: nil
            }
        }.first
        return (kind, symbol, color)
    }

    static func name(_ m: ExpeditionMember, _ store: CompanionStore) -> String {
        store.state.dex.first { $0.id == m.entryID }.flatMap { store.dexStoredChainNames($0)?[m.spec.speciesID] } ?? "#\(m.spec.speciesID)"
    }

    static func share(_ m: ExpeditionMember) -> Double { Double(max(0, m.spec.hp)) / Double(max(1, m.spec.stats.hp)) }

    static func hpColor(_ m: ExpeditionMember) -> Color {
        m.isFainted ? .gray : share(m) < 0.25 ? .readableOrange : Design.actionColor
    }

    static var lead: (Expedition) -> ExpeditionMember? = { e in e.team.first { !$0.isFainted } ?? e.team.first }

    static func progressLine(_ e: Expedition, _ l: L) -> some View {
        let floor = min(e.floor, e.floors)
        let toBoss = (e.floors - floor) * e.floorCost + max(0, e.floorCost - e.floorTokens)
        return HStack(alignment: .firstTextBaseline) {
            Text("\(TokenFormatter.compact(e.floorTokens)) / \(TokenFormatter.compact(e.floorCost))")
                .font(.system(size: 12, weight: .bold)).monospacedDigit()
            Text(l.dungeonFloorOf(floor, e.floors)).font(.caption).foregroundStyle(.secondary)
            Spacer(minLength: 4)
            Label(TokenFormatter.compact(toBoss), systemImage: "crown.fill")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary).monospacedDigit()
        }
    }

    /// A member as a battle's HUD: its sprite, its name, its HP bar and what is left.
    static func hud(_ m: ExpeditionMember, _ store: CompanionStore) -> some View {
        let share = share(m)
        return HStack(spacing: 6) {
            SpriteView(speciesID: m.spec.speciesID, size: 34, shiny: m.spec.isShiny, form: m.spec.form)
                .frame(width: 34, height: 34)
                .grayscale(m.isFainted ? 1 : 0).opacity(m.isFainted ? 0.45 : 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(name(m, store)).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                    .foregroundStyle(m.isFainted ? .secondary : .primary)
                if m.isFainted {
                    Text("K.O.").font(.system(size: 10, weight: .heavy)).foregroundStyle(.secondary)
                } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.14))
                            Capsule().fill(hpColor(m)).frame(width: geo.size.width * share)
                        }
                    }
                    .frame(height: 5)
                }
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.18)))
    }

    /// The last events as rows: an icon in its color's square, what happened, its floor.
    static func journal(_ e: Expedition, _ store: CompanionStore, count: Int) -> some View {
        let recent = Array(e.log.suffix(count).reversed())
        return VStack(alignment: .leading, spacing: 6) {
            ForEach(recent) { entry in
                let ev = event(entry.floor, e)
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: ev?.symbol ?? "footprints").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(ev?.color ?? .secondary)
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 7).fill((ev?.color ?? .gray).opacity(0.18)))
                    Text(ExpeditionLogText.line(entry, floors: e.floors, store: store) ?? "")
                        .font(.system(size: 12)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("É\(entry.floor)").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                }
            }
        }
    }
}

// MARK: A, the trail: the floors spread over the whole width, the lead walking on it, the boss waiting at its end

@MainActor
private struct TrailConcept: View {
    let store: CompanionStore
    let e: Expedition

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 10) {
            trail
            Parcours.progressLine(e, l)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(Array(e.team.enumerated()), id: \.offset) { _, m in Parcours.hud(m, store) }
            }
            Parcours.journal(e, store, count: 2)
        }
    }

    private var trail: some View {
        let floor = min(e.floor, e.floors)
        let progress = Double(e.floorTokens) / Double(max(1, e.floorCost))
        return GeometryReader { geo in
            let pad: CGFloat = 17, w = geo.size.width - pad * 2
            let x: (Double) -> CGFloat = { pad + w * CGFloat(($0 - 1) / Double(max(1, e.floors - 1))) }
            let lineY: CGFloat = 52
            ZStack(alignment: .topLeading) {
                Capsule().fill(Color.primary.opacity(0.14)).frame(width: w, height: 6).position(x: pad + w / 2, y: lineY)
                let reached = x(Double(floor) + progress * (floor < e.floors ? 1 : 0))
                Capsule().fill(Design.actionColor).frame(width: max(6, reached - pad), height: 6)
                    .position(x: pad + (reached - pad) / 2, y: lineY)
                ForEach(1...e.floors, id: \.self) { n in
                    if n == e.floors {
                        boss.position(x: x(Double(n)), y: lineY)
                    } else if n < floor {
                        passed(n).position(x: x(Double(n)), y: lineY)
                    } else if n > floor {
                        Circle().strokeBorder(Color.primary.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [2, 2]))
                            .background(Circle().fill(Color(nsColor: .windowBackgroundColor).opacity(0.6)))
                            .frame(width: 14, height: 14).position(x: x(Double(n)), y: lineY)
                    }
                }
                // The lead stands where the team is, a floor number under its feet.
                if let lead = Parcours.lead(e) {
                    let at = x(Double(floor) + progress * (floor < e.floors ? 1 : 0))
                    VStack(spacing: 0) {
                        SpriteView(speciesID: lead.spec.speciesID, size: 40, shiny: lead.spec.isShiny, form: lead.spec.form,
                                   bottomAligned: true)
                            .frame(width: 40, height: 40)
                        Ellipse().fill(Color.black.opacity(0.3)).frame(width: 22, height: 5)
                    }
                    .position(x: at, y: lineY - 26)
                    Text("Étage \(floor)").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(Design.actionColor))
                        .position(x: at, y: lineY + 18)
                }
            }
        }
        .frame(height: 74)
    }

    private var l: L { store.l }

    private func passed(_ n: Int) -> some View {
        let ev = Parcours.event(n, e)
        return Image(systemName: ev?.symbol ?? "footprints").font(.system(size: 11, weight: .bold))
            .foregroundStyle(ev?.color ?? .secondary)
            .frame(width: 24, height: 24)
            .background(Circle().fill(Color(nsColor: .windowBackgroundColor)))
            .overlay(Circle().strokeBorder((ev?.color ?? .gray).opacity(0.7), lineWidth: 1.5))
    }

    private var boss: some View {
        ZStack(alignment: .top) {
            SpriteView(speciesID: e.boss.speciesID, size: 30, form: e.boss.form, isSilhouette: true)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.black.opacity(0.35)))
                .overlay(Circle().strokeBorder(Color.yellow.opacity(0.8), lineWidth: 2))
            Image(systemName: "crown.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(.yellow).offset(y: -12)
        }
    }
}

// MARK: B, the frieze: one bar cut in floors, the current one filling with the tokens, the team as a party

@MainActor
private struct FriezeConcept: View {
    let store: CompanionStore
    let e: Expedition

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 10) {
            frieze
            Parcours.progressLine(e, l)
            HStack(spacing: 5) {
                ForEach(Array(e.team.enumerated()), id: \.offset) { _, m in party(m) }
            }
            Parcours.journal(e, store, count: 2)
        }
    }

    private var frieze: some View {
        let floor = min(e.floor, e.floors)
        let progress = Double(e.floorTokens) / Double(max(1, e.floorCost))
        return VStack(spacing: 3) {
            GeometryReader { geo in
                let gap: CGFloat = 3
                let unit = (geo.size.width - gap * CGFloat(e.floors - 1)) / (CGFloat(e.floors - 1) + 1.6)
                let at = (unit + gap) * CGFloat(floor - 1) + unit * CGFloat(progress)
                if let lead = Parcours.lead(e) {
                    SpriteView(speciesID: lead.spec.speciesID, size: 36, shiny: lead.spec.isShiny, form: lead.spec.form, bottomAligned: true)
                        .frame(width: 36, height: 36)
                        .position(x: min(geo.size.width - 18, max(18, at)), y: 18)
                }
            }
            .frame(height: 36)
            HStack(spacing: 3) {
                ForEach(1...e.floors, id: \.self) { n in segment(n, floor: floor, progress: progress) }
            }
            .frame(height: 24)
            HStack {
                Text("1").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
                Spacer()
                Text("\(e.floors)").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func segment(_ n: Int, floor: Int, progress: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: 6)
        if n == e.floors {
            ZStack {
                shape.fill(Color.yellow.opacity(n == floor ? 0.5 : 0.18))
                Image(systemName: "crown.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(.yellow)
            }
            .frame(maxWidth: .infinity).layoutPriority(1.6)
            .frame(minWidth: 30)
        } else if n < floor {
            let ev = Parcours.event(n, e)
            ZStack {
                shape.fill((ev?.color ?? .gray).opacity(0.32))
                Image(systemName: ev?.symbol ?? "footprints").font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.9))
            }
        } else if n == floor {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    shape.fill(Color.primary.opacity(0.1))
                    shape.fill(Design.actionColor).frame(width: geo.size.width * progress)
                    shape.strokeBorder(Design.actionColor, lineWidth: 1.5)
                }
            }
        } else {
            shape.fill(Color.primary.opacity(0.07))
        }
    }

    private func party(_ m: ExpeditionMember) -> some View {
        VStack(spacing: 3) {
            SpriteView(speciesID: m.spec.speciesID, size: 40, shiny: m.spec.isShiny, form: m.spec.form)
                .frame(width: 44, height: 40)
                .grayscale(m.isFainted ? 1 : 0).opacity(m.isFainted ? 0.4 : 1)
                .overlay(alignment: .topTrailing) {
                    if m.isFainted {
                        Text("K.O.").font(.system(size: 8, weight: .heavy)).foregroundStyle(.white)
                            .padding(.horizontal, 3).background(Capsule().fill(Color.gray))
                    }
                }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.14))
                    Capsule().fill(Parcours.hpColor(m)).frame(width: geo.size.width * Parcours.share(m))
                }
            }
            .frame(height: 4)
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.18)))
    }
}

// MARK: C, the floor tiles: the floor just crossed, the one under way, the next and the boss, as cards

@MainActor
private struct TilesConcept: View {
    let store: CompanionStore
    let e: Expedition

    var body: some View {
        let l = store.l
        let floor = min(e.floor, e.floors)
        VStack(alignment: .leading, spacing: 10) {
            dots(floor)
            HStack(spacing: 6) {
                if floor > 1 { past(floor - 1) }
                current(floor)
                if floor + 1 < e.floors { ahead(floor + 1) }
                bossTile
            }
            Parcours.progressLine(e, l)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(Array(e.team.enumerated()), id: \.offset) { _, m in Parcours.hud(m, store) }
            }
        }
    }

    private func dots(_ floor: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(1...e.floors, id: \.self) { n in
                Capsule().fill(n < floor ? Design.actionColor.opacity(0.7) : n == floor ? Design.actionColor : Color.primary.opacity(0.15))
                    .frame(width: n == floor ? 18 : nil, height: 6)
                    .frame(maxWidth: n == floor ? 18 : .infinity)
            }
        }
    }

    private func tile<C: View>(_ title: String, highlight: Bool = false, dashed: Bool = false, @ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: 4) {
            Text(title.uppercased()).font(.system(size: 9, weight: .heavy)).kerning(0.4)
                .foregroundStyle(highlight ? Design.actionColor : .secondary).lineLimit(1).minimumScaleFactor(0.7)
            content().frame(height: 44)
        }
        .padding(.vertical, 7).padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(highlight ? 0.28 : 0.16)))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .strokeBorder(highlight ? Design.actionColor : Color.primary.opacity(dashed ? 0.25 : 0),
                          style: StrokeStyle(lineWidth: highlight ? 1.5 : 1, dash: dashed ? [3, 3] : [])))
    }

    private func past(_ n: Int) -> some View {
        let ev = Parcours.event(n, e)
        return tile("Étage \(n)") {
            VStack(spacing: 3) {
                Image(systemName: ev?.symbol ?? "footprints").font(.system(size: 18, weight: .bold)).foregroundStyle(ev?.color ?? .secondary)
                Text(ev?.kind.map(store.l.dungeonEventName) ?? "").font(.system(size: 10, weight: .semibold)).lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    private func current(_ n: Int) -> some View {
        tile("Étage \(n)", highlight: true) {
            if let lead = Parcours.lead(e) {
                SpriteView(speciesID: lead.spec.speciesID, size: 44, shiny: lead.spec.isShiny, form: lead.spec.form)
                    .frame(width: 44, height: 44)
            }
        }
    }

    private func ahead(_ n: Int) -> some View {
        tile("Étage \(n)", dashed: true) {
            Image(systemName: "questionmark").font(.system(size: 18, weight: .bold)).foregroundStyle(.secondary)
        }
    }

    private var bossTile: some View {
        tile("Boss") {
            ZStack(alignment: .topTrailing) {
                SpriteView(speciesID: e.boss.speciesID, size: 40, form: e.boss.form, isSilhouette: true).frame(width: 44, height: 44)
                Image(systemName: "crown.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(.yellow)
            }
        }
    }
}
