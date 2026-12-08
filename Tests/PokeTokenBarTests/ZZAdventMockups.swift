import AppKit
import SwiftUI
import XCTest
@testable import PokeTokenBar

/// Not committed: the Advent calendar's UI concepts, drawn with the app's components (PTB_SHOT_DIR).
@MainActor
final class ZZAdventMockups: XCTestCase {
    enum Gift {
        case item(ItemKind, Int)
        case costumeEgg
        case christmasEgg
    }

    static let boxes: [[Gift]] = [
        [.item(.rareCandy, 2)],
        [.item(.mint, 1), .item(.oranBerry, 3)],
        [.item(.greatBall, 2)],
        [.item(.pokemonEgg, 1)],
        [.item(.sitrusBerry, 2), .item(.revive, 1)],
        [.costumeEgg],
        [.item(.rareCandy, 3)],
        [.item(.mint, 2)],
        [.item(.ultraBall, 1)],
        [.item(.uncommonEgg, 1)],
        [.item(.maxRevive, 1), .item(.sitrusBerry, 2)],
        [.item(.rareCandy, 3)],
        [.item(.silverCapsule, 1)],
        [.item(.wishingPiece, 1)],
        [.item(.ultraBall, 2)],
        [.item(.uncommonEgg, 1)],
        [.item(.rareCandy, 4)],
        [.item(.uncommonEgg, 1), .item(.mint, 1)],
        [.item(.rareEgg, 1)],
        [.costumeEgg, .item(.maxRevive, 2)],
        [.item(.rareCandy, 5)],
        [.item(.goldCapsule, 1)],
        [.item(.legendaryKey, 1)],
        [.christmasEgg],
    ]

    enum DoorState { case opened, missed, today, locked }

    /// The mocked day: December 5, boxes 1 to 3 opened, 4 missed.
    static func state(_ day: Int, openedToday: Bool = false) -> DoorState {
        switch day {
        case 1...3: .opened
        case 4: .missed
        case 5: openedToday ? .opened : .today
        default: .locked
        }
    }

    struct GiftIcon: View {
        let gift: Gift
        let size: CGFloat
        var body: some View {
            switch gift {
            case .item(let kind, _): ItemIconView(kind: kind, size: size)
            case .costumeEgg: SpriteView(speciesID: nil, size: size, egg: .costume(12)).frame(width: size, height: size)
            case .christmasEgg: SpriteView(speciesID: nil, size: size, egg: .event(.christmas)).frame(width: size, height: size)
            }
        }
    }

    static func giftText(_ gift: Gift) -> String {
        let l = L(.fr)
        switch gift {
        case .item(let kind, let count): return "\(count) \(l.itemName(kind))"
        case .costumeEgg: return "1 Œuf costumé · Noël"
        case .christmasEgg: return "L'Œuf de Noël"
        }
    }

    static let festive = Color(.sRGB, red: 0.80, green: 0.18, blue: 0.22)
    static let pine = Color(.sRGB, red: 0.13, green: 0.45, blue: 0.28)
    static let gold = Color(.sRGB, red: 1.0, green: 0.80, blue: 0.30)

    /// One door of the calendar: opened, its gift and a check; missed, its number and a gift to open; today, ringed,
    /// a gift and "Ouvrir"; locked, its number and a lock. Never a color alone.
    struct Door: View {
        let day: Int
        let state: DoorState
        let size: CGFloat
        var round = false
        var body: some View {
            ZStack {
                if round { framed(Circle()) } else { framed(RoundedRectangle(cornerRadius: 10, style: .continuous)) }
                content
            }
            .frame(width: size, height: size)
        }

        @ViewBuilder
        private func framed<S: InsettableShape>(_ shape: S) -> some View {
            shape.fill(fill)
            if state == .today { shape.strokeBorder(Color.white.opacity(0.9), lineWidth: 2) }
            if state == .missed { shape.strokeBorder(Color.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])) }
        }

        private var fill: AnyShapeStyle {
            switch state {
            case .opened: AnyShapeStyle(Color.primary.opacity(0.06))
            case .missed: AnyShapeStyle(Color.primary.opacity(0.10))
            case .today: AnyShapeStyle(LinearGradient(colors: [ZZAdventMockups.festive, ZZAdventMockups.festive.opacity(0.75)],
                                                      startPoint: .top, endPoint: .bottom))
            case .locked: AnyShapeStyle(Color.primary.opacity(0.10))
            }
        }

        @ViewBuilder
        private var content: some View {
            let gifts = ZZAdventMockups.boxes[day - 1]
            switch state {
            case .opened:
                ZStack(alignment: .topTrailing) {
                    GiftIcon(gift: gifts[0], size: size * 0.6).frame(maxWidth: .infinity, maxHeight: .infinity)
                    Image(systemName: "checkmark.circle.fill").font(.system(size: size * 0.2))
                        .foregroundStyle(Color.readableGreen).padding(3)
                }
                .overlay(alignment: .bottomLeading) {
                    Text("\(day)").font(.system(size: size * 0.18, weight: .semibold)).foregroundStyle(.secondary).padding(4)
                }
            case .missed:
                VStack(spacing: 1) {
                    Text("\(day)").font(.system(size: size * 0.3, weight: .bold, design: .rounded))
                    Image(systemName: "gift").font(.system(size: size * 0.2))
                }
                .foregroundStyle(.primary)
            case .today:
                VStack(spacing: 1) {
                    Image(systemName: "gift.fill").font(.system(size: size * 0.3))
                    Text("\(day)").font(.system(size: size * 0.22, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(.white)
            case .locked:
                if day == 24 {
                    GiftIcon(gift: .christmasEgg, size: size * 0.62).opacity(0.45)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "lock.fill").font(.system(size: size * 0.16)).foregroundStyle(.secondary).padding(3)
                        }
                } else {
                    VStack(spacing: 1) {
                        Text("\(day)").font(.system(size: size * 0.3, weight: .semibold, design: .rounded))
                        Image(systemName: "lock.fill").font(.system(size: size * 0.14))
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    static func header(_ subtitle: String? = nil) -> some View {
        HStack(spacing: 6) {
            Label("Retour", systemImage: "chevron.left").labelStyle(.titleAndIcon).foregroundStyle(Design.actionColor)
            Spacer(minLength: 4)
            Text("Calendrier de l'Avent").font(.headline)
        }
    }

    /// The selected box under the calendar: before opening, a gift and its button; opened, what went to the Bag.
    struct TodayCard: View {
        let opened: Bool
        var body: some View {
            let gifts = ZZAdventMockups.boxes[4]
            HStack(spacing: 10) {
                if opened {
                    HStack(spacing: -4) { ForEach(0..<gifts.count, id: \.self) { GiftIcon(gift: gifts[$0], size: 34) } }
                } else {
                    Image(systemName: "gift.fill").font(.system(size: 26)).foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(ZZAdventMockups.festive, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(opened ? "Case 5 ouverte" : "Case 5 · samedi 5 décembre").font(.callout.weight(.bold))
                    Text(opened ? "2 Baies Sitrus et 1 Rappel dans ton Sac"
                         : "La case 4 t'attend aussi")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                if opened {
                    Label("Sac", systemImage: "bag").labelStyle(.titleAndIcon).font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.primary.opacity(0.08), in: Capsule())
                } else {
                    Text("Ouvrir").font(.callout.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(ZZAdventMockups.festive, in: Capsule())
                }
            }
            .designCard(padding: 10)
        }
    }

    static var footer: some View {
        Label("Une case manquée se rattrape jusqu'au 15 janvier", systemImage: "calendar.badge.clock")
            .font(.caption).foregroundStyle(.secondary)
    }

    // MARK: Concept A, the grid

    struct GridConcept: View {
        var opened = false
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                ZZAdventMockups.header()
                TodayCard(opened: opened)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(48), spacing: 8), count: 6), spacing: 8) {
                    ForEach(1...24, id: \.self) { day in
                        Door(day: day, state: ZZAdventMockups.state(day, openedToday: opened), size: 48)
                    }
                }
                .frame(maxWidth: .infinity)
                ZZAdventMockups.footer
            }
            .padding(PopoverMetrics.padding)
        }
    }

    // MARK: Concept B, the tree

    struct TreeConcept: View {
        /// Rows from the top, under the star (24): 2, 3, 4, 5, 6, then 3 at the foot.
        static let rows: [[Int]] = [[22, 23], [19, 20, 21], [15, 16, 17, 18], [10, 11, 12, 13, 14], [4, 5, 6, 7, 8, 9], [1, 2, 3]]
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                ZZAdventMockups.header()
                ZStack {
                    TreeShape().fill(LinearGradient(colors: [ZZAdventMockups.pine.opacity(0.75), ZZAdventMockups.pine.opacity(0.45)],
                                                    startPoint: .top, endPoint: .bottom))
                        .frame(width: 332, height: 330).offset(y: 8)
                    VStack(spacing: 6) {
                        ZStack {
                            Image(systemName: "star.fill").font(.system(size: 64)).foregroundStyle(ZZAdventMockups.gold.opacity(0.9))
                            SpriteView(speciesID: nil, size: 30, egg: .event(.christmas)).frame(width: 30, height: 30).opacity(0.55)
                            Image(systemName: "lock.fill").font(.system(size: 9)).foregroundStyle(.black.opacity(0.6)).offset(x: 14, y: 16)
                        }
                        .frame(height: 58)
                        ForEach(Self.rows, id: \.self) { row in
                            HStack(spacing: 6) {
                                ForEach(row, id: \.self) { day in
                                    Door(day: day, state: ZZAdventMockups.state(day), size: 38, round: true)
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                TodayCard(opened: false)
                ZZAdventMockups.footer
            }
            .padding(PopoverMetrics.padding)
        }
    }

    struct TreeShape: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            let tiers = 3
            for tier in 0..<tiers {
                let top = rect.minY + rect.height * CGFloat(tier) * 0.27
                let bottom = rect.minY + rect.height * (0.42 + CGFloat(tier) * 0.27)
                let half = rect.width * (0.24 + CGFloat(tier) * 0.13)
                p.move(to: CGPoint(x: rect.midX, y: top))
                p.addLine(to: CGPoint(x: rect.midX + half, y: bottom))
                p.addLine(to: CGPoint(x: rect.midX - half, y: bottom))
                p.closeSubpath()
            }
            return p
        }
    }

    // MARK: Concept C, the track

    struct TrackConcept: View {
        static let rows: [[Int]] = [[1, 2, 3, 4, 5, 6], [12, 11, 10, 9, 8, 7], [13, 14, 15, 16, 17, 18], [23, 22, 21, 20, 19]]
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                ZZAdventMockups.header()
                TodayCard(opened: false)
                VStack(spacing: 10) {
                    ForEach(Array(Self.rows.enumerated()), id: \.offset) { index, row in
                        HStack(spacing: 0) {
                            if index == 3 {
                                ZStack {
                                    Circle().fill(ZZAdventMockups.gold.opacity(0.22)).frame(width: 46, height: 46)
                                    Circle().strokeBorder(ZZAdventMockups.gold, lineWidth: 2).frame(width: 46, height: 46)
                                    SpriteView(speciesID: nil, size: 34, egg: .event(.christmas)).frame(width: 34, height: 34).opacity(0.6)
                                    Text("24").font(.system(size: 9, weight: .heavy)).padding(.horizontal, 4)
                                        .background(ZZAdventMockups.gold, in: Capsule()).foregroundStyle(.black).offset(y: 22)
                                }
                                .frame(width: 46)
                                connector
                            }
                            ForEach(Array(row.enumerated()), id: \.offset) { i, day in
                                if i > 0 { connector }
                                Door(day: day, state: ZZAdventMockups.state(day), size: 36, round: true)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 6)
                .designCard(padding: 10)
                ZZAdventMockups.footer
            }
            .padding(PopoverMetrics.padding)
        }
        private var connector: some View {
            Rectangle().fill(Color.secondary.opacity(0.4)).frame(width: 14, height: 2)
        }
    }

    // MARK: The Home banner

    struct HomeBanner: View {
        var body: some View {
            HStack(spacing: 10) {
                Image(systemName: "gift.fill").font(.system(size: 22)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(ZZAdventMockups.festive, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calendrier de l'Avent").font(.callout.weight(.bold))
                    Text("La case 5 t'attend, et une case en retard").font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Text("Ouvrir").font(.callout.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(ZZAdventMockups.festive, in: Capsule())
            }
            .padding(8)
            .background(LinearGradient(colors: [Color.red.opacity(0.22), Color.green.opacity(0.14)],
                                       startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(PopoverMetrics.padding)
        }
    }

    private func shot<V: View>(_ view: V, height: CGFloat, name: String, out: String, dark: Bool = true) async throws {
        let size = NSSize(width: PopoverMetrics.width, height: height)
        let host = NSHostingView(rootView: view
            .frame(width: size.width, height: size.height, alignment: .top)
            .background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, dark ? .dark : .light))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: -10000, y: -10000), size: size), styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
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

    /// Issue #205: the widest pair of type badges, French UI, as a team card lays them.
    func testBadgeWidths() {
        let l = L(.fr)
        var widest = (0.0, "")
        for a in PokemonType.allCases { for b in PokemonType.allCases where a != b {
            let host = NSHostingView(rootView: HStack(spacing: 2) { TypeMiniBadge(type: a, l: l); TypeMiniBadge(type: b, l: l) })
            let w = host.fittingSize.width
            if w > widest.0 { widest = (w, "\(a)+\(b)") }
        } }
        let card = widest.0 + 4
        print("BADGES widest pair \(widest.1) \(widest.0) pt; card \(card); six cards \(6 * card + 20) pt for \(PopoverMetrics.width - 2 * PopoverMetrics.padding - 16) pt")
    }

    func testMockups() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        try await shot(HomeBanner(), height: 76, name: "advent-banner.png", out: out)
        try await shot(GridConcept(), height: 362, name: "advent-a-grid.png", out: out)
        try await shot(GridConcept(opened: true), height: 362, name: "advent-a-grid-opened.png", out: out)
        try await shot(TreeConcept(), height: 470, name: "advent-b-tree.png", out: out)
        try await shot(TrackConcept(), height: 352, name: "advent-c-track.png", out: out)
    }
}
