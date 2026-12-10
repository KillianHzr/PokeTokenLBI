import SwiftUI

/// The moments of an animation: 0 before `start`, 1 after `end`.
private enum Ease {
    static func linear(_ t: Double, _ start: Double, _ end: Double) -> Double {
        end > start ? min(1, max(0, (t - start) / (end - start))) : (t >= end ? 1 : 0)
    }
    static func smooth(_ t: Double, _ start: Double, _ end: Double) -> Double {
        let x = linear(t, start, end)
        return x * x * (3 - 2 * x)
    }
    static func inOut(_ t: Double, _ start: Double, _ end: Double) -> Double {
        let x = linear(t, start, end)
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }
    static func out(_ t: Double, _ start: Double, _ end: Double) -> Double {
        1 - pow(1 - linear(t, start, end), 3)
    }
}

/// The banner Tokedex 3 opens on after the update, made as the app's other banners (an animated egg, a title, a line,
/// a tinted button on its colours): the fusion egg, and fusions passing behind. It cannot be closed; its button starts
/// the showcase.
@MainActor
struct UpdateShowcaseBanner: View {
    let store: CompanionStore
    let onOpen: () -> Void
    /// Tests draw the passing fusions at a moment.
    var frozenTime: Double?

    static let violet = Color(red: 0.55, green: 0.36, blue: 0.86)
    static let cyan = Color(red: 0.32, green: 0.86, blue: 0.9)

    var body: some View {
        let l = store.l
        HStack(spacing: 10) {
            SpriteView(speciesID: nil, size: 40, animated: frozenTime == nil, egg: .fusion)
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(l.showcaseBannerTitle).font(.callout.weight(.bold))
                Text(l.showcaseBannerLine).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Button(l.showcaseSee, action: onOpen)
                .buttonStyle(.borderedProminent).controlSize(.small).tint(Self.violet)
        }
        .padding(8)
        .background {
            ZStack {
                LinearGradient(colors: [Self.violet.opacity(0.24), Self.cyan.opacity(0.14)], startPoint: .leading,
                               endPoint: .trailing)
                passing
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .task { await UpdateShowcaseView.prefetch(first: UpdateShowcaseView.pair(for: store)) }
    }

    /// Fusions passing slowly behind, faded out under the text: the wall the showcase ends on.
    private var passing: some View {
        let keys = UpdateShowcaseView.gallery, width = 46.0
        return TimelineView(.animation(minimumInterval: 1.0 / 20, paused: frozenTime != nil)) { context in
            let t = frozenTime ?? context.date.timeIntervalSinceReferenceDate
            let shift = (t * 9).truncatingRemainder(dividingBy: width * Double(keys.count))
            HStack(spacing: 0) {
                ForEach(0..<(keys.count * 2), id: \.self) { i in
                    FusionSpriteView(key: keys[i % keys.count], size: 40).frame(width: width)
                }
            }
            .offset(x: -shift)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .opacity(0.22)
        .mask(LinearGradient(colors: [.clear, .clear, .black], startPoint: .leading, endPoint: .trailing))
        .allowsHitTesting(false)
    }
}

/// Tokedex 3's showcase over the whole popover, one sequence on black (Killian, 2026-12-09): the player's Pokémon and
/// a partner come apart into their own pixels, which fly and build their fusion; the camera pulls back until it is one
/// tile in a wall of fusions; "Fusions." comes down on it.
@MainActor
struct UpdateShowcaseView: View {
    let store: CompanionStore
    let onDone: () -> Void
    /// Tests draw a moment: its seconds since the start.
    var frozenTime: Double?

    static let minHeight: CGFloat = 600
    /// How much the app under it is blurred, and darkened.
    static let blur: CGFloat = 14
    static let shade = 0.6
    /// The design's own size: the scene is laid out on it and centred in the popover.
    static let stage = CGSize(width: PopoverMetrics.width, height: 600)
    static let gallery = [FusionKey(head: 25, body: 6), FusionKey(head: 150, body: 149), FusionKey(head: 94, body: 143),
                          FusionKey(head: 130, body: 6), FusionKey(head: 144, body: 25), FusionKey(head: 149, body: 248)]
    /// The heads whose whole sheets make the wall, beside the fusion's own.
    static let wallHeads = [25, 150, 94, 6]
    /// The partners, the first one that is not the player's own Pokémon.
    static let partners = [94, 149, 6, 130, 143, 25]
    static let fusionRect = CGRect(x: 72, y: 110, width: 216, height: 216)
    static let firstRect = CGRect(x: 18, y: 190, width: 140, height: 136)
    static let secondRect = CGRect(x: 202, y: 190, width: 140, height: 136)
    /// The whole sequence: the fusion, then the tour, then its button.
    static var length: Double { Beat.end + 0.6 }

    @State private var scene: Scene?
    @State private var started = Date()
    @State private var settled = false

    /// What the sequence draws, read once.
    struct Scene {
        let key: FusionKey
        let first: PixelSprite
        let second: PixelSprite
        let fusion: PixelSprite
        let morph: FusionMorph
        let wall: CGImage?
        let cell: CGRect
    }

    /// The fusion the showcase makes, read once a launch: the player's two Pokémon most sent into dungeons that
    /// fuse, the most sent as the head (Killian, 2026-12-09). Short of two, the one raised, the last graduated, the
    /// favourites, the graduated species, then fixed ones.
    static var chosen: FusionKey?

    static func pair(for store: CompanionStore) -> FusionKey {
        if let chosen { return chosen }
        func fuses(_ id: Int) -> Bool { FusionCatalog.number(speciesID: id, form: nil) != nil }
        var two = Array(mostSentIntoDungeons(store).prefix(2))
        let more = [store.state.active?.currentID, store.state.dex.last?.finalID, store.representativeSpeciesID]
            .compactMap { $0 } + store.favoriteSpeciesIDs.sorted() + store.graduatedSpeciesIDs.sorted() + partners
        for id in more where two.count < 2 && fuses(id) && !two.contains(id) { two.append(id) }
        let key = FusionKey(head: two[0], body: two[1])
        chosen = key
        return key
    }

    /// The species the player sent into dungeons, the most sent first, among those that fuse: the kept teams of the
    /// latest expeditions (`DungeonRunRecord.journalsKept`) and the one under way. A Mega or another battle form counts
    /// as its Pokémon; a fusion sent counts for neither half.
    static func mostSentIntoDungeons(_ store: CompanionStore) -> [Int] {
        let dungeons = store.state.dungeons
        let teams = dungeons.history.compactMap(\.team) + [dungeons.expedition?.team].compactMap { $0 }
        var sent: [Int: Int] = [:]
        for member in teams.joined() where member.spec.fusion == nil
            && FusionCatalog.number(speciesID: member.spec.speciesID, form: nil) != nil {
            sent[member.spec.speciesID, default: 0] += 1
        }
        return sent.sorted { ($0.value, -$0.key) > ($1.value, -$1.key) }.map(\.key)
    }

    /// The sprites and sheets the sequence draws, fetched ahead while the banner waits.
    static func prefetch(first key: FusionKey?) async {
        for key in gallery + ShowcaseTour.keys + [key].compactMap({ $0 }) { _ = await FusionImageCache.load(key, shiny: false) }
        for head in wallHeads + [key?.headNumber].compactMap({ $0 }) { _ = await FusionSpriteStore.shared.sheetImage(head: head) }
        if let key { for id in [key.head, key.body] { _ = await SpriteStore.shared.data(speciesID: id, animated: false) } }
        for id in ShowcaseTour.species { _ = await SpriteStore.shared.data(speciesID: id, animated: false) }
    }

    static func makeScene(_ key: FusionKey) async -> Scene? {
        await prefetch(first: key)
        guard let firstPNG = await SpriteStore.shared.data(speciesID: key.head, animated: false),
              let secondPNG = await SpriteStore.shared.data(speciesID: key.body, animated: false),
              let fusionPNG = await FusionSpriteStore.shared.data(key, shiny: false),
              let first = PixelSprite(png: firstPNG, maxSide: 70), let second = PixelSprite(png: secondPNG, maxSide: 70),
              let fusion = PixelSprite(png: fusionPNG, maxSide: FusionSpriteStore.cell) else { return nil }
        let partner = second.mirrored
        let morph = FusionMorph(first: first, firstRect: firstRect, second: partner, secondRect: secondRect,
                                fusion: fusion, fusionRect: fusionRect)
        return Scene(key: key, first: first, second: partner, fusion: fusion, morph: morph,
                     wall: await FusionWall.build(center: key, heads: [key.headNumber].compactMap { $0 } + wallHeads),
                     cell: fusion.sourceRect(side: FusionSpriteStore.cell, in: fusionRect))
    }

    var body: some View {
        ZStack {
            // The app shows through, blurred (`PopoverView`) and darkened.
            Color.black.opacity(Self.shade)
            if let scene {
                TimelineView(.animation(minimumInterval: 1.0 / 30, paused: frozenTime != nil || settled)) { context in
                    let t = frozenTime ?? context.date.timeIntervalSince(started)
                    stage(scene, t).frame(width: Self.stage.width, height: Self.stage.height)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        // Nothing under it answers: only its button closes it.
        .contentShape(Rectangle())
        .onTapGesture {}
        .task {
            guard scene == nil else { return }
            let key = Self.pair(for: store)
            for name in [key] + ShowcaseTour.raised { await store.loadFusionNames(name) }
            scene = await Self.makeScene(key)
            started = Date()
            if scene == nil { onDone() }
            try? await Task.sleep(for: .seconds(Self.length + 0.5))
            settled = true
        }
    }

    /// The sequence's beats, in seconds.
    private enum Beat {
        static let helixIn = 1.15, helixOut = 2.75, built = 3.85
        static let zoom = 4.25, zoomEnd = 6.25
        static let title = 5.9
        /// The tour of the app, after the title; its button at its end.
        static let tour = 7.4
        static var end: Double { tour + ShowcaseTour.length }
    }

    private func stage(_ scene: Scene, _ t: Double) -> some View {
        let zoom = Ease.inOut(t, Beat.zoom, Beat.zoomEnd)
        let dim = Ease.smooth(t, Beat.title - 0.2, Beat.title + 0.5)
        let titleIn = Ease.out(t, Beat.title, Beat.title + 0.6)
        // The fusion and its wall give way to the tour.
        let intro = 1 - Ease.smooth(t, Beat.tour - 0.35, Beat.tour + 0.1)
        let tour = Ease.smooth(t, Beat.tour - 0.05, Beat.tour + 0.45)
        return ZStack {
            ZStack {
            Canvas { context, _ in
                draw(scene, t: t, zoom: zoom, in: &context)
            }
            Color.black.opacity(0.62 * dim)
            VStack(spacing: 6) {
                Text("TOKEDEX 3")
                    .font(.system(size: 11, weight: .semibold)).tracking(3).foregroundStyle(.white.opacity(0.55))
                    .opacity(Ease.smooth(t, Beat.title + 0.2, Beat.title + 0.7))
                Text(store.l.showcaseTitle)
                    .font(.system(size: 62, weight: .heavy)).tracking(-1.5).foregroundStyle(.white)
                    .scaleEffect(1.06 - 0.06 * titleIn)
                    .opacity(titleIn)
                Text("\(Self.count(t).formatted(.number.locale(store.language.displayLocale))) \(store.l.showcaseFusionsWord)")
                    .font(.system(size: 15, weight: .medium)).monospacedDigit().foregroundStyle(.white.opacity(0.75))
                    .opacity(Ease.smooth(t, Beat.title + 0.1, Beat.title + 0.4))
            }
            .offset(y: -10)
            // The fusion's name, under it, while it stands alone.
            Text(store.fusionName(scene.key, language: store.language) ?? "")
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                .opacity(Ease.smooth(t, Beat.built - 0.15, Beat.built + 0.1) * (1 - Ease.smooth(t, Beat.zoom, Beat.zoom + 0.2)))
                .position(x: Self.fusionRect.midX, y: Self.fusionRect.maxY + 26)
            }
            .opacity(intro)
            if t > Beat.tour - 0.1 {
                ShowcaseTour(store: store, t: t - Beat.tour)
                    .opacity(tour)
                    .offset(y: 24 * (1 - tour))
            }
            VStack {
                Spacer()
                Button(action: onDone) {
                    Text(store.l.tourGo).font(.system(size: 13, weight: .semibold)).foregroundStyle(.black)
                        .padding(.horizontal, 22).padding(.vertical, 8)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .opacity(Ease.smooth(t, Beat.end - 0.3, Beat.end + 0.1))
                .allowsHitTesting(t > Beat.end - 0.2)
                .padding(.bottom, 22)
            }
        }
    }

    /// The count under the title, rising to every fusion there is.
    private static func count(_ t: Double) -> Int {
        Int((Double(FusionCatalog.total) * Ease.out(t, Beat.title + 0.1, Beat.title + 0.9)).rounded())
    }

    // MARK: Drawing

    /// Where a particle stands on the double helix at `t`, and how near it is (-1 behind, 1 in front): the two strands
    /// turn about the stage's middle, faster and faster.
    private static func helixPoint(_ p: FusionMorph.Particle, _ t: Double) -> (CGPoint, Double) {
        let top: Double = fusionRect.minY - 6, height: Double = fusionRect.height + 12
        let elapsed: Double = max(0, t - Beat.helixIn)
        let spin: Double = elapsed * 3.2 + pow(max(0, t - 2.2), 2) * 5
        // Each pixel a little off its strand's line, so the strand has a body.
        let spread = FusionMorph.noise(p.from.x * 7.1 + p.from.y * 3.3) - 0.5
        let angle: Double = 2 * Double.pi * 1.6 * p.helix + spin + (p.strand == 0 ? 0 : Double.pi) + spread * 0.5
        let radius: Double = 54 + (FusionMorph.noise(p.from.y * 5.7 + p.from.x) - 0.5) * 12, middle: Double = stage.width / 2
        return (CGPoint(x: middle + radius * sin(angle), y: top + p.helix * height + spread * 6), cos(angle))
    }

    /// The helix's rungs, faint, between its two strands.
    private static func rungs(_ t: Double, in context: inout GraphicsContext, scale: Double, from: CGPoint, centre: CGPoint) {
        let shown = Ease.smooth(t, Beat.helixIn + 0.5, Beat.helixIn + 0.9) * (1 - Ease.smooth(t, Beat.helixOut, Beat.helixOut + 0.3))
        guard shown > 0 else { return }
        let top: Double = fusionRect.minY - 6, height: Double = fusionRect.height + 12
        let spin: Double = max(0, t - Beat.helixIn) * 3.2 + pow(max(0, t - 2.2), 2) * 5
        for i in 0..<14 {
            let u = (Double(i) + 0.5) / 14
            let angle = 2 * Double.pi * 1.6 * u + spin
            let y: Double = top + u * height, half: Double = 54 * sin(angle)
            func moved(_ x: Double) -> CGPoint {
                CGPoint(x: centre.x + (x - from.x) * scale, y: centre.y + (y - from.y) * scale)
            }
            var line = Path()
            let middle: Double = Double(stage.width) / 2
            line.move(to: moved(middle - half))
            line.addLine(to: moved(middle + half))
            context.stroke(line, with: .color(.white.opacity(0.16 * shown)), lineWidth: 1.2)
        }
    }

    private func draw(_ scene: Scene, t: Double, zoom: Double, in context: inout GraphicsContext) {
        // The camera: the fusion's cell, as big as the fusion is drawn, shrinks to one tile of the wall, its centre
        // going to the stage's.
        let start = scene.cell.width, end = Self.stage.width / Double(FusionWall.columns) * 1.08
        let tile = start * pow(end / start, zoom)
        let scale = tile / start
        let from = CGPoint(x: scene.cell.midX, y: scene.cell.midY)
        let centre = CGPoint(x: from.x + (Self.stage.width / 2 - from.x) * zoom,
                             y: from.y + (Self.stage.height / 2 - from.y) * zoom)
        if let wall = scene.wall, zoom > 0 {
            let width = tile * Double(FusionWall.columns), height = tile * Double(FusionWall.rows)
            context.opacity = Ease.smooth(zoom, 0, 0.12)
            context.draw(Image(decorative: wall, scale: 1).interpolation(tile > 24 ? .none : .medium),
                         in: CGRect(x: centre.x - width / 2, y: centre.y - height / 2, width: width, height: height))
            context.opacity = 1
        }
        // The two Pokémon before they come apart: the first alone in the middle, then both side by side.
        let slide = Ease.inOut(t, 0.55, 1.05)
        if t < Beat.helixIn + 0.5 {
            let fade = 1 - Ease.smooth(t, Beat.helixIn, Beat.helixIn + 0.45)
            let firstShift = (Self.stage.width / 2 - Self.firstRect.midX) * (1 - slide)
            pixels(scene.first, in: Self.firstRect.offsetBy(dx: firstShift, dy: 0),
                   opacity: Ease.smooth(t, 0.05, 0.45) * fade, in: &context)
            pixels(scene.second, in: Self.secondRect.offsetBy(dx: 140 * (1 - slide), dy: 0),
                   opacity: slide * fade, in: &context)
        }
        guard t >= Beat.helixIn else { return }
        let fade = 1 - Ease.smooth(zoom, 0.1, 0.3)
        guard fade > 0 else { return }
        // Their pixels rise onto the two strands of a double helix, which turns, then comes apart into the fusion;
        // the fusion then goes with the camera. The strands behind are drawn first, smaller and darker.
        let pulse = 1 + 0.035 * sin(Ease.linear(t, Beat.built, Beat.built + 0.4) * .pi)
        let unwound = t >= Beat.helixOut + 1.1
        var behind: [(CGRect, Color)] = [], front: [(CGRect, Color)] = []
        behind.reserveCapacity(scene.morph.particles.count)
        front.reserveCapacity(scene.morph.particles.count)
        for p in scene.morph.particles {
            var point: CGPoint, size: Double, color: SIMD4<Double>, depth = 1.0
            if unwound {
                point = p.to
                size = p.toSize
                color = p.toColor
            } else {
                let (onHelix, near) = Self.helixPoint(p, t)
                depth = near
                let up = Ease.inOut(t, Beat.helixIn + (1 - p.helix) * 0.25 + p.bend * 0.05, Beat.helixIn + 0.75 + (1 - p.helix) * 0.25)
                let leave = Ease.inOut(t, Beat.helixOut + p.delay * 0.45, Beat.helixOut + p.delay * 0.45 + 0.65)
                let shade = 0.62 + 0.38 * (near + 1) / 2
                let onHelixSize = 2.2 * (0.75 + 0.35 * (near + 1) / 2)
                // From the Pokémon onto the helix, bending a little on the way.
                let lift = CGPoint(x: p.from.x + (onHelix.x - p.from.x) * up - p.bend * 30 * sin(up * .pi),
                                   y: p.from.y + (onHelix.y - p.from.y) * up)
                point = CGPoint(x: lift.x + (p.to.x - lift.x) * leave, y: lift.y + (p.to.y - lift.y) * leave)
                let helixSize = p.fromSize + (onHelixSize - p.fromSize) * up
                size = helixSize + (p.toSize - helixSize) * leave
                let helixColor = p.fromColor * (1 - up + up * shade)
                color = helixColor + (p.toColor - helixColor) * leave
                depth = near * (1 - leave) + leave
            }
            point = CGPoint(x: centre.x + (point.x - from.x) * scale * pulse,
                            y: centre.y + (point.y - from.y) * scale * pulse)
            size *= scale * pulse
            let rect = CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size + 0.3, height: size + 0.3)
            let fill = Color(red: color.x, green: color.y, blue: color.z).opacity(fade)
            if depth < 0 { behind.append((rect, fill)) } else { front.append((rect, fill)) }
        }
        for (rect, fill) in behind { context.fill(Path(rect), with: .color(fill)) }
        Self.rungs(t, in: &context, scale: scale, from: from, centre: centre)
        for (rect, fill) in front { context.fill(Path(rect), with: .color(fill)) }
    }

    private func pixels(_ sprite: PixelSprite, in rect: CGRect, opacity: Double, in context: inout GraphicsContext) {
        guard opacity > 0 else { return }
        let size = sprite.pixelSize(in: rect)
        for pixel in sprite.pixels {
            let p = sprite.point(pixel, in: rect)
            context.fill(Path(CGRect(x: p.x - size / 2, y: p.y - size / 2, width: size + 0.3, height: size + 0.3)),
                         with: .color(Color(red: pixel.color.x, green: pixel.color.y, blue: pixel.color.z).opacity(opacity)))
        }
    }
}

extension PixelSprite {
    /// Turned round: front sprites face left, the partner on the right faces the first one.
    var mirrored: PixelSprite {
        var copy = PixelSprite(width: width, height: height,
                               pixels: pixels.map { Pixel(x: width - 1 - $0.x, y: $0.y, color: $0.color) })
        copy.originX = originX
        copy.originY = originY
        copy.step = step
        return copy
    }
}

/// Tokedex 3's wall: a square of fusions around one, cut from whole head sheets, each tile `tile` pixels.
@MainActor
enum FusionWall {
    /// Columns and rows: the stage is taller than wide, the wall covers it all once the camera is back.
    static let columns = 31
    static let rows = 53
    static let tile = 48

    static func build(center: FusionKey, heads: [Int]) async -> CGImage? {
        var sheets: [(head: Int, image: CGImage)] = []
        for head in heads where !sheets.contains(where: { $0.head == head }) {
            if let sheet = await FusionSpriteStore.shared.sheetImage(head: head) { sheets.append((head, sheet)) }
        }
        guard !sheets.isEmpty, let context = CGContext(data: nil, width: columns * tile, height: rows * tile,
                                                       bitsPerComponent: 8, bytesPerRow: 0,
                                                       space: CGColorSpaceCreateDeviceRGB(),
                                                       bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .medium
        let cell = FusionSpriteStore.cell, sheetColumns = FusionSpriteStore.columns
        for row in 0..<rows {
            for column in 0..<columns {
                let pick = Int(FusionMorph.noise(Double(row * 97 + column * 31) + 0.5) * Double(sheets.count)) % sheets.count
                var sheet = sheets[pick].image
                var body = 1 + Int(FusionMorph.noise(Double(row * 13 + column * 71) + 3.3) * 501) % 501
                if row == rows / 2, column == columns / 2, let own = sheets.first(where: { $0.head == center.headNumber }),
                   let number = center.bodyNumber {
                    sheet = own.image
                    body = number
                }
                let source = CGRect(x: (body % sheetColumns) * cell, y: (body / sheetColumns) * cell, width: cell, height: cell)
                guard let sprite = sheet.cropping(to: source) else { continue }
                context.draw(sprite, in: CGRect(x: column * tile, y: (rows - 1 - row) * tile, width: tile, height: tile))
            }
        }
        return context.makeImage()
    }
}
