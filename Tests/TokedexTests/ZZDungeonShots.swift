import AppKit
import SwiftUI
import XCTest
import UniformTypeIdentifiers
@testable import Tokedex

private struct ZZDClaude: ClaudeLimitsProviding {
    var status: LimitStatus?
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus {
        guard let status else { throw LimitsError.keychainInteractionNotAllowed }
        return status
    }
}
private struct ZZDCodex: CodexLimitsProviding { func fetch() async throws -> CodexRateLimitStatus? { nil } }
private struct ZZDAntigravity: AntigravityLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZDCursor: CursorLimitsProviding { func fetch() async throws -> CursorRateLimitStatus? { nil } }
private struct ZZDStatus: ProviderStatusProviding { func fetch() async -> [String: ProviderStatus] { [:] } }

/// Serves a drawn placeholder for every PokeAPI sprite: Pokémon sprites cannot be committed, so the PR renders
/// never show one. A Pokémon is a blob in its types' colors with its number; a shiny gets a gold ring and a star.
private final class ZZDPlaceholderSprites: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "raw.githubusercontent.com" && request.url?.path.contains("/PokeAPI/sprites/") == true
    }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url else { return }
        let data = Self.image(for: url)
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    static func image(for url: URL) -> Data {
        let name = url.deletingPathExtension().lastPathComponent
        let animated = url.pathExtension == "gif"
        if url.path.contains("/sprites/items/") || url.path.contains("/sprites/badges/") {
            return png(draw { item(name) })
        }
        if name == "egg" { return png(draw { egg() }) }
        let id = Int(name.prefix { $0.isNumber }) ?? 0
        let shiny = url.path.contains("/shiny/")
        let types = id <= 1025 ? PokemonTypeData.types(forSpeciesID: id, form: nil) : []
        let colors = types.map { NSColor($0.color) }
        // Canvases sized like real renders: a first stage small, a last stage large (Charmander 70, Charizard 140).
        let side = [140, 70, 100][id % 3]
        let frames = (animated ? [0, 3] : [0]).map { lift in
            draw(side: side) { pokemon(id, colors: colors, shiny: shiny, lift: CGFloat(lift)) }
        }
        return animated ? gif(frames) : png(frames[0])
    }

    /// A CGContext rather than `NSImage.lockFocus`: URLSession calls `startLoading` off the main thread.
    private static func draw(side: Int = 96, _ body: () -> Void) -> CGImage {
        let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.scaleBy(x: CGFloat(side) / 96, y: CGFloat(side) / 96)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        body()
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()!
    }

    private static func pokemon(_ id: Int, colors: [NSColor], shiny: Bool, lift: CGFloat) {
        let main = colors.first ?? .systemGray
        // Like real sprites, each sits at its own height on its canvas: the margin under it varies.
        let ground = CGFloat((id % 4) * 6)
        let body = NSBezierPath(roundedRect: NSRect(x: 18, y: 6 + ground + lift, width: 60, height: 62), xRadius: 26, yRadius: 26)
        main.setFill(); body.fill()
        if colors.count > 1 {
            colors[1].setFill()
            NSBezierPath(ovalIn: NSRect(x: 32, y: 10 + ground + lift, width: 32, height: 24)).fill()
        }
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: 34, y: 48 + ground + lift, width: 8, height: 9)).fill()
        NSBezierPath(ovalIn: NSRect(x: 54, y: 48 + ground + lift, width: 8, height: 9)).fill()
        if shiny {
            NSColor(calibratedRed: 1, green: 0.82, blue: 0.2, alpha: 1).setStroke()
            body.lineWidth = 4; body.stroke()
            star(at: NSPoint(x: 80, y: 80))
        }
        let text = "#\(id)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: NSColor.white]
        let size = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: 48 - size.width / 2, y: 28 + ground + lift), withAttributes: attrs)
    }

    private static func star(at center: NSPoint) {
        let path = NSBezierPath()
        for i in 0..<10 {
            let r: CGFloat = i % 2 == 0 ? 11 : 4.5
            let a = CGFloat(i) * .pi / 5 + .pi / 2
            let p = NSPoint(x: center.x + r * cos(a), y: center.y + r * sin(a))
            if i == 0 { path.move(to: p) } else { path.line(to: p) }
        }
        path.close()
        NSColor(calibratedRed: 1, green: 0.82, blue: 0.2, alpha: 1).setFill(); path.fill()
    }

    private static func egg() {
        NSColor(calibratedRed: 0.96, green: 0.92, blue: 0.8, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 34, y: 30, width: 28, height: 34)).fill()
        NSColor(calibratedRed: 0.45, green: 0.75, blue: 0.45, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 40, y: 48, width: 7, height: 6)).fill()
        NSBezierPath(ovalIn: NSRect(x: 51, y: 38, width: 6, height: 5)).fill()
    }

    private static func item(_ name: String) {
        var hash = 5381
        for byte in name.utf8 { hash = (hash &* 33) &+ Int(byte) }
        let hue = CGFloat(abs(hash) % 360) / 360
        NSColor(calibratedHue: hue, saturation: 0.55, brightness: 0.85, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 6, y: 6, width: 84, height: 84), xRadius: 22, yRadius: 22).fill()
        let initials = name.split(separator: "-").prefix(2).compactMap(\.first).map(String.init).joined().uppercased() as NSString
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 34), .foregroundColor: NSColor.white]
        let size = initials.size(withAttributes: attrs)
        initials.draw(at: NSPoint(x: 48 - size.width / 2, y: 48 - size.height / 2), withAttributes: attrs)
    }

    private static func png(_ image: CGImage) -> Data {
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    }

    private static func gif(_ frames: [CGImage]) -> Data {
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.gif.identifier as CFString, frames.count, nil)!
        CGImageDestinationSetProperties(destination,
            [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for frame in frames {
            CGImageDestinationAddImage(destination, frame,
                [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.4]] as CFDictionary)
        }
        CGImageDestinationFinalize(destination)
        return data as Data
    }
}


/// Temporary harness (never committed): Home during an expedition, its heal, capture and return, and the journal.
/// Run with CFFIXED_USER_HOME at an empty folder; PTB_REAL=1 keeps the real sprites (local look only, never for a PR).
@MainActor
final class ZZDungeonShotsTests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment

    /// A member built as the app builds a real team: its moves suggested against the dungeon's theme, never Struggle.
    private func member(_ species: Int, hp: Double) -> ExpeditionMember {
        var entry = DexEntry(baseID: species, finalID: species, chainOrder: [species], rarity: .common, caughtAt: nil)
        entry.id = "e\(species)"
        entry.profile = PokemonProfile.generate(seed: UInt64(species))
        var spec = DungeonTeamBuilder.spec(for: entry, theme: DungeonCatalog.dungeon(.ceruleanCave).themeTypes)!
        spec.hp = Int(Double(spec.stats.hp) * hp)
        return ExpeditionMember(entryID: entry.id, spec: spec)
    }

    private func expedition(now: Date) -> Expedition {
        let dungeon = DungeonCatalog.dungeon(.ceruleanCave)
        let team = [member(248, hp: 1), member(635, hp: 1), member(94, hp: 1), member(445, hp: 1), member(373, hp: 1),
                    member(130, hp: 1)]
        let context = ExpeditionContext(tier: .t4, shinyDenominator: 64, now: now)
        var e = ExpeditionEngine.start(dungeon: dungeon, team: team, rules: dungeon.rules, teamSize: 6, seed: 7, cost: 600_000_000,
                                       berries: [.sitrus: 2], revives: ["revive": 1], context: context)
        while e.floor < 6, !e.isOver {
            if case .awaitingHeal = e.phase { ExpeditionEngine.answerHeal(&e, paid: false, context: context) }
            ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context)
        }
        e.floorTokens = e.floorCost * 63 / 100
        return e
    }

    func testMenuBarDioramas() throws {
        guard let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let strip = NSImage(size: NSSize(width: 13 * 34, height: 22))
        strip.lockFocus()
        NSColor(calibratedWhite: 0.15, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: 13 * 34, height: 22).fill()
        for (i, id) in DungeonID.allCases.enumerated() {
            let cg = try XCTUnwrap(DungeonSprites.trimmedImage(id))
            let icon = AppDelegate.menuBarImage(from: NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height)), up: false)
            icon.draw(in: NSRect(x: CGFloat(i) * 34, y: 0, width: icon.size.width, height: icon.size.height))
        }
        strip.unlockFocus()
        let rep = NSBitmapImageRep(data: strip.tiffRepresentation!)!
        try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out).appendingPathComponent("menubar.png"))
    }

    /// The eight legendary bosses' eggs as the app draws them, side by side, animated (PTB_SHOT_DIR/legend-eggs.gif).
    func testLegendEggsStrip() throws {
        guard let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let ids = [144, 249, 245, 150, 483, 484, 487, 493], scale = 2, cell = EggDesigns.pixels * scale
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(URL(fileURLWithPath: out).appendingPathComponent("legend-eggs.gif") as CFURL,
                                                                 UTType.gif.identifier as CFString, EggRenderer.frameCount, nil))
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for frame in 0..<EggRenderer.frameCount {
            let ctx = try XCTUnwrap(CGContext(data: nil, width: cell * ids.count, height: cell, bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: cell * ids.count, height: cell))
            ctx.interpolationQuality = .none
            for (i, id) in ids.enumerated() {
                let image = try XCTUnwrap(EggDesigns.render(try XCTUnwrap(EggDesigns.design(for: .dungeon(id))),
                                                            phase: 2 * .pi * Double(frame) / Double(EggRenderer.frameCount)))
                ctx.draw(image, in: CGRect(x: i * cell, y: 0, width: cell, height: cell))
            }
            CGImageDestinationAddImage(dest, try XCTUnwrap(ctx.makeImage()),
                                       [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: EggRenderer.frameDelay]] as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    func testRenderDungeonScreens() async throws {
        guard let out = env["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else {
            XCTFail("run with CFFIXED_USER_HOME at an empty folder: sprites at \(SpriteStore.shared.directory.path)")
            return
        }
        if env["PTB_REAL"] == nil { URLProtocol.registerClass(ZZDPlaceholderSprites.self) }
        defer { URLProtocol.unregisterClass(ZZDPlaceholderSprites.self) }
        let language = env["PTB_LANG"].flatMap(AppLanguage.init(rawValue:)) ?? .fr
        let only = env["PTB_ONLY"]
        let now = Date()

        func base() -> CompanionState {
            var s = CompanionState()
            s.language = language
            s.installBaselineSet = true
            s.lastDate = LocalUsageReader.todayKey()
            s.usedSinceInstall = 412_000_000
            s.claimedEventEggs = Set(EventEgg.allCases.flatMap { [$0.key(year: 2026), $0.key(year: 2027)] })
            s.active = MonState(baseID: 246, pathIDs: [246], plannedPathIDs: [246, 247, 248], stageIndex: 0,
                                usedAtStage: 20_000_000, rarity: .rare, totalForms: 3, nature: .brave)
            s.inventory = ["ultraBall": 2, "greatBall": 1, "escapeRope": 1]
            return s
        }
        let walked = expedition(now: now.addingTimeInterval(-20))
        var scenarios: [(String, CompanionState, (PopoverNavigation) -> Void, Double)] = []
        scenarios.append(("exp-home", { var s = base(); s.dungeons.expedition = walked; return s }(), { _ in }, 980))
        // A daily dungeon under way: its boss, known from the start, in place of a diorama.
        scenarios.append(("exp-daily", {
            var s = base()
            var e = walked
            e.dungeon = .daily
            e.boss = ExpeditionBoss(speciesID: 6, form: PokemonForm("mega-x"), isShiny: false)
            s.dungeons.expedition = e
            return s
        }(), { _ in }, 980))
        // The team as the Pokédex holds it, named (the guide says who is down).
        func withTeam(_ s: inout CompanionState, _ e: Expedition) {
            let names: [Int: String] = [248: "Tyranocif", 635: "Trioxhydre", 94: "Ectoplasma", 445: "Carchacrok", 373: "Drattak",
                                        130: "Léviator"]
            s.dex += e.team.map { m in
                var entry = DexEntry(baseID: m.spec.speciesID, finalID: m.spec.speciesID, chainOrder: [m.spec.speciesID],
                                     rarity: .common, caughtAt: now)
                entry.id = m.entryID
                entry.names = [m.spec.speciesID: ["fr": names[m.spec.speciesID] ?? "?", "en": names[m.spec.speciesID] ?? "?"]]
                entry.namesVersion = DexEntry.currentNamesVersion
                return entry
            }
        }
        scenarios.append(("exp-heal", {
            var s = base()
            withTeam(&s, walked)
            var e = walked
            for i in e.team.indices { e.team[i].spec.hp = e.team[i].spec.stats.hp * [8, 30, 0, 22, 12, 0][i] / 100 }
            e.phase = .awaitingHeal(price: ExpeditionEngine.healPrice(cost: e.cost))
            e.reserve = 8_100_000
            s.dungeons.expedition = e
            return s
        }(), { _ in }, 760))
        scenarios.append(("exp-capture", {
            var s = base()
            var e = walked
            e.floor = e.floors
            e.boss = ExpeditionBoss(speciesID: 150, form: nil, isShiny: false)
            let context = ExpeditionContext(tier: .t4, shinyDenominator: 64, now: now)
            ExpeditionEngine.append(&e, .bossReached(speciesID: 150, isShiny: false), rare: true, context: context)
            ExpeditionEngine.append(&e, .victory, rare: true, context: context)
            ExpeditionEngine.append(&e, .capture(attempt: 1, ball: nil, caught: false), context: context)
            e.phase = .capture(throwsLeft: 2)
            s.dungeons.expedition = e
            return s
        }(), { _ in }, 760))
        let result: ExpeditionResult = {
            var loot = ExpeditionLoot(candies: 14)
            loot.add(.rareEgg)
            loot.add(.silverCapsule)
            loot.add(.legendaryKey)
            loot.eggs = [DungeonEgg(id: "boss", baseID: 150, form: nil, isShiny: false, sourceSpeciesID: 150)]
            return ExpeditionResult(dungeon: .ceruleanCave, won: true, startedAt: now.addingTimeInterval(-1.35 * 86_400),
                                    endedAt: now, tokens: 600_000_000, battles: 23,
                                    boss: ExpeditionBoss(speciesID: 150, form: nil, isShiny: false), caught: true, loot: loot,
                                    firstVictory: true, unlocked: [.mtCoronet], unlockedMove: "hyper-beam", log: walked.log)
        }()
        scenarios.append(("exp-result", { var s = base(); s.dungeons.lastResult = result; return s }(), { _ in }, 760))
        // 2026-11-10: a secret boss caught, Mew at the end of Cerulean Cave: its Secret Egg; the Dungeons tab with secrets met.
        scenarios.append(("secret-result", {
            var s = base()
            var r = result
            let mew = ExpeditionBoss(speciesID: 151, form: nil, isShiny: false)
            r.boss = mew
            r.unlocked = []
            r.firstVictory = false
            r.loot.eggs = [DungeonEgg(id: "secret", baseID: 151, form: nil, isShiny: false, sourceSpeciesID: 151, isSecret: true)]
            r.secret = SecretEncounter(boss: mew, foes: nil, after: false, lootOnly: false, caught: true)
            var log = walked.log
            log.append(ExpeditionLogEntry(id: log.count, floor: 12, date: now,
                                          kind: .bossReached(speciesID: 151, isShiny: false, secret: true), isRare: true))
            r.log = log
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 760))
        scenarios.append(("secret-log", {
            var s = base()
            var e = walked
            let mew = ExpeditionBoss(speciesID: 151, form: nil, isShiny: false)
            e.boss = mew
            e.secret = SecretEncounter(boss: mew, foes: nil, after: false, lootOnly: false)
            let context = ExpeditionContext(tier: .t4, shinyDenominator: 64, now: now)
            ExpeditionEngine.append(&e, .bossReached(speciesID: 151, isShiny: false, secret: true), rare: true, context: context)
            e.phase = .capture(throwsLeft: 3)
            s.dungeons.expedition = e
            return s
        }(), { _ in }, 980))
        scenarios.append(("secret-slots", { var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 3, "diglettsCave": 2]
            s.dungeons.bossesReached = ["viridianForest:15", "viridianForest:12", "diglettsCave:51"]
            s.dungeons.bossesBeaten = ["viridianForest:15", "diglettsCave:51"]
            s.dungeons.secretsMet = ["viridianForest:251", "diglettsCave:383"]
            s.dungeons.secretsCaught = ["diglettsCave:383"]
            s.dungeons.eggs = [DungeonEgg(id: "secret", baseID: 383, form: nil, isShiny: true, sourceSpeciesID: 383, isSecret: true)]
            return s }(), { nav in nav.tab = .dungeons }, 980))
        scenarios.append(("exp-result-lost", {
            var s = base()
            var r = result
            r.won = false; r.caught = false; r.firstVictory = false; r.loot = ExpeditionLoot(); r.unlocked = []; r.unlockedMove = nil
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 600))
        // 2026-11-04: the throws go by themselves; a defeat keeps the floors' loot; the Master Ball box.
        scenarios.append(("x-result-throws", {
            var s = base()
            var r = result
            let at = now
            r.log = walked.log + [ExpeditionLogEntry(id: 900, floor: 12, date: at, kind: .capture(attempt: 1, ball: "ultraBall", caught: false)),
                                  ExpeditionLogEntry(id: 901, floor: 12, date: at, kind: .capture(attempt: 2, ball: "ultraBall", caught: true))]
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 760))
        // 2026-11-12: a shiny Mewtwo beaten, its three throws missed: it got away.
        scenarios.append(("missed-result", {
            var s = base()
            var r = result
            r.caught = false
            r.boss = ExpeditionBoss(speciesID: 150, form: nil, isShiny: true)
            r.loot.eggs = []
            r.unlocked = []
            r.log = walked.log + (1...3).map { ExpeditionLogEntry(id: 900 + $0, floor: 12, date: now,
                                                                  kind: .capture(attempt: $0, ball: "ultraBall", caught: false)) }
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 760))
        scenarios.append(("x-result-defeat-kept", {
            var s = base()
            var r = result
            var loot = ExpeditionLoot(candies: 3)
            loot.add(.sitrusBerry, 2)
            loot.add(.greatBall)
            r.won = false; r.caught = false; r.firstVictory = false; r.loot = loot; r.unlocked = []; r.unlockedMove = nil
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 600))
        // 2026-11-04: a boss caught already gives an egg of the tier's rarity.
        scenarios.append(("x-result-caught-again", {
            var s = base()
            var r = result
            var loot = ExpeditionLoot(candies: 3)
            loot.add(.sitrusBerry)
            loot.add(.rareEgg) //AFTER
            r.bossReward = .tierEgg //AFTER
            //BEFORE loot.eggs = [DungeonEgg(id: "boss", baseID: 92, form: nil, isShiny: false, sourceSpeciesID: 94)]
            r.dungeon = .pokemonTower; r.boss = ExpeditionBoss(speciesID: 94, form: nil, isShiny: false)
            r.firstVictory = false; r.unlocked = []; r.unlockedMove = nil; r.loot = loot; r.tokens = 120_000_000; r.battles = 9
            r.log = walked.log + [ExpeditionLogEntry(id: 900, floor: 10, date: now, kind: .capture(attempt: 1, ball: "ultraBall", caught: true))]
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 600))
        // 2026-11-04: a legendary's egg won once, the loot only; its egg's 200M; nothing replaces its Pokémon.
        scenarios.append(("x-result-loot-only", {
            var s = base()
            var r = result
            var loot = ExpeditionLoot(candies: 6)
            loot.add(.maxRevive)
            loot.add(.rareEgg)
            r.firstVictory = false; r.unlocked = []; r.unlockedMove = nil; r.loot = loot
            r.caught = false //AFTER
            r.bossReward = .lootOnly //AFTER
            //BEFORE r.boss = ExpeditionBoss(speciesID: 150, form: nil, isShiny: true)
            //BEFORE r.loot.eggs = [DungeonEgg(id: "boss", baseID: 150, form: nil, isShiny: true, sourceSpeciesID: 150)]
            //BEFORE r.log = walked.log + [ExpeditionLogEntry(id: 900, floor: 12, date: now, kind: .capture(attempt: 1, ball: "masterBall", caught: true))]
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 600))
        scenarios.append(("x-home-boss-legendary", {
            var s = base()
            s.active = MonState(baseID: 150, pathIDs: [150], plannedPathIDs: [150], stageIndex: 0,
                                usedAtStage: 40_000_000, rarity: .legendary, totalForms: 1, nature: .brave)
            s.active?.fromLegendaryBossEgg = true //AFTER
            return s
        }(), { _ in }, 760))
        scenarios.append(("x-bag-locked", {
            var s = base()
            s.active = MonState(baseID: 150, pathIDs: [150], plannedPathIDs: [150], stageIndex: 0,
                                usedAtStage: 40_000_000, rarity: .legendary, totalForms: 1, nature: .brave)
            s.active?.fromLegendaryBossEgg = true //AFTER
            s.inventory = ["rareEgg": 1, "legendaryEgg": 1, "fireStone": 1]
            return s
        }(), { nav in nav.tab = .bag }, 760))
        // 2026-11-05: Tauros's and Necrozma's achievements, their artifacts in the Bag.
        func taurosDex(_ s: inout CompanionState) {
            s.dex = ["normal", "paldea-combat", "paldea-blaze"].map { form in
                var e = DexEntry(baseID: 128, finalID: 128, chainOrder: [128], rarity: .uncommon, caughtAt: now, form: PokemonForm(form))
                e.id = "tauros-\(form)"
                return e
            }
            var necrozma = DexEntry(baseID: 800, finalID: 800, chainOrder: [800], rarity: .legendary, caughtAt: now)
            necrozma.id = "necrozma"
            s.dex.append(necrozma)
        }
        // 2026-11-05: the team screen, one cell per species, and the member's Remove button.
        scenarios.append(("x-team-copies", {
            var s = base()
            var hour = 0.0
            func copy(_ id: Int, ivs: Int) -> DexEntry {
                hour += 1
                var e = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common,
                                 caughtAt: now.addingTimeInterval(-hour * 3600))
                e.id = "copy\(Int(hour))"
                var profile = PokemonProfile.generate(seed: UInt64(hour))
                profile.ivs = PokemonIVs(hp: ivs, attack: ivs, defense: ivs, specialAttack: ivs, specialDefense: ivs, speed: ivs)
                e.profile = profile
                return e
            }
            s.dex = [copy(12, ivs: 20), copy(12, ivs: 31), copy(12, ivs: 12), copy(15, ivs: 25), copy(15, ivs: 18),
                     copy(45, ivs: 22), copy(3, ivs: 30), copy(3, ivs: 14), copy(254, ivs: 27)]
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .viridianForest }, 1040))
        // 2026-11-05: the tiers open whole, the Shop's sections, the Bag waiting for the team, the new pages.
        scenarios.append(("x-tier-unlock", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 1]
            s.dungeons.bossesReached = ["viridianForest:15"]
            s.dungeons.bossesBeaten = ["viridianForest:15"]
            return s
        }(), { nav in nav.tab = .dungeons }, 1600))
        scenarios.append(("x-bag-kit", { var s = base(); s.inventory = ["explorerKit": 1]; return s }(),
                          { nav in nav.tab = .bag }, 600))
        scenarios.append(("x-shop", { var s = base(); s.usedSinceInstall = 9_000_000_000; return s }(),
                          { nav in nav.tab = .shop }, 1500))
        scenarios.append(("x-bag-exploring", {
            var s = base(); withDex(&s)
            s.dungeons.expedition = walked
            s.inventory = ["rareCandy": 3, "pokemonEgg": 1, "rareEgg": 1, "fireStone": 1, "ultraBall": 2]
            return s
        }(), { nav in nav.tab = .bag }, 900))
        scenarios.append(("x-my-team", { //AFTER
            var s = base(); withDex(&s) //AFTER
            s.dungeons.savedTeam = ["g143", "g6", "g94", "g149"] //AFTER
            return s //AFTER
        }(), { nav in nav.tab = .dungeons; nav.showingMyTeam = true }, 560)) //AFTER
        scenarios.append(("x-team-start", { //AFTER
            var s = base(); withDex(&s) //AFTER
            s.dungeons.savedTeam = ["g143", "g6", "g94", "g149"] //AFTER
            return s //AFTER
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .diglettsCave }, 1040)) //AFTER
        scenarios.append(("x-dungeon-page", { //AFTER
            var s = base(); withDex(&s) //AFTER
            s.dungeons.wins = ["viridianForest": 2, "diglettsCave": 1, "mtMoon": 1] //AFTER
            s.dungeons.bossesReached = ["mtMoon:36", "mtMoon:139"] //AFTER
            s.dungeons.bossesBeaten = ["mtMoon:36"] //AFTER
            s.dungeons.history = [ //AFTER
                DungeonRunRecord(dungeon: .mtMoon, endedAt: now.addingTimeInterval(-90_000), won: false, left: false, floor: 5, //AFTER
                                 floors: 8, tokens: 61_000_000, candies: 6, eggs: 0, items: 3, bossSpeciesID: 139, caught: false), //AFTER
                DungeonRunRecord(dungeon: .mtMoon, endedAt: now.addingTimeInterval(-7_200), won: true, left: false, floor: 8, //AFTER
                                 floors: 8, tokens: 100_000_000, candies: 14, eggs: 2, items: 5, bossSpeciesID: 36, caught: true), //AFTER
            ] //AFTER
            return s //AFTER
        }(), { nav in nav.tab = .dungeons; nav.dungeonDetail = .mtMoon }, 560)) //AFTER
        // 2026-11-09: the daily dungeon's team screen, its moves aimed at the known boss (PTB_CLOCK fixes the boss).
        scenarios.append(("x-team-daily", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["victoryRoad": 1]
            s.dungeons.savedTeam = ["g143", "g130", "g6", "g448", "g59", "g94"]
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .daily }, 1040))
        // 2026-11-09: the Bag by the Shop's sections; a recap with a Legendary Egg.
        scenarios.append(("x-bag-sections", {
            var s = base()
            s.inventory = ["legendaryEgg": 1, "rareEgg": 2, "pokemonEgg": 1, "greatBall": 3, "ultraBall": 1, "oranBerry": 4,
                           "revive": 1, "goldCapsule": 1, "rareCandy": 5, "fireStone": 2]
            return s
        }(), { nav in nav.tab = .bag }, 1500))
        scenarios.append(("x-recap-legendary", {
            var s = base()
            var r = result
            r.won = false; r.caught = false; r.firstVictory = false; r.unlocked = []; r.unlockedMove = nil
            r.dungeon = .daily
            var loot = ExpeditionLoot(candies: 3)
            loot.add(.oranBerry); loot.add(.oranBerry); loot.add(.goldCapsule); loot.add(.legendaryEgg); loot.add(.revive)
            r.loot = loot
            s.dungeons.lastResult = r
            return s
        }(), { _ in }, 900))
        // 2026-11-09: the travelling merchant (PTB_CLOCK on one of his days).
        scenarios.append(("x-merchant", {
            var s = base(); withDex(&s)
            s.inventory["rareEgg"] = 3
            s.usedSinceInstall = 2_400_000_000
            return s
        }(), { nav in nav.tab = .shop }, 900))
        scenarios.append(("x-merchant-none", { var s = base(); withDex(&s); return s }(), { nav in nav.tab = .shop }, 900))
        // 2026-11-09: the heal's wait grows the Pokémon raised; before, its tokens were held (PTB_BEFORE).
        scenarios.append(("x-heal-wait", {
            var s = base()
            var e = walked
            for i in e.team.indices { e.team[i].spec.hp = e.team[i].spec.stats.hp * [8, 30, 0, 22, 12, 0][i] / 100 }
            e.phase = .awaitingHeal(price: ExpeditionEngine.healPrice(cost: e.cost))
            e.reserve = env["PTB_BEFORE"] != nil ? 8_100_000 : 0
            s.dungeons.expedition = e
            return s
        }(), { _ in }, 1100))
        // 2026-11-09: the Hall of Origin's entry, one key since.
        scenarios.append(("x-hall-entry", {
            var s = base(); withDex(&s)
            for d in DungeonCatalog.all where !d.id.isChallenge && d.id != .hallOfOrigin { s.dungeons.wins[d.id.rawValue] = 1 }
            s.dungeons.bossesBeaten = ["mtCoronet:483", "mtCoronet:484", "mtCoronet:487"]
            s.inventory["legendaryKey"] = 1
            return s
        }(), { nav in nav.tab = .dungeons }, 980))
        scenarios.append(("x-type-chart", { base() }(), { nav in nav.tab = .dungeons; nav.showingTypeChart = true }, 560)) //AFTER
        scenarios.append(("x-ach-forms", { var s = base(); taurosDex(&s); return s }(), { nav in
            nav.openAchievement(.taurosBreeds) //AFTER
            //BEFORE nav.openAchievement(.rotomCatalog)
        }, 1100))
        scenarios.append(("x-bag-charms", {
            var s = base()
            taurosDex(&s)
            s.inventory = ["taurosBreeds": 1, "necrozmaForms": 1]
            return s
        }(), { nav in nav.tab = .bag }, 900))
        scenarios.append(("x-team-master", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["dragonsDen": 1]
            s.inventory["legendaryKey"] = 1
            s.inventory["masterBall"] = 1
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .seafoamIslands }, 1500))
        // 2026-11-06: the history, a past expedition's journal, a secret passage, the artifacts on a dungeon's page.
        func pastRuns(_ s: inout CompanionState) { //AFTER
            let ended = now.addingTimeInterval(-3_600) //AFTER
            s.dungeons.history = [ //AFTER
                DungeonRunRecord(dungeon: .mtMoon, endedAt: ended.addingTimeInterval(-86_400), won: false, left: false, floor: 6, //AFTER
                                 floors: 8, tokens: 140_000_000, candies: 1, eggs: 0, items: 2, bossSpeciesID: 139, caught: false), //AFTER
                DungeonRunRecord(dungeon: .viridianForest, endedAt: ended.addingTimeInterval(-40_000), won: true, left: false, floor: 5, //AFTER
                                 floors: 5, tokens: 75_000_000, candies: 1, eggs: 1, items: 2, bossSpeciesID: 12, caught: true), //AFTER
                DungeonRunRecord(dungeon: walked.dungeon, endedAt: ended, won: true, left: false, floor: walked.floors, //AFTER
                                 floors: walked.floors, tokens: walked.tokensIn, candies: 3, eggs: 1, items: 4, //AFTER
                                 bossSpeciesID: walked.boss.speciesID, caught: true, log: walked.log, team: walked.team), //AFTER
            ] //AFTER
        } //AFTER
        scenarios.append(("x-history", { var s = base(); pastRuns(&s); return s }(), { nav in nav.tab = .dungeons; nav.showingRunHistory = true }, 560)) //AFTER
        scenarios.append(("x-past-run", { var s = base(); pastRuns(&s); return s }(), //AFTER
                          { nav in nav.tab = .dungeons; nav.pastRun = now.addingTimeInterval(-3_600) }, 560)) //AFTER
        scenarios.append(("x-secret-log", { //AFTER
            var s = base() //AFTER
            var e = walked //AFTER
            e.log.append(ExpeditionLogEntry(id: e.log.count, floor: 4, date: now, kind: .secretPassage(skipped: true, loot: nil), isRare: true)) //AFTER
            e.log.append(ExpeditionLogEntry(id: e.log.count, floor: 6, date: now, kind: .branch(roll: 5, risky: true), isRare: false)) //AFTER
            s.dungeons.expedition = e //AFTER
            return s //AFTER
        }(), { nav in nav.showingExpeditionLog = true }, 640)) //AFTER
        scenarios.append(("x-page-artifacts", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 1, "diglettsCave": 1, "mtMoon": 1, "mtEmber": 1]
            s.inventory = ["griseousOrb": 1, "silverWing": 1, "dnaSplicers": 1]
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonDetail = .pokemonTower }, 560))
        scenarios.append(("exp-log", { var s = base(); s.dungeons.expedition = walked; return s }(),
                          { nav in nav.showingExpeditionLog = true }, 640))
        func withDex(_ s: inout CompanionState) {
            s.dex = [143, 130, 6, 448, 59, 94, 149, 248].enumerated().map { i, id in
                var e = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id], rarity: .common,
                                 caughtAt: now.addingTimeInterval(-Double(i) * 86_400), isShiny: i == 3)
                e.id = "g\(id)"
                e.profile = PokemonProfile.generate(seed: UInt64(id))
                // Real names, as a save keeps them: without them a Pokédex page read "#143".
                let names: [Int: [String: String]] = [
                    143: ["en": "Snorlax", "fr": "Ronflex", "de": "Relaxo"], 130: ["en": "Gyarados", "fr": "Léviator", "de": "Garados"],
                    6: ["en": "Charizard", "fr": "Dracaufeu", "de": "Glurak"], 448: ["en": "Lucario", "fr": "Lucario", "de": "Lucario"],
                    59: ["en": "Arcanine", "fr": "Arcanin", "de": "Arkani"], 94: ["en": "Gengar", "fr": "Ectoplasma", "de": "Gengar"],
                    149: ["en": "Dragonite", "fr": "Dracolosse", "de": "Dragoran"], 248: ["en": "Tyranitar", "fr": "Tyranocif", "de": "Despotar"],
                ]
                e.names = names[id].map { [id: $0] }
                e.namesVersion = DexEntry.currentNamesVersion
                return e
            }
        }
        scenarios.append(("bag-dungeons", {
            var s = base()
            s.inventory = ["ultraBall": 2, "greatBall": 1, "escapeRope": 1, "silverCapsule": 1, "goldCapsule": 1,
                           "explorerChest": 1, "sitrusBerry": 3, "legendaryKey": 1, "rareCandy": 3, "mint": 1]
            s.dungeons.eggs = [DungeonEgg(id: "a", baseID: 150, form: nil, isShiny: false, sourceSpeciesID: 150),
                               DungeonEgg(id: "b", baseID: 129, form: nil, isShiny: true, sourceSpeciesID: 130)]
            withDex(&s)
            return s
        }(), { nav in nav.tab = .bag }, 1100))
        // 2026-11-09: the Mint back, for the graduated Pokémon (its screen is the Capsules' one).
        func withNatures(_ s: inout CompanionState) {
            let natures: [PokemonNature] = [.adamant, .modest, .timid, .bold, .jolly, .calm, .brave, .quiet]
            for i in s.dex.indices { s.dex[i].nature = natures[i % natures.count] }
        }
        scenarios.append(("mint-bag", {
            var s = base(); s.inventory = ["mint": 2, "silverCapsule": 1, "ultraBall": 2, "sitrusBerry": 1, "rareCandy": 3]
            withDex(&s); withNatures(&s); return s
        }(), { nav in nav.tab = .bag }, 640))
        scenarios.append(("mint-shop", { var s = base(); s.usedSinceInstall = 9_000_000_000; return s }(),
                          { nav in nav.tab = .shop }, 640))
        scenarios.append(("mint-pick", { var s = base(); s.inventory = ["mint": 3]; withDex(&s); withNatures(&s); return s }(),
                          { nav in nav.capsule = .mint }, 560))
        scenarios.append(("mint-detail", { var s = base(); s.inventory = ["mint": 3]; withDex(&s); withNatures(&s); return s }(),
                          { nav in nav.capsule = .mint }, 560))
        // 2026-11-09: the card's copy button and the banner it copies, on a legendary (a friend's Uxie).
        scenarios.append(("catch-home", {
            var s = base()
            s.active = MonState(baseID: 480, pathIDs: [480], stageIndex: 0, usedAtStage: 7_000_000, rarity: .legendary,
                                totalForms: 1, nature: .naive)
            s.active?.profile = PokemonProfile.generate(seed: 480)
            s.active?.raising = RaisingRecord(hatchedAt: now.addingTimeInterval(-3_600))
            withDex(&s)
            return s
        }(), { _ in }, 700))
        // 2026-11-12: a Pokémon at 31 everywhere shows greyed; Silver Capsules chain on one Pokémon.
        scenarios.append(("capmax-grid", {
            var s = base(); s.inventory = ["silverCapsule": 3]; withDex(&s)
            if let i = s.dex.firstIndex(where: { $0.finalID == 143 }), var profile = s.dex[i].profile {
                for path in CompanionStore.ivKeyPaths { profile.ivs[keyPath: path] = 31 }
                s.dex[i].profile = profile
            }
            return s
        }(), { nav in nav.capsule = .silverCapsule }, 560))
        scenarios.append(("capsule-silver", {
            var s = base(); s.inventory = ["silverCapsule": 2]; withDex(&s); return s
        }(), { nav in nav.capsule = .silverCapsule }, 560))
        // 2026-11-09: the Capsule screen's search, shiny filter and sort, with a Pokédex to search in.
        scenarios.append(("capsule-gold", {
            var s = base(); s.inventory = ["goldCapsule": 1]; withDex(&s)
            let more = [384, 150, 888, 486, 445, 373, 376, 635, 25, 133, 197, 212, 282, 330, 350, 359, 445, 254, 257, 260]
            s.dex += more.enumerated().map { i, id in
                var e = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id],
                                 rarity: [384, 150, 888, 486].contains(id) ? .legendary : .rare,
                                 caughtAt: now.addingTimeInterval(-Double(i + 8) * 86_400), isShiny: i == 6)
                e.id = "c\(i)-\(id)"
                e.profile = PokemonProfile.generate(seed: UInt64(id) &* 7 &+ UInt64(i))
                return e
            }
            return s
        }(), { nav in nav.capsule = .goldCapsule }, 560))
        scenarios.append(("sheet-loop", { var s = base(); withDex(&s); return s }(),
                          { nav in nav.tab = .collection; nav.dexDetailCollectionID = "143" }, 1400))
        scenarios.append(("ach-medals", {
            var s = base()
            withDex(&s)
            s.dungeons.wins = ["viridianForest": 3, "diglettsCave": 1, "mtMoon": 2, "victoryRoad": 1]
            s.claimedAchievements = [CompanionState.regionTierKey(.adventureMedal, generation: 1)]
            return s
        }(), { nav in nav.achievementFocus = .discoveryMedal; nav.tab = .achievements }, 1400))
        scenarios.append(("team", { var s = base(); withDex(&s); return s }(),
                          { nav in nav.tab = .dungeons; nav.dungeonTeam = .viridianForest }, 1500))
        scenarios.append(("team-daily", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["victoryRoad": 1]
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .daily }, 1500))
        let fight: ExpeditionBattle? = walked.log.lazy.compactMap { entry -> ExpeditionBattle? in
            if case .battle(let b) = entry.kind, b.foes.count > 1 { return b } else { return nil }
        }.first
        // The longest battle, caught at moments of it: the render waits 3.5 s while it plays on.
        let wait = Int(env["PTB_WAIT"] ?? "") ?? 3500
        let longest = walked.log.compactMap { entry -> ExpeditionBattle? in
            if case .battle(let b) = entry.kind { return b } else { return nil }
        }.max { $0.duration < $1.duration }
        print("REPLAY>> longest \(longest?.duration ?? 0) ms, foes \(longest?.foes.count ?? 0)")
        let horde = walked.log.compactMap { entry -> ExpeditionBattle? in
            if case .battle(let b) = entry.kind, b.kind == .horde || (b.kind == .wild && b.foes.count > 1) { return b } else { return nil }
        }.max { $0.duration < $1.duration }
        print("REPLAY>> horde \(horde?.duration ?? 0) ms, foes \(horde?.foes.count ?? 0)")
        scenarios.append(("replay-horde", { var s = base(); s.dungeons.expedition = walked; return s }(),
                          { nav in nav.replayBattle = horde
                              nav.replayStart = max(0, Int(Double(horde?.duration ?? 0) * 0.35) - wait - 150) }, 700))
        for (name, share) in [("replay-a", 0.3), ("replay-b", 0.55), ("replay-c", 0.8)] {
            scenarios.append((name, { var s = base(); s.dungeons.expedition = walked; return s }(),
                              { nav in nav.replayBattle = longest
                                  nav.replayStart = max(0, Int(Double(longest?.duration ?? 0) * share) - wait - 150) }, 700))
        }
        scenarios.append(("replay", { var s = base(); s.dungeons.expedition = walked; return s }(),
                          { nav in nav.replayBattle = fight; nav.replayStart = (fight?.duration ?? 0) / 3 }, 700))
        scenarios.append(("challenges", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["victoryRoad": 1, "seafoamIslands": 1]
            return s
        }(), { nav in nav.tab = .dungeons }, 1600))
        scenarios.append(("challenges-states", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["victoryRoad": 1]
            let c = Calendar(identifier: .iso8601).dateComponents([.year, .month, .day], from: now)
            s.dungeons.dailyTried = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            return s
        }(), { nav in nav.tab = .dungeons }, 1600))
        scenarios.append(("sheet-mega", {
            var s = base(); withDex(&s)
            s.dungeons.battleForms = ["6-mega-x"]
            return s
        }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "6" }, 1400))
        scenarios.append(("result-mega", {
            var s = base(); withDex(&s)
            var r = result
            r.dungeon = .daily; r.firstVictory = false; r.unlocked = []; r.unlockedMove = nil; r.caught = false
            r.boss = ExpeditionBoss(speciesID: 6, form: PokemonForm("mega-x"), isShiny: false)
            r.loot = ExpeditionLoot(candies: 4); r.battleForm = "6-mega-x"
            s.dungeons.lastResult = r
            s.dungeons.battleForms = ["6-mega-x"]
            return s
        }(), { _ in }, 760))
        // 2026-11-09 (evening): the dungeon list with a run under way and the day's dungeon lost.
        scenarios.append(("cur-dungeons", {
            var s = base(); withDex(&s); s.dungeons.expedition = walked
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2]
            let c = Calendar(identifier: .iso8601).dateComponents([.year, .month, .day], from: now)
            s.dungeons.dailyTried = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            s.inventory["legendaryKey"] = 2
            return s
        }(), { nav in nav.tab = .dungeons }, 640))
        scenarios.append(("cur-won-dungeons", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2]
            let c = Calendar(identifier: .iso8601).dateComponents([.year, .month, .day], from: now)
            s.dungeons.dailyTried = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            s.dungeons.history = [DungeonRunRecord(dungeon: .daily, endedAt: now.addingTimeInterval(-600), won: true, left: false,
                                                   floor: 10, floors: 10, tokens: 1, candies: 0, eggs: 0, items: 0,
                                                   bossSpeciesID: 130, caught: false)]
            return s
        }(), { nav in nav.tab = .dungeons }, 640))
        // 2026-11-10 (#176): the artifacts' descriptions in the Bag.
        scenarios.append(("bag-artifacts", {
            var s = base(); withDex(&s)
            s.inventory = ["shinyCharm": 1, "silverWing": 1, "rainbowWing": 1, "oldSeaMap": 1, "clearBell": 1, "explorerKit": 1,
                           "oldAmber": 1, "dnaSplicers": 1]
            return s
        }(), { nav in nav.tab = .bag }, 1400))
        // 2026-11-10 (#180): the villains' teams, waiting, beaten, winning, their hideout, the run and its end.
        func ambush(_ won: Bool?, _ team: VillainTeam = .rocket, _ item: String = "shinyCharm", collapsed: Bool? = nil) -> VillainAmbush {
            var a = VillainAmbush(id: "a-\(item)", team: team, item: item, count: 1, at: now, seed: 7,
                                  grunts: Array(team.grunts.prefix(3)))
            a.won = won
            a.collapsed = collapsed
            return a
        }
        scenarios.append(("villain-wait", { var s = base(); withDex(&s)
            s.dungeons.ambushes = [ambush(nil)]
            s.dungeons.stashes = [VillainStash(team: .rocket, items: ["shinyCharm": 1])]; return s }(), { _ in }, 900))
        scenarios.append(("villain-folded", { var s = base(); withDex(&s)
            s.dungeons.ambushes = [ambush(nil, collapsed: true), ambush(nil, .skull, "rareCandy", collapsed: true)]
            s.dungeons.stashes = [VillainStash(team: .rocket, items: ["shinyCharm": 1]), VillainStash(team: .skull, items: ["rareCandy": 1])]
            return s }(), { _ in }, 900))
        scenarios.append(("villain-beaten", { var s = base(); withDex(&s); s.dungeons.ambushes = [ambush(true)]; return s }(),
                          { _ in }, 900))
        scenarios.append(("villain-lost", { var s = base(); withDex(&s); s.dungeons.ambushes = [ambush(false)]
            s.dungeons.stashes = [VillainStash(team: .rocket, items: ["shinyCharm": 1])]; return s }(), { _ in }, 900))
        // 2026-11-10: the Collection's statistics, on a copy of the owner's save when PTB_SAVE_COPY names one.
        func realOrSample() -> CompanionState {
            if let path = env["PTB_SAVE_COPY"], let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
               var s = try? JSONDecoder().decode(CompanionState.self, from: data) {
                s.language = language
                s.dungeons.expedition = nil
                s.dungeons.lastResult = nil
                s.dungeons.ambushes = []
                return s
            }
            var s = base(); withDex(&s); return s
        }
        scenarios.append(("stats-screen", realOrSample(), { nav in nav.tab = .collection; nav.showingCollectionStats = true }, 980))
        scenarios.append(("stats-tab", realOrSample(), { nav in nav.tab = .collection }, 980))
        // 2026-11-13: the costumed Pokémon, the owner's save with a few costumes in.
        func costumed(_ code: String, _ chain: [Int], shiny: Bool = false) -> DexEntry {
            var entry = DexEntry(baseID: SpeciesInfo.baseID(of: chain[0]), finalID: chain.last!, chainOrder: chain,
                                 rarity: .common, caughtAt: now, isShiny: shiny)
            entry.costume = code
            return entry
        }
        scenarios.append(("costume-screen", {
            var s = realOrSample()
            s.dex += [costumed("FALL_2018", [172, 25, 26]), costumed("HALLOWEEN_2025", [714, 715], shiny: true),
                      costumed("FALL_2022", [50, 51]), costumed("NOVEMBER_2018", [133, 134])]
            s.costumeEggTokens = 180_000_000
            return s
        }(), { nav in nav.tab = .collection; nav.showingCostumes = true }, 640))
        scenarios.append(("costume-bag", {
            var s = base()
            s.costumeEggs = [CostumeEgg(id: "a", code: "FALL_2022", speciesID: 710, form: PokemonForm("small"), month: 11),
                             CostumeEgg(id: "b", code: "HOLIDAY_2016", speciesID: 172, form: nil, month: 12)]
            return s
        }(), { nav in nav.tab = .bag }, 760))
        scenarios.append(("costume-home", {
            var s = base()
            var mon = MonState(baseID: 172, pathIDs: [172, 25], plannedPathIDs: [172, 25, 26], stageIndex: 1,
                               usedAtStage: 40_000_000, rarity: .common, totalForms: 3, nature: .jolly)
            mon.costume = "HOLIDAY_2016"
            s.active = mon
            return s
        }(), { _ in }, 980))
        // The owner's save as it is, its last result on Home.
        scenarios.append(("save-asis", {
            if let path = env["PTB_SAVE_COPY"], let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
               var s = try? JSONDecoder().decode(CompanionState.self, from: data) { s.language = language; return s }
            return base()
        }(), { _ in }, 1400))
        scenarios.append(("save-dungeons", {
            if let path = env["PTB_SAVE_COPY"], let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
               var s = try? JSONDecoder().decode(CompanionState.self, from: data) { s.language = language; return s }
            return base()
        }(), { nav in nav.tab = .dungeons }, 1400))
        scenarios.append(("costume-known", {
            var s = base()
            var mon = MonState(baseID: 172, pathIDs: [172, 25], plannedPathIDs: [172, 25, 26], stageIndex: 1,
                               usedAtStage: 0, rarity: .common, totalForms: 3, nature: .jolly)
            mon.costume = "HOLIDAY_2016"
            s.active = mon
            s.dex = [DexEntry(baseID: 172, finalID: 26, chainOrder: [172, 25, 26], rarity: .common, caughtAt: now)]
            return s
        }(), { _ in }, 980))
        scenarios.append(("costume-medals", {
            var s = base()
            s.dex = (CostumeCatalog.lot(month: 6) + CostumeCatalog.entries.filter { $0.month != 6 }.prefix(19)).map { entry in
                var record = DexEntry(baseID: SpeciesInfo.baseID(of: entry.speciesID), finalID: entry.speciesID,
                                      chainOrder: [entry.speciesID], rarity: .common, caughtAt: now, form: entry.form)
                record.costume = entry.code
                return record
            }
            return s
        }(), { nav in nav.tab = .achievements; nav.achievementFocus = .costumeMedal }, 980))
        scenarios.append(("hideout-abandon", {
            var s = base(); withDex(&s)
            s.dungeons.wins["viridianForest"] = 1
            s.dungeons.stashes = [VillainStash(team: .skull, items: ["rareCandy": 12, "oranBerry": 3])]
            return s
        }(), { nav in nav.tab = .dungeons }, 1600))
        scenarios.append(("costume-egg", {
            var s = base()
            s.active = nil
            s.eggUsage = 2_000_000
            s.eggFromCostume = CostumeEgg(id: "c", code: "HALLOWEEN_2025", speciesID: 714, form: nil, month: 10)
            return s
        }(), { _ in }, 980))
        // 2026-11-10: Mt. Coronet waits for every boss before it, six still to beat or catch.
        func coronet(_ s: inout CompanionState) {
            withDex(&s)
            let before = DungeonCatalog.bossDungeons(before: .mtCoronet)
            for id in before where id != .ceruleanCave { s.dungeons.wins[id.rawValue] = 1 }
            let left: Set<Int> = [6, 150, 101, 245, 609, 635]
            s.dungeons.bossesBeaten = Set(before.flatMap { id in
                DungeonCatalog.dungeon(id).bosses.filter { !left.contains($0) || $0 == 101 }.map { "\(id.rawValue):\($0)" }
            })
            let have = Set(DungeonCatalog.bosses(of: before).filter { !left.contains($0) } + [144, 145, 146, 243, 244, 249, 250, 380, 381, 382, 383]).sorted()
            s.dex += have.map { id in
                var e = DexEntry(baseID: SpeciesInfo.baseID(of: id), finalID: id, chainOrder: [id],
                                 rarity: SpeciesInfo.lineRarity(of: id), caughtAt: now)
                e.id = "c\(id)"
                return e
            }
        }
        scenarios.append(("coronet-tab", { var s = base(); coronet(&s); return s }(), { nav in nav.tab = .dungeons }, 980))
        scenarios.append(("coronet-page", { var s = base(); coronet(&s); return s }(),
                          { nav in nav.tab = .dungeons; nav.dungeonDetail = .mtCoronet }, 700))
        scenarios.append(("villain-hideout", { var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "victoryRoad": 2, "seafoamIslands": 1]
            s.dungeons.stashes = [VillainStash(team: .rocket, items: ["shinyCharm": 1, "rareCandy": 3]),
                                  VillainStash(team: .skull, items: ["rareCandy": 3])]
            return s }(), { nav in nav.tab = .dungeons }, 1500))
        scenarios.append(("villain-run", { var s = base(); withDex(&s)
            var e = walked
            e.dungeon = .rocketHideout
            e.boss = ExpeditionBoss(speciesID: 150, form: ArmoredMewtwo.form, isShiny: false)
            s.dungeons.expedition = e
            s.dungeons.stashes = [VillainStash(team: .rocket, items: ["shinyCharm": 1])]
            return s }(), { _ in }, 980))
        scenarios.append(("villain-result", { var s = base(); withDex(&s)
            var r = result
            r.dungeon = .rocketHideout; r.firstVictory = false; r.unlocked = []; r.unlockedMove = nil; r.caught = false
            r.boss = ExpeditionBoss(speciesID: 150, form: ArmoredMewtwo.form, isShiny: false)
            r.loot = ExpeditionLoot(candies: 6); r.recovered = ["shinyCharm": 1, "rareCandy": 3]
            s.dungeons.lastResult = r
            return s }(), { _ in }, 900))
        scenarios.append(("ref-home", { var s = base(); withDex(&s); return s }(), { _ in }, 1100))
        scenarios.append(("ref-dungeons", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2, "seafoamIslands": 1]
            s.inventory["legendaryKey"] = 2
            return s
        }(), { nav in nav.tab = .dungeons }, 2400))
        // 2026-11-10: the battle forms won in the catch log, and the day's boss kept once beaten.
        scenarios.append(("log-forms", {
            var s = base(); withDex(&s)
            s.dungeons.battleForms = ["6-mega-x", "94-gmax", "130-mega"]
            s.dungeons.battleFormsWonAt = ["6-mega-x": now.addingTimeInterval(-3_600), "94-gmax": now.addingTimeInterval(-1.5 * 86_400), "130-mega": now.addingTimeInterval(-0.5 * 86_400)] //AFTER
            return s
        }(), { nav in nav.tab = .collection; nav.showingCollectionLog = true }, 1400))
        scenarios.append(("won-boss-kept", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2, "seafoamIslands": 1]
            let c = Calendar(identifier: .iso8601).dateComponents([.year, .month, .day], from: now)
            s.dungeons.dailyTried = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            s.dungeons.weeklyTried = s.dungeons.dailyTried
            s.dungeons.battleForms = ["6-mega-x", "94-gmax"]
            s.dungeons.history = [DungeonRunRecord(dungeon: .daily, endedAt: now.addingTimeInterval(-600), won: true, left: false,
                                                   floor: 10, floors: 10, tokens: 1, candies: 0, eggs: 0, items: 0,
                                                   bossSpeciesID: 6, caught: false),
                                  DungeonRunRecord(dungeon: .weekly, endedAt: now.addingTimeInterval(-300), won: true, left: false,
                                                   floor: 12, floors: 12, tokens: 1, candies: 0, eggs: 0, items: 0,
                                                   bossSpeciesID: 94, caught: false)]
            return s
        }(), { nav in nav.tab = .dungeons }, 640))
        // 2026-11-10: the Hall of Origin's team rules, and the week's dungeon tried once a day.
        scenarios.append(("hall-team", {
            var s = base(); withDex(&s)
            for id in DungeonID.allCases where DungeonCatalog.dungeon(id).tier.rawValue <= 4 && !id.isChallenge { s.dungeons.wins[id.rawValue] = 1 }
            s.inventory["legendaryKey"] = 1
            if env["PTB_FORMS"] != nil { s.dungeons.battleForms = ["6-mega-x", "94-gmax"] }
            if env["PTB_CHOSEN"] != nil { s.dungeons.battleFormChoice = ["g6": "mega-x"] }
            return s
        }(), { nav in nav.tab = .dungeons; nav.dungeonTeam = .hallOfOrigin }, 640))
        scenarios.append(("weekly-lost", {
            var s = base(); withDex(&s)
            s.dungeons.wins = ["victoryRoad": 1, "seafoamIslands": 1]
            let c = Calendar(identifier: .iso8601).dateComponents([.year, .month, .day, .yearForWeekOfYear, .weekOfYear], from: now)
            s.dungeons.weeklyTried = env["PTB_BEFORE"] != nil ? String(format: "%04d-W%02d", c.yearForWeekOfYear ?? 0, c.weekOfYear ?? 0)
                : String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
            s.dungeons.history = [DungeonRunRecord(dungeon: .weekly, endedAt: now.addingTimeInterval(-600), won: false, left: false,
                                                   floor: 7, floors: 12, tokens: 1, candies: 0, eggs: 0, items: 0,
                                                   bossSpeciesID: 94, caught: false)]
            return s
        }(), { nav in nav.tab = .dungeons }, 640))
        scenarios.append(("candy-bag", {
            var s = base(); s.inventory = ["rareCandy": 3, "pokemonEgg": 1, "rareEgg": 1, "fireStone": 1, "ultraBall": 2]
            withDex(&s); return s
        }(), { nav in nav.tab = .bag }, 640))
        scenarios.append(("dungeons-fresh", { var s = base(); withDex(&s); return s }(), { nav in nav.tab = .dungeons }, 1600))
        scenarios.append(("exp-dungeons", {
            var s = base(); withDex(&s); s.dungeons.expedition = walked
            // What a team in the Cerulean Cave has behind it: T1 to T3 won, the Seafoam Islands too.
            s.dungeons.wins = ["viridianForest": 4, "diglettsCave": 2, "mtMoon": 3, "mtEmber": 1, "victoryRoad": 2,
                               "pokemonTower": 1, "dragonsDen": 1, "powerPlant": 1, "seafoamIslands": 1]
            s.dungeons.bossesReached = ["viridianForest:15", "viridianForest:12", "diglettsCave:51", "mtMoon:35"]
            s.dungeons.bossesBeaten = ["viridianForest:15", "viridianForest:12", "diglettsCave:51", "mtMoon:35"]
            s.inventory["legendaryKey"] = 2
            return s
        }(),
                          { nav in nav.tab = .dungeons }, 1600))

        for (name, state, setup, height) in scenarios where only == nil || name.hasPrefix(only!) {
            let suite = "ZZDungeonShots-\(UUID())"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
            try JSONEncoder().encode(state).write(to: file)
            let fixed = env["PTB_CLOCK"].flatMap(Double.init).map { Date(timeIntervalSince1970: $0) }
            let companion = CompanionStore(provider: PokeAPIClient.shared, clock: { fixed ?? Date() }, fileURL: file,
                                           defaults: defaults)
            companion.update(todayTokensByProvider: [:], todayDate: state.lastDate, monthTotal: 0,
                             burnTier: .idle, limitWarning: false, hasUsageData: true)
            for _ in 0..<800 where companion.currentLine == nil { try await Task.sleep(nanoseconds: 10_000_000) }
            defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
            defaults.set("2099-01-01", forKey: "changelogSeen")
            let usage = UsageStore(providers: [], claudeLimitsProvider: ZZDClaude(status: nil), discoverClaudeConfigDirs: { [] },
                readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] }, codexLimitsProvider: ZZDCodex(),
                antigravityLimitsProvider: ZZDAntigravity(), cursorLimitsProvider: ZZDCursor(), statusProvider: ZZDStatus(),
                autoRefresh: false, defaults: defaults)
            usage.companionMenu = UsageStore.CompanionMenu(toNext: 1, shop: companion.availableTokens,
                                                           dungeonFloor: companion.dungeonMenuFloor,
                                                           dungeonAlert: companion.dungeonNeedsAttention)
            print("MENU>> \(name): floor=\(companion.dungeonMenuFloor ?? "-") alert=\(companion.dungeonNeedsAttention)")
            let nav = PopoverNavigation()
            setup(nav)
            let updater = UpdateChecker(defaults: defaults)
            // PTB_TIP_FLOOR=n shows that floor's tooltip on the expedition's track, as on hover.
            let tip = env["PTB_TIP_FLOOR"].flatMap(Int.init).flatMap { n in
                companion.expedition.map { ExpeditionLogText.floor(n, of: $0, store: companion) }
            }
            let content = PopoverView().environment(usage).environment(companion).environment(updater).environment(nav)
                .environment(\.forcedHoverTipID, tip)
            let light = env["PTB_LIGHT"] != nil
            let host = NSHostingView(rootView: content.environment(\.colorScheme, light ? .light : .dark)
                .frame(width: PopoverMetrics.width, height: height, alignment: .top)
                .background(Color(nsColor: NSColor(calibratedWhite: light ? 0.95 : 0.13, alpha: 1))))
            host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: height)
            let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: PopoverMetrics.width, height: height),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: light ? .aqua : .darkAqua)
            window.contentView = host
            window.orderFront(nil)
            try await Task.sleep(for: .milliseconds(Int(env["PTB_WAIT"] ?? "") ?? 3500))
            host.layoutSubtreeIfNeeded()
            for raw in (env["PTB_CLICK"] ?? "").split(separator: ";").map(String.init)
            where !raw.isEmpty && name.hasPrefix(env["PTB_CLICK_ON"] ?? "capsule") {
                let xy = raw.split(separator: ",").compactMap { Double($0) }
                let point = NSPoint(x: xy[0], y: height - xy[1])
                func mouse(_ type: NSEvent.EventType, _ n: Int) -> NSEvent? {
                    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                                       timestamp: ProcessInfo.processInfo.systemUptime,
                                       windowNumber: window.windowNumber, context: nil, eventNumber: n,
                                       clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)
                }
                if env["PTB_HOVER"] != nil {
                    for n in 0..<4 {
                        try await Task.sleep(for: .milliseconds(80))
                        if let event = mouse(.mouseMoved, n + 1) { window.sendEvent(event) }
                    }
                } else if env["PTB_CLICK_BUTTON"] != nil {
                    // A button tracks the press in its own loop, waiting for the release from the queue: post it first.
                    if let up = mouse(.leftMouseUp, 3) { NSApp.postEvent(up, atStart: false) }
                    if let down = mouse(.leftMouseDown, 2) { window.sendEvent(down) }
                } else {
                    for (n, type) in [NSEvent.EventType.mouseMoved, .leftMouseDown, .leftMouseUp].enumerated() {
                        try await Task.sleep(for: .milliseconds(60))
                        if let event = mouse(type, n + 1) { window.sendEvent(event) }
                    }
                }
                try await Task.sleep(for: .milliseconds(1500))
                host.layoutSubtreeIfNeeded()
            }
            if let raw = env["PTB_SCROLL"],
               let scroll = ZZArtifactShotsTests.scrollViews(in: host).max(by: { $0.documentView?.frame.height ?? 0 < $1.documentView?.frame.height ?? 0 }) {
                let frame = scroll.convert(scroll.bounds, to: host)
                print("SCROLL>> \(name) doc=\(scroll.documentView?.frame.height ?? 0) clip=\(scroll.contentView.bounds.height) top=\(host.isFlipped ? frame.minY : host.bounds.height - frame.maxY)")
                scroll.contentView.scroll(to: NSPoint(x: 0, y: Double(raw) ?? 0))
                scroll.reflectScrolledClipView(scroll.contentView)
                try await Task.sleep(for: .milliseconds(400))
                host.layoutSubtreeIfNeeded()
            }
            let bounds = host.bounds
            let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 2),
                pixelsHigh: Int(bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            bitmap.size = bounds.size
            host.cacheDisplay(in: bounds, to: bitmap)
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: URL(fileURLWithPath: out).appendingPathComponent("\(name)-\(language.rawValue).png"))
            if name.hasPrefix("catch"), let image = await CatchImage.render(companion, colorScheme: light ? .light : .dark) {
                try XCTUnwrap(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: out).appendingPathComponent("\(name)-banner-\(light ? "light" : "dark")-\(language.rawValue).png"))
            }
            window.close()
        }
    }
}
