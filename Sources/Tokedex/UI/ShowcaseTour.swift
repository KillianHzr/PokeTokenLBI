import SwiftUI

/// The moments of the tour: 0 before `start`, 1 after `end`.
private func ramp(_ t: Double, _ start: Double, _ end: Double) -> Double {
    let x = end > start ? min(1, max(0, (t - start) / (end - start))) : (t >= end ? 1 : 0)
    return x * x * (3 - 2 * x)
}

/// Past the end and back: a pop.
private func pop(_ t: Double, _ start: Double, _ end: Double) -> Double {
    let x = end > start ? min(1, max(0, (t - start) / (end - start))) : (t >= end ? 1 : 0)
    let c = 1.70158
    return max(0.001, 1 + (c + 1) * pow(x - 1, 3) + c * pow(x - 1, 2))
}

/// Tokedex 3's tour, after the fusion is made (Killian, 2026-12-10): a mock of the app, its numbers made up as a bank
/// app's demo account, played by itself with a pointer and a caption per step. The switch, a fusion hatching, then
/// evolving while its partner stays, the fusion Pokédex, the Super Splicers, the Cinnabar Lab. Nothing in it is the
/// player's.
@MainActor
struct ShowcaseTour: View {
    let store: CompanionStore
    /// Seconds since the tour began.
    let t: Double

    nonisolated static let sceneLength = 4.4
    nonisolated static let scenes = 6
    nonisolated static var length: Double { sceneLength * Double(scenes) }
    /// The mock popover on the showcase's stage.
    static let frame = CGRect(x: 30, y: 128, width: 300, height: 392)
    /// The fusion raised: Pikachu's head on Charmander's body, which evolves as Charmander does, Pikachu staying.
    static let raised = [FusionKey(head: 25, body: 4), FusionKey(head: 25, body: 5), FusionKey(head: 25, body: 6)]
    static let dex = [FusionKey(head: 25, body: 6), FusionKey(head: 150, body: 149), FusionKey(head: 94, body: 143),
                      FusionKey(head: 6, body: 130), FusionKey(head: 25, body: 133), FusionKey(head: 150, body: 94),
                      FusionKey(head: 94, body: 25), FusionKey(head: 6, body: 3), FusionKey(head: 25, body: 39),
                      FusionKey(head: 150, body: 6), FusionKey(head: 94, body: 130), FusionKey(head: 6, body: 9)]
    static let splicers = FusionKey(head: 25, body: 150)
    static let boss = FusionKey(head: 150, body: 249)
    /// The tab each step shows: Home, Home, Home, Collection, Trainer, Dungeons.
    private static let tabs = [0, 0, 0, 3, 2, 4]

    static var keys: [FusionKey] { raised + dex + [splicers, boss] }
    static var species: [Int] { [4, 5, 6, 25, 150] }

    private var scene: Int { min(Self.scenes - 1, max(0, Int(t / Self.sceneLength))) }
    private var local: Double { t - Double(scene) * Self.sceneLength }
    private var l: L { store.l }

    var body: some View {
        ZStack(alignment: .topLeading) {
            caption
            mock
                .frame(width: Self.frame.width, height: Self.frame.height)
                .offset(x: Self.frame.minX, y: Self.frame.minY)
            pointer
            dots
        }
        .frame(width: UpdateShowcaseView.stage.width, height: UpdateShowcaseView.stage.height, alignment: .topLeading)
    }

    // MARK: Around the mock

    private var caption: some View {
        let texts = [l.tourSwitch, l.tourHatch, l.tourEvolve, l.tourDex, l.tourSplicers, l.tourLab]
        let last = scene == Self.scenes - 1
        let shown = ramp(local, 0, 0.35) * (last ? 1 : 1 - ramp(local, Self.sceneLength - 0.3, Self.sceneLength))
        return Text(texts[scene])
            .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
            .multilineTextAlignment(.center).lineLimit(3)
            .frame(width: 300, height: 80)
            .offset(x: 30, y: 36 + 6 * (1 - shown))
            .opacity(shown)
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(0..<Self.scenes, id: \.self) { i in
                Capsule().fill(i == scene ? Color.white : .white.opacity(0.25))
                    .frame(width: i == scene ? 16 : 6, height: 6)
            }
        }
        .frame(width: UpdateShowcaseView.stage.width)
        .offset(y: Self.frame.maxY + 16)
        .opacity(1 - ramp(t, Self.length - 0.5, Self.length - 0.2))
    }

    /// The pointer, as a person would move it: from point to point, a ring where it clicks.
    private var pointer: some View {
        let moves: [[(Double, CGPoint)]] = [
            [(0, CGPoint(x: 250, y: 380)), (1.9, CGPoint(x: 250, y: 380)), (2.55, CGPoint(x: 205, y: 316))],
            [], [],
            [(0, CGPoint(x: 150, y: 330)), (0.4, CGPoint(x: 210, y: 24)), (2.3, CGPoint(x: 210, y: 24)),
             (2.9, Self.cellCentre(5))],
            [(0, Self.cellCentre(5)), (0.4, CGPoint(x: 150, y: 24)), (0.8, CGPoint(x: 80, y: 168)),
             (1.6, CGPoint(x: 160, y: 168)), (2.7, CGPoint(x: 150, y: 262))],
            [(0, CGPoint(x: 150, y: 262)), (0.4, CGPoint(x: 270, y: 24)), (1.2, CGPoint(x: 270, y: 24)),
             (1.8, CGPoint(x: 268, y: 372))],
        ]
        let clicks: [[Double]] = [[2.7], [], [], [0.45, 3.1], [0.45, 1.0, 1.8, 3.0], [0.45]]
        let path = moves[scene]
        let shown: Double = path.isEmpty ? 0 : ramp(local, 0, 0.2)
        var point = path.first?.1 ?? .zero
        for (i, step) in path.enumerated().dropFirst() {
            let before = path[i - 1]
            let k = ramp(local, before.0, step.0)
            if local >= before.0 {
                point = CGPoint(x: before.1.x + (step.1.x - before.1.x) * k, y: before.1.y + (step.1.y - before.1.y) * k)
            }
        }
        let press = clicks[scene].map { ramp(local, $0, $0 + 0.08) * (1 - ramp(local, $0 + 0.08, $0 + 0.2)) }.max() ?? 0
        let ring = clicks[scene].compactMap { local >= $0 && local < $0 + 0.45 ? (local - $0) / 0.45 : nil }.first
        return ZStack(alignment: .topLeading) {
            if let ring {
                Circle().stroke(.white.opacity(0.7 * (1 - ring)), lineWidth: 2)
                    .frame(width: 10 + 30 * ring, height: 10 + 30 * ring)
                    .offset(x: -5 - 15 * ring, y: -5 - 15 * ring)
            }
            Image(systemName: "cursorarrow").font(.system(size: 20, weight: .regular))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.7), radius: 1.5, y: 1)
                .scaleEffect(1 - 0.15 * press, anchor: .topLeading)
        }
        .offset(x: Self.frame.minX + point.x - 4, y: Self.frame.minY + point.y - 3)
        .opacity(shown)
    }

    private static func cellCentre(_ index: Int) -> CGPoint {
        CGPoint(x: 24 + Double(index % 4) * 66 + 30, y: 122 + Double(index / 4) * 70 + 32)
    }

    // MARK: The mock

    private var mock: some View {
        let switching = scene > 0 && Self.tabs[scene] != Self.tabs[scene - 1]
        let tab = switching && local < 0.5 ? Self.tabs[scene - 1] : Self.tabs[scene]
        let content = switching ? ramp(local, 0.5, 0.8) : (scene == 0 ? ramp(local, 0, 0.3) : 1)
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16).fill(Color(white: 0.13))
            RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.1), lineWidth: 1)
            tabBar(tab)
            Group {
                switch scene {
                case 0: homeStep
                case 1: hatchStep
                case 2: evolveStep
                case 3: dexStep
                case 4: bagStep
                default: labStep
                }
            }
            .frame(width: Self.frame.width, height: Self.frame.height, alignment: .topLeading)
            .opacity(content)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
    }

    private func tabBar(_ active: Int) -> some View {
        let items: [(String, String)] = [(l.home, "house.fill"), (l.shop, "cart.fill"), (l.trainerTab, "person.fill"),
                                         (l.collection, "books.vertical.fill"), (l.dungeonsTab, "map.fill")]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                VStack(spacing: 2) {
                    Image(systemName: item.1).font(.system(size: 12))
                    Text(item.0).font(.system(size: 8, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                .foregroundStyle(i == active ? Color.accentColor : .white.opacity(0.45))
                .frame(width: 56, height: 36)
                .background(RoundedRectangle(cornerRadius: 8).fill(i == active ? Color.accentColor.opacity(0.16) : .clear))
                .frame(width: 60)
            }
        }
        .padding(.top, 4)
    }

    private func card<Content: View>(_ y: Double, _ height: Double, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .frame(width: 276, height: height)
            .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.07), lineWidth: 1))
            .offset(x: 12, y: y)
    }

    /// Home's two-way switch, drawn, its knob `knob` of the way to Fusions.
    private func hatchSwitch(_ knob: Double) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(.white.opacity(0.08))
            Capsule().fill(Color.accentColor).frame(width: 106, height: 26).offset(x: 3 + 108 * knob)
            HStack(spacing: 0) {
                Text(l.hatchModePokemon).frame(width: 110)
                Text(l.hatchModeFusion).frame(width: 110)
            }
            .font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
        }
        .frame(width: 220, height: 32)
    }

    private func fusion(_ key: FusionKey, size: Double) -> some View {
        FusionSpriteView(key: key, size: size).frame(width: size, height: size)
    }

    private func name(_ key: FusionKey) -> String { store.fusionName(key, language: store.language) ?? "" }

    // Step 1: the switch.
    private var homeStep: some View {
        let count = 507 + Int((6 * ramp(local, 0.3, 1.4)).rounded())
        let switchIn = ramp(local, 1.5, 1.8)
        let knob = ramp(local, 2.7, 3.0)
        let fusionEgg = ramp(local, 3.0, 3.3)
        return ZStack(alignment: .topLeading) {
            card(52, 132) {
                HStack(spacing: 14) {
                    ZStack {
                        Image(nsImage: EggRenderer.still(.plain)).resizable().interpolation(.none).opacity(1 - fusionEgg)
                        Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none).opacity(fusionEgg)
                    }
                    .frame(width: 58, height: 70)
                    .rotationEffect(.degrees(sin(local * 3) * 3), anchor: .bottom)
                    VStack(alignment: .leading, spacing: 4) {
                        ZStack(alignment: .leading) {
                            Text(l.eggName(nil)).opacity(1 - fusionEgg)
                            Text(l.fusionEggName).opacity(fusionEgg)
                        }
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        Capsule().fill(.white.opacity(0.1)).frame(width: 150, height: 6)
                            .overlay(alignment: .leading) { Capsule().fill(Color.accentColor).frame(width: 40, height: 6) }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
            }
            card(196, 78) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(l.tourGraduatedSpecies).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.55))
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(count)").font(.system(size: 24, weight: .heavy)).monospacedDigit().foregroundStyle(.white)
                        Text("/ 1025").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.5))
                    }
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.1))
                        Capsule().fill(Color.accentColor).frame(width: 244 * Double(count) / 1025)
                        Rectangle().fill(.white.opacity(0.6)).frame(width: 2, height: 12).offset(x: 122)
                    }
                    .frame(width: 244, height: 6)
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            hatchSwitch(knob)
                .scaleEffect(0.9 + 0.1 * switchIn)
                .opacity(switchIn)
                .offset(x: 40, y: 300)
        }
    }

    // Step 2: a fusion hatches.
    private var hatchStep: some View {
        let fill = ramp(local, 0.2, 2.0)
        let shake = fill * 7 * sin(local * 26)
        let flash = ramp(local, 2.05, 2.25) * (1 - ramp(local, 2.25, 2.8))
        let hatched = local >= 2.25
        return ZStack(alignment: .topLeading) {
            card(52, 236) {
                ZStack {
                    if hatched {
                        VStack(spacing: 6) {
                            fusion(Self.raised[0], size: 128).scaleEffect(pop(local, 2.25, 2.7))
                            Text(name(Self.raised[0])).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                                .opacity(ramp(local, 2.6, 2.9))
                        }
                    } else {
                        Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none)
                            .frame(width: 92, height: 110)
                            .rotationEffect(.degrees(shake), anchor: .bottom)
                    }
                    Circle().fill(.white).frame(width: 60 + 220 * flash, height: 60 + 220 * flash).opacity(flash * 0.9)
                }
            }
            card(300, 64) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Tokens").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.55))
                        Spacer()
                        Text("×3").font(.system(size: 12, weight: .heavy)).foregroundStyle(.black)
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Capsule().fill(Color(red: 0.98, green: 0.8, blue: 0.32)))
                            .scaleEffect(pop(local, 0.5, 0.85))
                    }
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.1))
                        Capsule().fill(Color.accentColor).frame(width: 244 * fill)
                    }
                    .frame(width: 244, height: 6)
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // Step 3: it evolves, its partner stays.
    private var evolveStep: some View {
        let stage = local >= 2.4 ? 2 : local >= 1.2 ? 1 : 0
        let flash = max(ramp(local, 0.8, 1.15) * (1 - ramp(local, 1.2, 1.5)), ramp(local, 2.0, 2.35) * (1 - ramp(local, 2.4, 2.7)))
        let level = [16, 36, 37][stage] - (stage == 0 ? max(0, 2 - Int(local * 2)) : 0)
        return ZStack(alignment: .topLeading) {
            card(52, 300) {
                VStack(spacing: 8) {
                    fusion(Self.raised[stage], size: 136)
                        .id(stage)   // a new sprite at each stage, read from the cache at once
                        .brightness(flash)
                        .scaleEffect(1 + 0.06 * flash)
                    Text(name(Self.raised[stage])).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    Text("Lv. \(level)").font(.system(size: 12, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                    HStack(spacing: 10) {
                        SpriteView(speciesID: 25, size: 34, sameScale: true)
                        Image(systemName: "plus").font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.5))
                        SpriteView(speciesID: [4, 5, 6][stage], size: 34, sameScale: true).id(stage)
                    }
                    Label(l.tourGraduated, systemImage: "checkmark.seal.fill")
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color(red: 0.98, green: 0.8, blue: 0.32)))
                        .scaleEffect(pop(local, 3.2, 3.6))
                        .opacity(ramp(local, 3.2, 3.3))
                }
            }
        }
    }

    // Step 4: the fusion Pokédex.
    private var dexStep: some View {
        let count = 18 + Int((6 * ramp(local, 0.8, 2.0)).rounded())
        let liked = local >= 3.1
        return ZStack(alignment: .topLeading) {
            hatchSwitch(1).scaleEffect(0.85).offset(x: 40, y: 48)
            Text(l.fusionDexCount(count, total: FusionCatalog.total))
                .font(.system(size: 12, weight: .semibold)).monospacedDigit().foregroundStyle(.white.opacity(0.8))
                .offset(x: 24, y: 96)
            ForEach(0..<Self.dex.count, id: \.self) { i in
                let start = 0.7 + Double(i) * 0.1
                let centre = Self.cellCentre(i)
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.05))
                    fusion(Self.dex[i], size: 54).frame(width: 60, height: 64)
                    if liked, i == 5 {
                        Image(systemName: "heart.fill").font(.system(size: 11)).foregroundStyle(.pink)
                            .scaleEffect(pop(local, 3.1, 3.4)).padding(4)
                    }
                }
                .frame(width: 60, height: 64)
                .scaleEffect(pop(local, start, start + 0.35))
                .opacity(ramp(local, start, start + 0.1))
                .offset(x: centre.x - 30, y: centre.y - 32)
            }
        }
    }

    // Step 5: the Super Splicers.
    private var bagStep: some View {
        let first = local >= 1.0, second = local >= 1.8
        let used = local >= 3.0
        return ZStack(alignment: .topLeading) {
            card(52, 236) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        ItemIconView(kind: .superSplicers, size: 30)
                        Text("\(l.itemName(.superSplicers)) ×1").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    }
                    HStack(spacing: 12) {
                        slot(first ? 25 : nil, at: 1.0)
                        Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.5))
                        slot(second ? 150 : nil, at: 1.8)
                        Spacer(minLength: 0)
                        if second {
                            fusion(Self.splicers, size: 70).scaleEffect(pop(local, 2.1, 2.5))
                        }
                    }
                    .frame(height: 70)
                    Text(l.useItem).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 20).padding(.vertical, 6)
                        .background(Capsule().fill(Color.accentColor.opacity(second ? 1 : 0.35)))
                        .scaleEffect(used ? 1 - 0.06 * (1 - ramp(local, 3.0, 3.2)) : 1)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
            }
            HStack(spacing: 8) {
                Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none).frame(width: 22, height: 26)
                Text(l.fusionEggName).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.12)))
            .frame(width: 300)
            .offset(y: 302 + 10 * (1 - ramp(local, 3.1, 3.4)))
            .opacity(ramp(local, 3.1, 3.4))
        }
    }

    private func slot(_ species: Int?, at time: Double) -> some View {
        ZStack {
            Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1.5)
            if let species {
                SpriteView(speciesID: species, size: 40, sameScale: true).scaleEffect(pop(local, time, time + 0.3))
            } else {
                Image(systemName: "questionmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white.opacity(0.5))
            }
        }
        .frame(width: 48, height: 48)
    }

    // Step 6: the Cinnabar Lab.
    private var labStep: some View {
        let hits = [1.0, 1.8, 2.6]
        let boss = 1 - Double(hits.filter { local >= $0 }.count) / 3
        let shake = hits.map { ramp(local, $0, $0 + 0.05) * (1 - ramp(local, $0 + 0.05, $0 + 0.3)) }.max() ?? 0
        let won = ramp(local, 2.9, 3.2)
        return ZStack(alignment: .topLeading) {
            card(52, 56) {
                HStack(spacing: 10) {
                    if let image = DungeonSprites.image(.cinnabarLab) {
                        Image(nsImage: NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height)))
                            .resizable().interpolation(.none).frame(width: 40, height: 40)
                    }
                    Text(l.dungeonName(.cinnabarLab)).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    Text("T4").font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(.white.opacity(0.12)))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
            }
            card(118, 230) {
                ZStack {
                    VStack(spacing: 4) {
                        hpBar(boss)
                        fusion(Self.boss, size: 96).offset(x: 6 * sin(shake * 30)).brightness(shake * 0.6)
                    }
                    .opacity(1 - won)
                    .offset(x: 56, y: -40)
                    VStack(spacing: 4) {
                        hpBar(0.78)
                        fusion(Self.raised[2], size: 84).scaleEffect(x: -1, y: 1)
                    }
                    .offset(x: -62, y: 50)
                    VStack(spacing: 6) {
                        Label(l.tourWin, systemImage: "checkmark.seal.fill").font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.white)
                        HStack(spacing: 6) {
                            Image(nsImage: EggRenderer.still(.fusion)).resizable().interpolation(.none).frame(width: 22, height: 26)
                            Text(l.itemName(.legendaryFusionEgg)).font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .opacity(ramp(local, 3.4, 3.7))
                    }
                    .scaleEffect(pop(local, 2.9, 3.3))
                    .opacity(won)
                    .offset(y: -44)
                }
            }
        }
    }

    private func hpBar(_ share: Double) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(.white.opacity(0.12))
            Capsule().fill(Color.accentColor).frame(width: 80 * share)
        }
        .frame(width: 80, height: 6)
        .animation(.easeOut(duration: 0.3), value: share)
    }
}
