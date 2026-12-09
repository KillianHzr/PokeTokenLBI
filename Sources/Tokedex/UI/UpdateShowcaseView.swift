import SwiftUI

/// Tokedex 3's colours: the fusion egg's (`FusionEggArt`), on a night sky.
private enum ShowcaseColor {
    static let violet = Color(red: 0.55, green: 0.36, blue: 0.86)
    static let cyan = Color(red: 0.32, green: 0.86, blue: 0.9)
    static let pink = Color(red: 1, green: 0.55, blue: 0.78)
    static let gold = Color(red: 0.98, green: 0.8, blue: 0.32)
    static let night = Color(red: 0.05, green: 0.03, blue: 0.12)
    static let dusk = Color(red: 0.14, green: 0.07, blue: 0.26)
    static let title = LinearGradient(colors: [gold, pink, cyan], startPoint: .leading, endPoint: .trailing)
    static let button = LinearGradient(colors: [violet, pink], startPoint: .leading, endPoint: .trailing)
}

/// The moments of an animation: 0 before `start`, 1 after `end`.
private enum Ease {
    static func linear(_ t: Double, _ start: Double, _ end: Double) -> Double {
        end > start ? min(1, max(0, (t - start) / (end - start))) : (t >= end ? 1 : 0)
    }
    static func smooth(_ t: Double, _ start: Double, _ end: Double) -> Double {
        let x = linear(t, start, end)
        return x * x * (3 - 2 * x)
    }
    static func out(_ t: Double, _ start: Double, _ end: Double) -> Double {
        let x = linear(t, start, end)
        return 1 - pow(1 - x, 3)
    }
    /// Past the end and back: a pop.
    static func back(_ t: Double, _ start: Double, _ end: Double) -> Double {
        let x = linear(t, start, end), c = 1.70158
        return 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2)
    }
}

/// The banner Tokedex 3 opens on after the update: it cannot be closed, its button starts the showcase.
@MainActor
struct UpdateShowcaseBanner: View {
    let l: L
    let onOpen: () -> Void
    /// Tests draw it at a moment.
    var frozenTime: Double?

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: frozenTime != nil)) { context in
            let t = frozenTime ?? context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 10) {
                Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none)
                    .frame(width: 40, height: 48)
                    .rotationEffect(.degrees(sin(t * 1.3) * 5), anchor: .bottom)
                    .offset(y: sin(t * 2.2) * 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.showcaseKicker.uppercased())
                        .font(.system(size: 9, weight: .heavy)).tracking(0.8)
                        .foregroundStyle(ShowcaseColor.gold).lineLimit(1)
                    Text("TOKEDEX 3").font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(ShowcaseColor.title).lineLimit(1)
                    Text(l.showcaseBannerBody).font(.caption).foregroundStyle(.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 2)
                Button(action: onOpen) {
                    Text(l.showcaseDiscover).font(.callout.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(ShowcaseColor.button))
                        .shadow(color: ShowcaseColor.pink.opacity(0.35 + 0.25 * sin(t * 3)), radius: 8)
                }
                .buttonStyle(.plain)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [ShowcaseColor.night, ShowcaseColor.dusk], startPoint: .leading, endPoint: .trailing)))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(AngularGradient(colors: [ShowcaseColor.violet, ShowcaseColor.cyan, ShowcaseColor.pink,
                                                       ShowcaseColor.gold, ShowcaseColor.violet],
                                              center: .center, angle: .degrees(t * 50)), lineWidth: 2))
            .shadow(color: ShowcaseColor.violet.opacity(0.45), radius: 10)
        }
        // Its pages' sprites, fetched while the banner waits.
        .task { await UpdateShowcaseView.prefetch() }
    }
}

/// Tokedex 3's showcase over the whole popover: two Pokémon fused before your eyes, then what fusions are, when they
/// open for this player, and where they are in the game (Killian, 2026-12-09). It plays once; only its last button
/// closes it.
@MainActor
struct UpdateShowcaseView: View {
    let store: CompanionStore
    let onDone: () -> Void
    /// Tests draw a page at a moment: the page and its seconds since it began.
    var frozen: (page: Int, time: Double)?

    static let minHeight: CGFloat = 600
    static let pageCount = 4
    /// The fusion the intro makes: Charizard's head on Venusaur's body.
    static let introFusion = FusionKey(head: 6, body: 3)
    static let gallery = [FusionKey(head: 25, body: 6), FusionKey(head: 150, body: 149), FusionKey(head: 94, body: 143),
                          FusionKey(head: 130, body: 6), FusionKey(head: 144, body: 25), FusionKey(head: 149, body: 248)]
    /// When each page's button comes: once its animation has said what it says.
    private static let readyAt: [Double] = [3.4, 1.4, 1.8, 1.2]

    @State private var page = 0
    @State private var pageStart = Date()
    @State private var opened = Date()

    /// The sprites the pages draw, fetched ahead.
    static func prefetch() async {
        for key in [introFusion] + gallery { _ = await FusionSpriteStore.shared.data(key, shiny: false) }
        for id in [6, 3] { _ = await SpriteStore.shared.data(speciesID: id, animated: false) }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: frozen != nil)) { context in
            let current = frozen?.page ?? page
            let t = frozen?.time ?? context.date.timeIntervalSince(pageStart)
            let clock = frozen.map { Double($0.page) * 4 + $0.time } ?? context.date.timeIntervalSince(opened)
            GeometryReader { geo in
                ZStack {
                    backdrop(clock, size: geo.size)
                    VStack(spacing: 0) {
                        Group {
                            switch current {
                            case 0: intro(t, size: geo.size)
                            case 1: countPage(t)
                            case 2: openPage(t)
                            default: everywherePage(t)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .id(current)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                        footer(current, t)
                    }
                    .padding(PopoverMetrics.padding)
                    // The fusion's flash, over the whole popover.
                    Rectangle().fill(.white).opacity(current == 0 ? Self.flash(t) * 0.55 : 0).allowsHitTesting(false)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        // Nothing under it answers: the showcase is closed by its last button only.
        .contentShape(Rectangle())
        .onTapGesture {}
        .task { await Self.prefetch() }
    }

    // MARK: The sky

    private func backdrop(_ time: Double, size: CGSize) -> some View {
        ZStack {
            LinearGradient(colors: [ShowcaseColor.night, ShowcaseColor.dusk], startPoint: .top, endPoint: .bottom)
            // Glows as radial gradients, not blurs: as soft, and far lighter to draw every frame.
            Self.glow(ShowcaseColor.violet.opacity(0.55), radius: 220)
                .offset(x: -90 + 40 * sin(time * 0.5), y: -size.height * 0.28 + 30 * cos(time * 0.4))
            Self.glow(ShowcaseColor.cyan.opacity(0.3), radius: 190)
                .offset(x: 110 + 30 * cos(time * 0.45), y: size.height * 0.3 + 25 * sin(time * 0.6))
            Canvas { context, canvas in
                for i in 0..<70 {
                    let x = Self.noise(Double(i) * 12.9898) * canvas.width
                    let y = Self.noise(Double(i) * 78.233) * canvas.height
                    let r = 0.6 + Self.noise(Double(i) * 3.7) * 1.4
                    let glow = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * (1 + Self.noise(Double(i)) * 2) + Double(i)))
                    context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(.white.opacity(glow * 0.8)))
                }
            }
        }
        .ignoresSafeArea()
    }

    private static func glow(_ color: Color, radius: CGFloat) -> some View {
        Circle().fill(RadialGradient(colors: [color, color.opacity(0)], center: .center, startRadius: 0, endRadius: radius))
            .frame(width: radius * 2, height: radius * 2)
    }

    /// A fixed pseudo-random number in 0..<1.
    private static func noise(_ seed: Double) -> Double {
        let x = sin(seed) * 43758.5453
        return x - x.rounded(.down)
    }

    // MARK: Page 1, the fusion made

    private func intro(_ t: Double, size: CGSize) -> some View {
        let center = CGPoint(x: (size.width - PopoverMetrics.padding * 2) / 2, y: size.height * 0.34)
        let arrive = Ease.out(t, 0.2, 1.0), merge = Ease.smooth(t, 1.3, 1.9)
        let gap = 95.0 * (1 - merge)
        let halves = 1 - Ease.linear(t, 1.75, 1.95)
        let flash = Self.flash(t)
        let pop = Ease.back(t, 2.0, 2.6)
        let titleIn = Ease.out(t, 2.5, 3.1)
        return ZStack {
            // The two Pokémon, each in its glow, come in and spin into one.
            ForEach(0..<2, id: \.self) { side in
                let sign: Double = side == 0 ? -1 : 1
                let start: Double = sign * (Double(size.width) / 2 + 80)
                let x: Double = Double(center.x) + start * (1 - arrive) + sign * gap * arrive
                ZStack {
                    Self.glow((side == 0 ? Color.orange : Color.green).opacity(0.5), radius: 70)
                    SpriteView(speciesID: side == 0 ? 6 : 3, size: 104)
                        .scaleEffect(x: side == 0 ? -1 : 1, y: 1)   // front sprites face left: both face the middle
                }
                .scaleEffect(1 - 0.75 * merge)
                .rotationEffect(.degrees(sign * 220 * merge))
                .opacity(halves)
                .position(x: x, y: center.y + sin(t * 3 + Double(side)) * 3 * (1 - merge))
            }
            helix(t).position(center)
            // The flash, then the fusion.
            Circle().fill(RadialGradient(colors: [.white, ShowcaseColor.pink.opacity(0.6), .clear], center: .center,
                                         startRadius: 0, endRadius: 160))
                .frame(width: 320, height: 320).opacity(flash).position(center)
            AngularGradient(colors: [ShowcaseColor.violet.opacity(0.0), ShowcaseColor.violet.opacity(0.55),
                                     ShowcaseColor.cyan.opacity(0.0), ShowcaseColor.pink.opacity(0.5),
                                     ShowcaseColor.violet.opacity(0.0)], center: .center, angle: .degrees(t * 25))
                .mask(Circle().fill(RadialGradient(colors: [.white, .clear], center: .center, startRadius: 20, endRadius: 130)))
                .frame(width: 260, height: 260).opacity(Ease.smooth(t, 2.0, 2.6) * 0.9).position(center)
            FusionSpriteView(key: Self.introFusion, size: 170)
                .scaleEffect(max(0.01, pop))
                .opacity(Ease.linear(t, 1.95, 2.1))
                .position(x: center.x, y: center.y + (t > 2.6 ? sin((t - 2.6) * 2) * 4 : 0))
            sparkles(t).position(center)
            // The title.
            VStack(spacing: 8) {
                Text(store.l.showcaseKicker.uppercased())
                    .font(.system(size: 10, weight: .heavy)).tracking(1.2).foregroundStyle(ShowcaseColor.gold)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(ShowcaseColor.gold.opacity(0.16)))
                    .opacity(titleIn)
                Text("TOKEDEX 3")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .tracking(3 + 14 * (1 - titleIn))
                    .foregroundStyle(ShowcaseColor.title)
                    .shadow(color: ShowcaseColor.pink.opacity(0.5), radius: 12)
                    .opacity(titleIn)
                    .offset(y: 12 * (1 - titleIn))
                Text(store.l.showcaseSubtitle)
                    .font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
                    .opacity(Ease.smooth(t, 2.9, 3.4))
            }
            .position(x: center.x, y: size.height * 0.68)
        }
    }

    /// The light as the two become one.
    private static func flash(_ t: Double) -> Double { Ease.smooth(t, 1.8, 1.95) * (1 - Ease.smooth(t, 1.95, 2.6)) }

    /// Two strands of light around the Pokémon as they fuse.
    private func helix(_ t: Double) -> some View {
        let shown = Ease.smooth(t, 0.9, 1.3) * (1 - Ease.smooth(t, 1.9, 2.2))
        return Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            for k in 0..<28 {
                let a = Double(k) / 28 * 2 * .pi + t * 2.4
                let wave = sin(a * 3 + t * 5) * 14
                for (strand, color) in [(0.0, ShowcaseColor.cyan), (.pi, ShowcaseColor.pink)] {
                    let r = 78 + wave * cos(strand)
                    let p = CGPoint(x: c.x + cos(a + strand / 6) * r, y: c.y + sin(a + strand / 6) * r * 0.55)
                    context.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(color))
                }
                if k % 4 == 0 {
                    let p = CGPoint(x: c.x + cos(a) * 78, y: c.y + sin(a) * 78 * 0.55)
                    context.fill(Path(ellipseIn: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)),
                                 with: .color(ShowcaseColor.gold))
                }
            }
        }
        .frame(width: 220, height: 160)
        .opacity(shown)
    }

    /// Sparks flying out of the fusion.
    private func sparkles(_ t: Double) -> some View {
        let p = Ease.linear(t, 2.0, 3.3)
        return ZStack {
            ForEach(0..<16, id: \.self) { i in
                let angle = Double(i) / 16 * 2 * .pi + Self.noise(Double(i) * 5.1) * 0.4
                let distance = 40 + (110 + Self.noise(Double(i) * 9.3) * 60) * (1 - pow(1 - p, 3))
                Image(systemName: "sparkle")
                    .font(.system(size: 8 + Self.noise(Double(i) * 2.2) * 8, weight: .bold))
                    .foregroundStyle([ShowcaseColor.gold, ShowcaseColor.cyan, ShowcaseColor.pink][i % 3])
                    .offset(x: cos(angle) * distance, y: sin(angle) * distance * 0.8)
                    .opacity(p > 0 ? 1 - p : 0)
            }
        }
    }

    // MARK: Page 2, every fusion there is

    private func countPage(_ t: Double) -> some View {
        let count = Int((Double(FusionCatalog.total) * Ease.out(t, 0.15, 1.5)).rounded())
        return VStack(spacing: 14) {
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                Text(count.formatted(.number.locale(store.language.displayLocale)))
                    .font(.system(size: 46, weight: .black, design: .rounded)).monospacedDigit()
                    .foregroundStyle(ShowcaseColor.title)
                    .shadow(color: ShowcaseColor.violet.opacity(0.6), radius: 10)
                Text(store.l.showcaseFusionsWord)
                    .font(.title3.weight(.bold)).foregroundStyle(.white.opacity(0.9))
            }
            .opacity(Ease.smooth(t, 0, 0.3))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(96), spacing: 10), count: 3), spacing: 10) {
                ForEach(Array(Self.gallery.enumerated()), id: \.offset) { i, key in
                    let start = 0.35 + Double(i) * 0.12
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.1), lineWidth: 1))
                        FusionSpriteView(key: key, size: 84)
                            .offset(y: sin(t * 2 + Double(i)) * 2)
                    }
                    .frame(width: 96, height: 92)
                    .scaleEffect(max(0.01, Ease.back(t, start, start + 0.45)))
                    .opacity(Ease.linear(t, start, start + 0.15))
                }
            }
            Text(store.l.showcaseCountBody)
                .font(.callout).foregroundStyle(.white.opacity(0.85)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(Ease.smooth(t, 1.1, 1.5))
            Spacer(minLength: 0)
        }
    }

    // MARK: Page 3, when they open for this player

    private func openPage(_ t: Double) -> some View {
        let have = min(store.graduatedSpeciesIDs.count, FusionCatalog.unlockSpeciesCount)
        let open = store.fusionsOpen
        let fill = Ease.out(t, 0.3, 1.5) * Double(have) / Double(FusionCatalog.unlockSpeciesCount)
        let shown = Int((Double(have) * Ease.out(t, 0.3, 1.5)).rounded())
        return VStack(spacing: 16) {
            Spacer(minLength: 0)
            Text(store.l.showcaseOpenTitle)
                .font(.title2.weight(.heavy)).foregroundStyle(.white)
                .opacity(Ease.smooth(t, 0, 0.3))
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 14)
                Circle().trim(from: 0, to: fill)
                    .stroke(AngularGradient(colors: [ShowcaseColor.violet, ShowcaseColor.cyan, ShowcaseColor.pink,
                                                     ShowcaseColor.violet], center: .center),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: ShowcaseColor.cyan.opacity(0.5), radius: 8)
                VStack(spacing: 0) {
                    Text("\(shown)").font(.system(size: 36, weight: .black, design: .rounded)).monospacedDigit()
                        .foregroundStyle(.white)
                    Text("/ \(FusionCatalog.unlockSpeciesCount)").font(.callout.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none)
                    .frame(width: 48, height: 58)
                    .rotationEffect(.degrees(sin(t * 1.6) * 6), anchor: .bottom)
                    .offset(x: 70, y: 58)
                if open {
                    // A glyph says it, not the colour alone.
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 30)).foregroundStyle(ShowcaseColor.gold)
                        .scaleEffect(max(0.01, Ease.back(t, 1.5, 1.9)))
                        .offset(x: -66, y: -58)
                }
            }
            .frame(width: 160, height: 160)
            Text(open ? store.l.showcaseOpenNow : store.l.showcaseOpenLater(FusionCatalog.unlockSpeciesCount - have))
                .font(.callout.weight(.semibold)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(Ease.smooth(t, 1.2, 1.6))
            hatchSwitch(t)
            Label(store.l.showcaseFaster, systemImage: "bolt.fill")
                .font(.caption.weight(.semibold)).foregroundStyle(ShowcaseColor.gold)
                .opacity(Ease.smooth(t, 1.6, 2.0))
            Spacer(minLength: 0)
        }
    }

    /// Home's Pokémon | Fusions switch, drawn, its knob moving to Fusions.
    private func hatchSwitch(_ t: Double) -> some View {
        let move = Ease.smooth(t, 1.7, 2.2)
        return ZStack(alignment: .leading) {
            Capsule().fill(.white.opacity(0.08))
            GeometryReader { geo in
                Capsule().fill(ShowcaseColor.button)
                    .frame(width: geo.size.width / 2 - 4)
                    .offset(x: 2 + (geo.size.width / 2) * move, y: 2)
                    .frame(height: geo.size.height - 4)
            }
            HStack(spacing: 0) {
                Text(store.l.hatchModePokemon).frame(maxWidth: .infinity)
                Text(store.l.hatchModeFusion).frame(maxWidth: .infinity)
            }
            .font(.callout.weight(.bold)).foregroundStyle(.white)
        }
        .frame(width: 220, height: 32)
        .opacity(Ease.smooth(t, 1.4, 1.7))
    }

    // MARK: Page 4, all through the game

    private func everywherePage(_ t: Double) -> some View {
        let rows: [(AnyView, String)] = [
            (AnyView(FusionSpriteView(key: FusionKey(head: 150, body: 149), size: 48)), store.l.showcaseDex),
            (AnyView(labImage), store.l.showcaseLab),
            (AnyView(ItemIconView(kind: .superSplicers, size: 36)), store.l.showcaseItems),
            (AnyView(ItemIconView(kind: .mewDNA, size: 40)), store.l.showcaseArtifacts),
        ]
        return VStack(alignment: .leading, spacing: 12) {
            Spacer(minLength: 0)
            Text(store.l.showcaseEverywhereTitle)
                .font(.title2.weight(.heavy)).foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .opacity(Ease.smooth(t, 0, 0.3))
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                let start = 0.2 + Double(i) * 0.18
                HStack(spacing: 12) {
                    row.0.frame(width: 52, height: 52)
                        .background(Circle().fill(.white.opacity(0.07)))
                    Text(row.1).font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.1), lineWidth: 1))
                .offset(x: 260 * (1 - Ease.back(t, start, start + 0.5)))
                .opacity(Ease.linear(t, start, start + 0.2))
            }
            Spacer(minLength: 0)
        }
    }

    private var labImage: some View {
        Group {
            if let image = DungeonSprites.image(.cinnabarLab) {
                Image(nsImage: NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height)))
                    .resizable().interpolation(.none).frame(width: 48, height: 48)
            }
        }
    }

    // MARK: The way on

    private func footer(_ current: Int, _ t: Double) -> some View {
        let last = current == Self.pageCount - 1
        let ready = Ease.smooth(t, Self.readyAt[current], Self.readyAt[current] + 0.4)
        return HStack {
            HStack(spacing: 6) {
                ForEach(0..<Self.pageCount, id: \.self) { i in
                    Capsule().fill(i == current ? Color.white : .white.opacity(0.25))
                        .frame(width: i == current ? 18 : 7, height: 7)
                }
            }
            Spacer()
            Button {
                if last {
                    onDone()
                } else {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        page = current + 1
                        pageStart = Date()
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(last ? store.l.showcaseDone : store.l.showcaseNext)
                    if !last { Image(systemName: "chevron.right") }
                }
                .font(.callout.weight(.bold)).foregroundStyle(.white)
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(Capsule().fill(ShowcaseColor.button))
                .shadow(color: ShowcaseColor.pink.opacity(0.5), radius: 10)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
            .opacity(ready)
            .allowsHitTesting(ready > 0.5)
        }
        .padding(.top, 8)
    }
}
