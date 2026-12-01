import SwiftUI

/// The Advent calendar (issue #225, the owner's pick of 2026-12-01: "le sapin"): the boxes are baubles on a tree, from
/// box 1 on its trunk up to 23, the Christmas Egg in the star (box 24); under it, the box selected, to open or to read.
/// Each state says itself in a glyph, never in a color alone: opened, its gift and a check; waiting, a gift (today's
/// filled and ringed, a late one dashed); to come, a lock; closed, a cross.
@MainActor
struct AdventCalendarScreen: View {
    let store: CompanionStore
    let onBag: () -> Void
    let onBack: () -> Void
    @State private var selected: Int?

    enum DoorState: Equatable { case opened, today, late, locked, closed }

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Button { onBack() } label: {
                    Label(l.back, systemImage: "chevron.left").labelStyle(.titleAndIcon)
                }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
                Spacer(minLength: 4)
                Text(l.adventTitle).font(.headline)
            }
            if store.adventProgress != nil {
                AdventTree(store: store, selected: current, state: state(of:)) { selected = $0 }
                    .frame(maxWidth: .infinity)
                AdventBoxCard(store: store, day: current, state: state(of: current), onBag: onBag) { selected = $0 }
                Label(l.adventCatchUp, systemImage: "calendar.badge.clock")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(PopoverMetrics.padding)
    }

    /// The box shown under the tree: the one picked, else the first waiting (today's first), else today's.
    private var current: Int {
        if let selected { return selected }
        let waiting = store.adventWaiting
        if let today = store.adventToday, waiting.contains(today) { return today }
        return waiting.first ?? store.adventToday ?? AdventCalendar.boxes
    }

    func state(of day: Int) -> DoorState {
        guard let progress = store.adventProgress else { return .closed }
        if progress.opened.contains(day) { return .opened }
        if store.adventOpenable?.contains(day) == true { return day == store.adventToday ? .today : .late }
        if let today = store.adventToday, day > today { return .locked }
        return .closed
    }
}

/// The tree: five rows of baubles on the branches, three on the trunk, the star on top.
@MainActor
struct AdventTree: View {
    let store: CompanionStore
    let selected: Int
    let state: (Int) -> AdventCalendarScreen.DoorState
    let onPick: (Int) -> Void

    static let width: CGFloat = 332
    static let height: CGFloat = 330
    static let door: CGFloat = 38
    static let gap: CGFloat = 6
    /// The branches' rows from the top, each with its height, then the trunk's.
    static let rows: [(days: [Int], y: CGFloat)] = [
        ([22, 23], 76), ([19, 20, 21], 120), ([15, 16, 17, 18], 164), ([10, 11, 12, 13, 14], 208),
        ([4, 5, 6, 7, 8, 9], 252), ([1, 2, 3], 302),
    ]
    static let pine = Color(.sRGB, red: 0.13, green: 0.45, blue: 0.28)
    static let trunk = Color(.sRGB, red: 0.42, green: 0.28, blue: 0.17)
    static let gold = Color(.sRGB, red: 1.0, green: 0.80, blue: 0.30)

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 6).fill(Self.trunk.opacity(0.85))
                .frame(width: 150, height: 46).position(x: Self.width / 2, y: 302)
            AdventTreeShape().fill(LinearGradient(colors: [Self.pine.opacity(0.85), Self.pine.opacity(0.55)],
                                                  startPoint: .top, endPoint: .bottom))
                .frame(width: Self.width, height: 282)
            star.position(x: Self.width / 2, y: 30)
            ForEach(Self.rows, id: \.y) { row in
                let span = CGFloat(row.days.count) * Self.door + CGFloat(row.days.count - 1) * Self.gap
                ForEach(Array(row.days.enumerated()), id: \.element) { index, day in
                    AdventDoor(store: store, day: day, state: state(day), selected: selected == day)
                        .onTapGesture { onPick(day) }
                        .position(x: (Self.width - span) / 2 + Self.door / 2 + CGFloat(index) * (Self.door + Self.gap), y: row.y)
                }
            }
        }
        .frame(width: Self.width, height: Self.height)
    }

    /// Box 24: the Christmas Egg in the star.
    private var star: some View {
        let doorState = state(AdventCalendar.boxes)
        return ZStack {
            Image(systemName: "star.fill").font(.system(size: 60)).foregroundStyle(Self.gold)
            SpriteView(speciesID: nil, size: 30, egg: .event(.christmas))
                .frame(width: 30, height: 30).opacity(doorState == .locked || doorState == .closed ? 0.5 : 1)
                .offset(y: 3)
            AdventDoor.mark(doorState).font(.system(size: 11, weight: .bold)).offset(x: 17, y: 17)
        }
        .frame(width: 64, height: 60)
        .overlay {
            if selected == AdventCalendar.boxes {
                Circle().strokeBorder(Design.actionColor, lineWidth: 2).frame(width: 66, height: 66).offset(y: 3)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onPick(AdventCalendar.boxes) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.l.adventBox(AdventCalendar.boxes))
        .accessibilityAddTraits(.isButton)
    }
}

/// Three overlapping tiers, each wide enough at its rows for their baubles.
struct AdventTreeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        // (apex y, base y, half width at the base), in the tree's points (`AdventTree.height`).
        let tiers: [(CGFloat, CGFloat, CGFloat)] = [(10, 140, 92), (68, 212, 128), (126, 282, 162)]
        let scale = rect.height / 282
        for (apex, base, half) in tiers {
            p.move(to: CGPoint(x: rect.midX, y: rect.minY + apex * scale))
            p.addLine(to: CGPoint(x: rect.midX + half, y: rect.minY + base * scale))
            p.addLine(to: CGPoint(x: rect.midX - half, y: rect.minY + base * scale))
            p.closeSubpath()
        }
        return p
    }
}

/// One bauble.
@MainActor
struct AdventDoor: View {
    let store: CompanionStore
    let day: Int
    let state: AdventCalendarScreen.DoorState
    let selected: Bool

    static let festive = Color(.sRGB, red: 0.80, green: 0.18, blue: 0.22)

    var body: some View {
        let size = AdventTree.door
        ZStack {
            Circle().fill(fill)
            switch state {
            case .today: Circle().strokeBorder(Color.white.opacity(0.9), lineWidth: 2)
            case .late: Circle().strokeBorder(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2]))
            default: EmptyView()
            }
            content(size)
        }
        .frame(width: size, height: size)
        .overlay {
            if selected { Circle().strokeBorder(Design.actionColor, lineWidth: 2).frame(width: size + 6, height: size + 6) }
        }
        .contentShape(Circle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.l.adventBox(day))
        .accessibilityAddTraits(.isButton)
    }

    private var fill: AnyShapeStyle {
        switch state {
        case .today: AnyShapeStyle(LinearGradient(colors: [Self.festive, Self.festive.opacity(0.75)], startPoint: .top, endPoint: .bottom))
        case .opened: AnyShapeStyle(Color.black.opacity(0.28))
        case .late: AnyShapeStyle(Color.white.opacity(0.2))
        case .locked, .closed: AnyShapeStyle(Color.white.opacity(0.12))
        }
    }

    @ViewBuilder
    private func content(_ size: CGFloat) -> some View {
        switch state {
        case .opened:
            if let gift = store.adventGifts(day).first {
                AdventGiftIcon(gift: gift, size: size * 0.6)
                    .overlay(alignment: .bottomTrailing) { Self.mark(.opened).font(.system(size: 9, weight: .bold)).offset(x: 6, y: 4) }
            }
        case .today, .late:
            VStack(spacing: 0) {
                Image(systemName: state == .today ? "gift.fill" : "gift").font(.system(size: size * 0.26))
                Text("\(day)").font(.system(size: size * 0.24, weight: .heavy, design: .rounded))
            }
            .foregroundStyle(.white)
        case .locked, .closed:
            VStack(spacing: 0) {
                Text("\(day)").font(.system(size: size * 0.3, weight: .semibold, design: .rounded))
                Self.mark(state).font(.system(size: size * 0.16))
            }
            .foregroundStyle(.white.opacity(0.75))
        }
    }

    /// The state's glyph: a check opened, a gift waiting, a lock to come, a cross closed.
    @ViewBuilder
    static func mark(_ state: AdventCalendarScreen.DoorState) -> some View {
        switch state {
        case .opened: Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, Color.readableGreen)
        case .today, .late: Image(systemName: "gift.fill").foregroundStyle(.white)
        case .locked: Image(systemName: "lock.fill").foregroundStyle(.white.opacity(0.85))
        case .closed: Image(systemName: "xmark").foregroundStyle(.white.opacity(0.85))
        }
    }
}

/// A gift's picture: the item's, or the egg the app draws.
@MainActor
struct AdventGiftIcon: View {
    let gift: AdventCalendar.Gift
    let size: CGFloat

    var body: some View {
        switch gift {
        case .item(let kind, _): ItemIconView(kind: kind, size: size)
        case .costumeEgg: SpriteView(speciesID: nil, size: size, egg: .costume(12)).frame(width: size, height: size)
        case .christmasEgg: SpriteView(speciesID: nil, size: size, egg: .event(.christmas)).frame(width: size, height: size)
        }
    }
}

/// The box selected, under the tree: to open, opened with what it gave, to come, or closed.
@MainActor
struct AdventBoxCard: View {
    let store: CompanionStore
    let day: Int
    let state: AdventCalendarScreen.DoorState
    let onBag: () -> Void
    /// The box just opened: it stays shown with what it gave.
    let onOpened: (Int) -> Void

    var body: some View {
        let l = store.l
        HStack(spacing: 10) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(title(l)).font(.callout.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(detail(l)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            switch state {
            case .today, .late:
                Button(l.adventOpen) {
                    guard store.openAdventBox(day) != nil else { return }
                    onOpened(day)
                }
                    .buttonStyle(.borderedProminent).controlSize(.small).tint(AdventDoor.festive)
            case .opened:
                Button(l.treasureOpenBag) { onBag() }.buttonStyle(.bordered).controlSize(.small)
            case .locked, .closed:
                EmptyView()
            }
        }
        .designCard(padding: 10)
    }

    @ViewBuilder
    private var icon: some View {
        switch state {
        case .opened:
            let gifts = store.adventGifts(day)
            HStack(spacing: -6) { ForEach(Array(gifts.enumerated()), id: \.offset) { AdventGiftIcon(gift: $0.element, size: 32) } }
        case .today, .late:
            Image(systemName: "gift.fill").font(.system(size: 22)).foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(AdventDoor.festive, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        case .locked, .closed:
            Image(systemName: state == .locked ? "lock.fill" : "xmark").font(.system(size: 18)).foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
    }

    private func title(_ l: L) -> String {
        if state == .opened { return l.adventBoxOpened(day) }
        guard let date = date(template: "EEEEdMMMM") else { return l.adventBox(day) }
        return "\(l.adventBox(day)) · \(date)"
    }

    private func detail(_ l: L) -> String {
        let teaser = day == AdventCalendar.boxes ? l.adventLastBox(l.eventEggName(.christmas)) : nil
        switch state {
        case .opened: return l.adventInBag(l.adventGifts(store.adventGifts(day)))
        case .today, .late: return teaser ?? l.adventSurprise
        case .locked:
            let opens = l.adventOpensOn(date(template: "dMMMM") ?? "\(day)")
            return teaser.map { "\(opens) · \($0)" } ?? opens
        case .closed: return l.adventBoxClosed
        }
    }

    private func date(template: String) -> String? {
        let calendar = LocalUsageReader.gregorianCalendar()
        guard let year = store.adventProgress?.year, let date = AdventCalendar.date(of: day, year: year, calendar: calendar) else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.locale = store.language.displayLocale
        formatter.calendar = calendar
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}

/// The Home news page of the Advent calendar's boxes waiting: today's, those from the days before; after the 24th, those
/// left until January 15. It never tells what a box holds.
@MainActor
struct AdventBanner: View {
    let store: CompanionStore
    let onOpen: () -> Void

    var body: some View {
        let l = store.l
        let waiting = store.adventWaiting
        if !waiting.isEmpty {
            let today = store.adventToday.flatMap { waiting.contains($0) ? $0 : nil }
            HStack(spacing: 10) {
                Image(systemName: "gift.fill").font(.system(size: 22)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(AdventDoor.festive, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.adventTitle).font(.callout.weight(.bold))
                    Text(l.adventBannerBody(today: today, late: waiting.count - (today == nil ? 0 : 1),
                                            afterChristmas: store.adventToday == nil))
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Button(l.adventOpen, action: onOpen)
                    .buttonStyle(.borderedProminent).controlSize(.small).tint(AdventDoor.festive)
            }
            .padding(8)
            .background(LinearGradient(colors: [Color.red.opacity(0.22), Color.green.opacity(0.14)],
                                       startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}
