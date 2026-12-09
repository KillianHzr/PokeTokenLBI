import AppKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import Tokedex

private struct ZZProvider: UsageProvider {
    let id: String
    let displayName: String
    let reportsCost = true
    let today: DailyUsage
    let enrichment: ProviderEnrichment
    func fetchDaily() async throws -> DailyUsage? { today }
    func fetchEnrichment() async -> ProviderEnrichment { enrichment }
}
private struct ZZClaude: ClaudeLimitsProviding {
    var status: LimitStatus?
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus {
        guard let status else { throw LimitsError.keychainInteractionNotAllowed }
        return status
    }
}
private struct ZZCodex: CodexLimitsProviding { func fetch() async throws -> CodexRateLimitStatus? { nil } }
private struct ZZAntigravity: AntigravityLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct ZZCursor: CursorLimitsProviding { func fetch() async throws -> CursorRateLimitStatus? { nil } }
private struct ZZStatus: ProviderStatusProviding { func fetch() async -> [String: ProviderStatus] { [:] } }

/// Serves a drawn placeholder for every PokeAPI sprite: Pokémon sprites cannot be committed, so the PR renders
/// never show one. A Pokémon is a blob in its types' colors with its number; a shiny gets a gold ring and a star.
private final class PlaceholderSprites: URLProtocol, @unchecked Sendable {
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

/// Temporary PR harness (never committed): the popover's screens with a sample save and placeholder sprites. Run with
/// CFFIXED_USER_HOME at an empty folder so the app's own sprite cache is not read.
@MainActor
final class ZZArtifactShotsTests: XCTestCase {
    private func entry(_ chain: [Int], _ rarity: Rarity, day: Int) -> DexEntry {
        DexEntry(baseID: chain[0], finalID: chain.last!, chainOrder: chain, rarity: rarity,
                 caughtAt: Date(timeIntervalSince1970: 1_790_000_000 + Double(day) * 86_400), nature: .modest,
                 names: Dictionary(uniqueKeysWithValues: chain.map { ($0, ["en": "#\($0)"]) }))
    }

    private func state(active: MonState?, inventory: [String: Int]) -> CompanionState {
        var state = CompanionState()
        state.language = .en
        state.installBaselineSet = true
        state.lastDate = LocalUsageReader.todayKey()
        state.usedSinceInstall = 48_000_000
        state.inventory = inventory
        // No event banner unless a scenario asks for one.
        #if AFTER
        state.claimedEventEggs = Set(EventEgg.allCases.flatMap { [$0.key(year: 2026), $0.key(year: 2027)] })
        #endif
        // Celebi and Shaymin, Manaphy (from Phione), Arceus: three new artifacts ready. Magearna and two Treasures of
        // Ruin: two in progress. Reshiram and Zekrom: the DNA Splicers now wait for Kyurem.
        state.dex = [
            entry([251], .legendary, day: 1), entry([492], .legendary, day: 2), entry([489, 490], .legendary, day: 3),
            entry([493], .legendary, day: 4), entry([801], .legendary, day: 5), entry([1001], .legendary, day: 6),
            entry([1002], .legendary, day: 7), entry([643], .legendary, day: 8), entry([644], .legendary, day: 9),
            entry([647], .legendary, day: 10),
        ]
        state.active = active
        return state
    }

    static func scrollViews(in view: NSView) -> [NSScrollView] {
        (view as? NSScrollView).map { [$0] } ?? [] + view.subviews.flatMap { scrollViews(in: $0) }
    }

    func testRenderScreens() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let tag = ProcessInfo.processInfo.environment["PTB_SHOT_TAG"] ?? "after"
        let only = ProcessInfo.processInfo.environment["PTB_ONLY"]
        guard SpriteStore.shared.directory.path.contains("/fakehome") else {
            XCTFail("run with CFFIXED_USER_HOME at an empty folder: sprites at \(SpriteStore.shared.directory.path)")
            return
        }
        URLProtocol.registerClass(PlaceholderSprites.self)
        defer { URLProtocol.unregisterClass(PlaceholderSprites.self) }

        let charmeleon = MonState(baseID: 4, pathIDs: [4, 5], plannedPathIDs: [4, 5, 6], stageIndex: 1,
                                  usedAtStage: 60_000_000, rarity: .common, totalForms: 3, nature: .brave)
        var scenarios: [(name: String, state: CompanionState, setup: (PopoverNavigation) -> Void, artifacts: Bool, height: Double)] = [
            ("achievements-artifacts", state(active: charmeleon, inventory: ["rareCandy": 2]), { _ in }, true, 1180),
        ]
        #if AFTER
        let larvitar = MonState(baseID: 246, pathIDs: [246], plannedPathIDs: [246, 247, 248], stageIndex: 0,
                                usedAtStage: 20_000_000, rarity: .rare, totalForms: 3, nature: .brave)
        scenarios += [
            ("w2-home-goals-fr", { var s = state(active: larvitar, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .home }, false, 640),
            ("w2-shop-fr", {
                var s = state(active: larvitar, inventory: ["rainbowWing": 1, "jadeOrb": 1])
                s.language = .fr
                s.usedSinceInstall = 180_000_000
                return s
            }(), { nav in nav.tab = .shop }, false, 900),
            ("w2-news-fr", {
                var s = state(active: larvitar, inventory: [:])
                s.language = .fr
                s.claimedEventEggs = []
                return s
            }(), { _ in }, false, 360),
            ("w2-calendar-fr", {
                var s = state(active: larvitar, inventory: [:])
                s.language = .fr
                s.claimedEventEggs = ["autumn@2026", "pokemonDay@2026"]
                s.eventEggHatches = ["autumn@2026": 251]
                s.birthday = Birthday(month: 1, day: 14)
                return s
            }(), { nav in nav.showingCalendar = true }, false, 560),
            ("w2-treasure-fr", {
                var s = state(active: larvitar, inventory: ["explorerKit": 1, "rareEgg": 1, "rareCandy": 6])
                s.language = .fr
                s.unseenTreasures = ["rareEgg": 1, "rareCandy": 6]
                return s
            }(), { nav in nav.tab = .home }, false, 420),
            ("w2-jackpot-fr", {
                var s = state(active: larvitar, inventory: ["explorerKit": 1, "legendaryEgg": 1])
                s.language = .fr
                s.unseenTreasures = ["legendaryEgg": 1]
                return s
            }(), { nav in nav.tab = .home }, false, 420),
            ("w2-amber-dig-fr", {
                var s = state(active: larvitar, inventory: [:])
                s.language = .fr
                s.dex += SpeciesGoal.fossils.enumerated().map { entry([$0.element], .rare, day: 20 + $0.offset) }
                return s
            }(), { nav in nav.tab = .achievements }, true, 1500),
            ("w2-amber-artifacts-fr", {
                var s = state(active: larvitar, inventory: [:])
                s.language = .fr
                s.dex += SpeciesGoal.fossils.enumerated().map { entry([$0.element], .rare, day: 20 + $0.offset) }
                // The other artifacts this Pokédex unlocks, claimed: the Old Amber comes first.
                s.claimedAchievements = ["magmaStone", "oaksLetter", "legendPlate"]
                s.inventory = ["magmaStone": 1, "oaksLetter": 1]
                return s
            }(), { nav in nav.tab = .achievements }, true, 700),
            ("w2-kit-artifacts-fr", {
                var s = state(active: larvitar, inventory: [:])
                s.language = .fr
                s.dex += SpeciesGoal.explorers.enumerated().map { entry([$0.element], .rare, day: 40 + $0.offset) }
                return s
            }(), { nav in nav.tab = .achievements }, true, 900),
            ("w2-savelock-fr", { var s = state(active: larvitar, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .home }, false, 420),
            ("w2-home-footer-fr", { var s = state(active: larvitar, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .home }, false, 640),
            ("w2-home-footer-de", { var s = state(active: larvitar, inventory: [:]); s.language = .de; return s }(),
             { nav in nav.tab = .home }, false, 640),
            ("w2-home-footer-ru", { var s = state(active: larvitar, inventory: [:]); s.language = .ru; return s }(),
             { nav in nav.tab = .home }, false, 640),
        ]
        scenarios += [
            ("bag-eggs", state(active: charmeleon, inventory: ["rareCandy": 2, "rareEgg": 1, "uncommonEgg": 1]),
             { nav in nav.tab = .bag }, false, 420),
            ("bag-artifacts", state(active: charmeleon, inventory: ["lunarWing": 1, "meteorite": 1, "oaksLetter": 1,
                                                                     "seaIncense": 1, "shockDrive": 1, "zRing": 1,
                                                                     "scrollOfDarkness": 1, "relicVase": 1]),
             { nav in nav.tab = .bag }, false, 760),
            ("catchlog-fr", {
                var s = state(active: { var m = charmeleon; m.hasNewForm = true; m.rarity = .uncommon; m.nature = .docile; return m }(), inventory: [:])
                s.language = .fr
                s.dex[1].hasNewForm = true
                s.dex[2].hasNewForm = true
                s.dex[2].releasedAt = Date(timeIntervalSince1970: 1_791_000_000)
                return s
            }(), { nav in nav.tab = .collection; nav.showingCollectionLog = true }, false, 900),
            ("dexforms-vivillon", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.dex.append(DexEntry(baseID: 664, finalID: 666, chainOrder: [664, 665, 666], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_791_000_000), form: PokemonForm("continental")))
                return s
            }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "666" }, false, 1100),
            ("dexforms-alcremie", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.dex.append(DexEntry(baseID: 868, finalID: 869, chainOrder: [868, 869], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_791_000_000),
                                      form: PokemonForm("ruby-cream-strawberry")))
                return s
            }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "869" }, false, 1500),
            ("achievements-forms", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                func e(_ chain: [Int], _ forms: [String]) -> [DexEntry] {
                    forms.map { DexEntry(baseID: chain[0], finalID: chain.last!, chainOrder: chain, rarity: .common,
                                         caughtAt: Date(timeIntervalSince1970: 1_791_000_000), form: PokemonForm($0)) }
                }
                s.dex = e([741], ["baile", "pom-pom", "pau", "sensu"]) + e([351], ["normal", "sunny", "rainy"])
                    + e([479], ["normal", "heat"]) + e([774], ["red", "blue"])
                    + e([664, 665, 666], ["meadow", "polar", "garden", "ocean", "jungle"]) + e([201], ["a", "b", "c"])
                return s
            }(), { nav in nav.tab = .achievements }, true, 1300),
            ("tips", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.dex = [DexEntry(baseID: 155, finalID: 157, chainOrder: [155, 156, 157], rarity: .common,
                                  caughtAt: Date(timeIntervalSince1970: 1_791_000_000))]
                    + ["meadow", "polar", "garden", "ocean", "jungle"].map {
                        DexEntry(baseID: 664, finalID: 666, chainOrder: [664, 665, 666], rarity: .common,
                                 caughtAt: Date(timeIntervalSince1970: 1_791_000_000), form: PokemonForm($0))
                    }
                return s
            }(), { nav in nav.tab = .achievements }, false, 200),
            ("dexforms-shinyonly", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.dex.append(DexEntry(baseID: 664, finalID: 666, chainOrder: [664, 665, 666], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_791_000_000), form: PokemonForm("continental")))
                s.dex.append(DexEntry(baseID: 664, finalID: 666, chainOrder: [664, 665, 666], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_792_000_000), isShiny: true,
                                      form: PokemonForm("meadow")))
                return s
            }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "666" }, false, 1100),
            ("whatsnew-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.changelogSeenBefore = Set(Changelog.days.dropFirst().flatMap(\.entries).map(\.id)); nav.showingChangelog = true },
             false, 1200),
            ("ideas-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.showingIdeas = true }, false, 560),
            ("footer-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .bag }, false, 640),
            ("stats-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                for (k, id) in [1, 4, 7, 25, 133].enumerated() {
                    s.dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: .common,
                                          caughtAt: Date().addingTimeInterval(-Double(k) * 86_400 * 1.3), isShiny: k == 2))
                }
                return s
            }(), { nav in nav.showingRecap = true }, false, 700),
            ("fulldex-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                for id in [1, 2, 3, 4, 5, 6, 7, 8, 9, 25, 35, 39, 52, 54, 63, 66, 74, 92, 129, 133, 147] {
                    s.dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: id == 147 ? .rare : (id % 3 == 0 ? .uncommon : .common),
                                          caughtAt: Date(timeIntervalSince1970: 1_791_000_000), isShiny: id == 25))
                }
                return s
            }(), { nav in nav.tab = .collection }, false, 760),
            ("fulldex-missing-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                for id in [1, 2, 3, 4, 5, 6, 7, 8, 9, 25, 35, 39, 52, 54, 63, 66, 74, 92, 129, 133, 147] {
                    s.dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: .common,
                                          caughtAt: Date(timeIntervalSince1970: 1_791_000_000)))
                }
                return s
            }(), { nav in nav.tab = .collection; nav.dexScope = .missing }, false, 760),
            ("achievements-dig", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                let rocks = FossilDig.rockSpecies.filter { !CollectorBonus.fossilLines.contains($0) && !PokemonForm.hasForms(speciesID: $0) }
                s.dex = rocks.prefix(13).map { DexEntry(baseID: $0, finalID: $0, chainOrder: [$0], rarity: .common,
                                                         caughtAt: Date(timeIntervalSince1970: 1_791_000_000)) }
                    + [138, 142].map { DexEntry(baseID: $0, finalID: $0, chainOrder: [$0], rarity: .rare,
                                                caughtAt: Date(timeIntervalSince1970: 1_791_000_000)) }
                s.claimedAchievements = ["excavation@1"]
                return s
            }(), { nav in nav.tab = .achievements }, true, 4200),
            ("achievements-dig-yours", {
                var s = state(active: charmeleon, inventory: ["fossilEgg": 4])
                s.language = .fr
                let rocks = FossilDig.rockSpecies.filter { !CollectorBonus.fossilLines.contains($0) && !PokemonForm.hasForms(speciesID: $0) }
                s.dex = rocks.prefix(14).map { DexEntry(baseID: $0, finalID: $0, chainOrder: [$0], rarity: .common,
                                                         caughtAt: Date(timeIntervalSince1970: 1_791_000_000)) }
                    + [138, 140, 142, 345, 408, 564, 566, 696, 698, 881].map {
                        DexEntry(baseID: $0, finalID: $0, chainOrder: [$0], rarity: .rare, caughtAt: Date(timeIntervalSince1970: 1_791_000_000))
                    }
                s.claimedAchievements = Set((1...5).map { "excavation@\($0)" })
                return s
            }(), { nav in nav.tab = .achievements }, true, 4200),
            ("bag-fossil", { var s = state(active: charmeleon, inventory: ["fossilEgg": 2]); s.language = .fr; return s }(),
             { nav in nav.tab = .bag }, false, 420),
            ("settings-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.showSettings = true }, false, 620),
            ("event-banner", { var s = state(active: charmeleon, inventory: ["rareCandy": 2]); s.claimedEventEggs = []; return s }(),
             { _ in }, false, 300),
            ("bag-event-eggs", state(active: charmeleon, inventory: ["rareCandy": 2, "halloweenEgg": 1, "christmasEgg": 1,
                                                                      "springEgg": 1, "companionEgg": 1]),
             { nav in nav.tab = .bag }, false, 640),
            ("bonuses", state(active: charmeleon, inventory: ["oaksLetter": 1, "relicVase": 1, "meteorite": 1,
                                                               "seaIncense": 1, "lunarWing": 1]),
             { nav in nav.showingBonuses = true }, false, 640),
            ("limits-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.candyGrantTier = ["claude.fiveHour": 2, "claude.sevenDay": 15]
                s.candyWindowPlan = ["claude.fiveHour": 5, "claude.sevenDay": 5]
                return s
            }(), { _ in }, false, 900),
            ("home-eta-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { _ in }, false, 420),
            ("tokencandies-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.tokenCandyTokens = 44_000_000
                s.tokenCandiesEarned = 3
                return s
            }(), { _ in }, false, 760),
            ("shop-odds-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.usedSinceInstall = 3_000_000_000
                return s
            }(), { nav in nav.tab = .shop }, false, 1100),
            ("bag-odds-fr", { var s = state(active: charmeleon, inventory: ["pokemonEgg": 1, "rareEgg": 1, "fireStone": 2,
                                                                          "silverWing": 1, "teraOrb": 1, "seaIncense": 1, "mint": 3])
                              s.language = .fr; return s }(),
             { nav in nav.tab = .bag }, false, 1300),
            ("update-error-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { _ in }, false, 360),
            ("bag-fossil-locked-fr", {
                var m = charmeleon
                m.fromFossilEgg = true
                var s = state(active: m, inventory: ["fossilEgg": 2])
                s.language = .fr
                return s
            }(), { nav in nav.tab = .bag }, false, 420),
            ("dex-raising-fr", {
                var s = state(active: nil, inventory: [:])
                s.language = .fr
                var record = RaisingRecord(hatchedAt: Date(timeIntervalSince1970: 1_791_000_000))
                record.tokensByProvider = ["claude_code": 54_100_000, "codex": 21_100_000]
                record.tokensByModel = ["claude-opus-5-5": 50_000_000, "gpt-5-codex": 21_100_000, "claude-haiku-5-5": 4_100_000]
                record.cost = 41.2
                s.dex.append(DexEntry(baseID: 4, finalID: 6, chainOrder: [4, 5, 6], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_791_157_000), nature: .hardy).withRaising(record))
                return s
            }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "6" }, false, 1500),
        ]
        #else
        let larvitar = MonState(baseID: 246, pathIDs: [246], plannedPathIDs: [246, 247, 248], stageIndex: 0,
                                usedAtStage: 20_000_000, rarity: .rare, totalForms: 3, nature: .brave)
        let noEvents = Set(EventEgg.allCases.flatMap { [$0.key(year: 2026), $0.key(year: 2027)] })
        scenarios += [
            ("w2-home-goals-fr", {
                var s = state(active: larvitar, inventory: [:]); s.language = .fr; s.claimedEventEggs = noEvents; return s
            }(), { nav in nav.tab = .home }, false, 640),
            ("w2-shop-fr", {
                var s = state(active: larvitar, inventory: ["rainbowWing": 1, "jadeOrb": 1])
                s.language = .fr
                s.usedSinceInstall = 180_000_000
                s.claimedEventEggs = noEvents
                return s
            }(), { nav in nav.tab = .shop }, false, 900),
            ("w2-news-fr", { var s = state(active: larvitar, inventory: [:]); s.language = .fr; return s }(),
             { _ in }, false, 360),
        ]
        scenarios += [
            ("event-banner", state(active: charmeleon, inventory: ["rareCandy": 2]), { _ in }, false, 300),
            ("catchlog-fr", {
                var s = state(active: { var m = charmeleon; m.hasNewForm = true; m.rarity = .uncommon; m.nature = .docile; return m }(), inventory: [:])
                s.language = .fr
                s.dex[1].hasNewForm = true
                s.dex[2].hasNewForm = true
                s.dex[2].releasedAt = Date(timeIntervalSince1970: 1_791_000_000)
                return s
            }(), { nav in nav.tab = .collection; nav.showingCollectionLog = true }, false, 900),
            ("dexforms-vivillon", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                s.dex.append(DexEntry(baseID: 664, finalID: 666, chainOrder: [664, 665, 666], rarity: .common,
                                      caughtAt: Date(timeIntervalSince1970: 1_791_000_000), form: PokemonForm("continental")))
                return s
            }(), { nav in nav.tab = .collection; nav.dexDetailCollectionID = "666" }, false, 1100),
            ("whatsnew-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.changelogSeenBefore = Set(Changelog.days.dropFirst().flatMap(\.entries).map(\.id)); nav.showingChangelog = true },
             false, 1200),
            ("stats-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                for (k, id) in [1, 4, 7, 25, 133].enumerated() {
                    s.dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: .common,
                                          caughtAt: Date().addingTimeInterval(-Double(k) * 86_400 * 1.3), isShiny: k == 2))
                }
                return s
            }(), { nav in nav.showingRecap = true }, false, 700),
            ("fulldex-fr", {
                var s = state(active: charmeleon, inventory: [:])
                s.language = .fr
                for id in [1, 2, 3, 4, 5, 6, 7, 8, 9, 25, 35, 39, 52, 54, 63, 66, 74, 92, 129, 133, 147] {
                    s.dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: id == 147 ? .rare : (id % 3 == 0 ? .uncommon : .common),
                                          caughtAt: Date(timeIntervalSince1970: 1_791_000_000), isShiny: id == 25))
                }
                return s
            }(), { nav in nav.tab = .collection }, false, 760),
            ("footer-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .bag }, false, 640),
            ("bag-artifacts", state(active: charmeleon, inventory: ["lunarWing": 1, "meteorite": 1, "oaksLetter": 1,
                                                                     "seaIncense": 1, "shockDrive": 1, "zRing": 1]),
             { nav in nav.tab = .bag }, false, 760),
            ("settings-fr", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.showSettings = true }, false, 620),
            ("achievements-dig", { var s = state(active: charmeleon, inventory: [:]); s.language = .fr; return s }(),
             { nav in nav.tab = .achievements }, true, 1500),
        ]
        #endif
        for scenario in scenarios where only == nil || scenario.name.hasPrefix(only!) {
            let suite = "ZZArtifactShots-\(UUID())"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
            try JSONEncoder().encode(scenario.state).write(to: file)
            // A save there but unreadable: the store locks its writes and the banner says so.
            if scenario.name.contains("savelock") {
                try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)
            }
            let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
            companion.update(todayTokensByProvider: [:], todayDate: scenario.state.lastDate, monthTotal: 0,
                             burnTier: .idle, limitWarning: false, hasUsageData: true)
            for _ in 0..<800 where scenario.state.active != nil && companion.currentLine == nil {
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            #if HOVERTIP
            if ProcessInfo.processInfo.environment["PTB_PRINT_HINT"] != nil {
                await PokemonNameDisplayStore.shared.loadMissing(PokemonForm.nameResources(speciesID: 666),
                                                                 provider: PokemonNameClient.shared)
                let graduated = companion.state.collectedForms(speciesID: 666, graduatedOnly: true)
                let names = PokemonForm.forms(speciesID: 666).filter { !graduated.contains($0) }.map {
                    PokemonForm.label(speciesID: 666, form: $0, language: .fr) ?? $0.rawValue
                }
                print("HINT>>" + L(.fr).missingFormsHint(names))
            }
            #endif
            defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
            defaults.set("2099-01-01", forKey: "changelogSeen")
            var providers: [any UsageProvider] = []
            if ["stats", "limits", "home", "tokencandies"].contains(where: scenario.name.contains) {
                let formatter = LocalUsageReader.localDayFormatter()
                let now = Date()
                let monthStart = LocalUsageReader.startOfMonth(now)
                let day = Calendar.current.component(.day, from: now)
                let series = (0..<day).map { offset in
                    let date = Calendar.current.date(byAdding: .day, value: offset, to: monthStart)!
                    let tokens = (offset * 7 % 9 + 2) * 9_300_000
                    return DailyUsage(date: formatter.string(from: date), inputTokens: tokens, outputTokens: 0,
                                      cacheCreationTokens: 0, cacheReadTokens: 0, totalTokens: tokens,
                                      totalCost: Double(tokens) / 1_000_000 * 0.9)
                }
                let weekKey = formatter.string(from: LocalUsageReader.startOfWeek(now))
                let toolID = scenario.name.contains("tokencandies") ? "cursor" : "claude_code"
                providers = [ZZProvider(id: toolID, displayName: toolID == "cursor" ? "Cursor" : "Claude Code", today: series.last!,
                    enrichment: ProviderEnrichment(blocksOK: true,
                        weekTotal: PeriodUsage(period: weekKey, daily: series.filter { $0.date >= weekKey }),
                        monthTotal: PeriodUsage(period: LocalUsageReader.monthKey(now), daily: series),
                        monthDaily: series, periodsOK: true))]
            }
            var claudeStatus: LimitStatus?
            if scenario.name.hasPrefix("limits") {
                let reset5 = ISO8601DateFormatter().string(from: Date().addingTimeInterval(2.4 * 3600))
                let reset7 = ISO8601DateFormatter().string(from: Date().addingTimeInterval(3.2 * 86_400))
                let json = "{\"five_hour\":{\"utilization\":42,\"resets_at\":\"\(reset5)\"},\"seven_day\":{\"utilization\":63,\"resets_at\":\"\(reset7)\"}}"
                claudeStatus = try JSONDecoder().decode(LimitStatus.self, from: Data(json.utf8))
                claudeStatus?.rateLimitTier = "default_claude_max_5x"
            }
            if scenario.name.hasPrefix("home") { companion.usagePacePerDay = 250_000_000 }
            let usage = UsageStore(providers: providers, claudeLimitsProvider: ZZClaude(status: claudeStatus), discoverClaudeConfigDirs: { [] },
                readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] }, codexLimitsProvider: ZZCodex(),
                antigravityLimitsProvider: ZZAntigravity(), cursorLimitsProvider: ZZCursor(), statusProvider: ZZStatus(),
                autoRefresh: false, defaults: defaults)
            if !providers.isEmpty { await usage.refresh(scheduleEmptyRetry: false) }
            let nav = PopoverNavigation()
            scenario.setup(nav)
            let height = scenario.height
            #if AFTER
            let category: AchievementsView.AchievementCategory = scenario.name.contains("forms") ? .forms
                : scenario.name.contains("dig") ? .evolutionStones : .legendaryArtifacts
            #else
            let category: AchievementsView.AchievementCategory = scenario.name.contains("dig") ? .evolutionStones : .legendaryArtifacts
            #endif
            #if AFTER
            let statusFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite)-update-status")
            if scenario.name.hasPrefix("update-error") { try "error: build failed".write(to: statusFile, atomically: true, encoding: .utf8) }
            let updater = UpdateChecker(defaults: defaults, updateStatusURL: statusFile)
            #else
            let updater = UpdateChecker(defaults: defaults)
            #endif
            let requirement = ProcessInfo.processInfo.environment["PTB_REQ"].flatMap(ItemKind.init(rawValue:))
            let goal = UnlockRequirementView(store: companion, kind: requirement ?? .rareCandy)
                .padding(.horizontal, 14).padding(.top, Double(ProcessInfo.processInfo.environment["PTB_TOP"] ?? "14") ?? 14)
            #if HOVERTIP
            let goalView = AnyView(goal.hoverTipHost()
                .environment(\.forcedHoverTipID, ProcessInfo.processInfo.environment["PTB_FORCE_TIP"]))
            #else
            let goalView = AnyView(goal)
            #endif
            let content: AnyView = requirement != nil
                ? goalView
                : scenario.name.contains("dig")
                ? AnyView(AchievementsView(store: companion, nav: nav, category: category)
                    .padding(.horizontal, PopoverMetrics.padding).padding(.top, 10))
                : scenario.artifacts
                ? AnyView(ScrollView { AchievementsView(store: companion, nav: nav, category: category) }
                    .padding(.horizontal, PopoverMetrics.padding).padding(.top, 10))
                : AnyView(PopoverView().environment(usage).environment(companion)
                    .environment(updater).environment(nav))
            let light = ProcessInfo.processInfo.environment["PTB_LIGHT"] != nil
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
            try await Task.sleep(for: .milliseconds(3500))
            host.layoutSubtreeIfNeeded()
            // A click at "x,y" points from the top left (the Normal segment of the appearance picker).
            if let raw = ProcessInfo.processInfo.environment["PTB_CLICK"] {
                let xy = raw.split(separator: ",").compactMap { Double($0) }
                let point = NSPoint(x: xy[0], y: height - xy[1])
                for (n, type) in [NSEvent.EventType.mouseMoved, .leftMouseDown, .leftMouseUp].enumerated() {
                    try await Task.sleep(for: .milliseconds(60))
                    if let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                                                      timestamp: ProcessInfo.processInfo.systemUptime,
                                                      windowNumber: window.windowNumber, context: nil, eventNumber: n + 1,
                                                      clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) {
                        window.sendEvent(event)
                    }
                }
                try await Task.sleep(for: .milliseconds(1500))
                host.layoutSubtreeIfNeeded()
            }
            // Scrolled to a part of a long page (Settings' lower sections).
            if let raw = ProcessInfo.processInfo.environment["PTB_SCROLL"],
               let scroll = Self.scrollViews(in: host).max(by: { $0.documentView?.frame.height ?? 0 < $1.documentView?.frame.height ?? 0 }) {
                let end = (scroll.documentView?.frame.height ?? 0) - scroll.contentView.bounds.height
                let offset = raw == "end" ? max(0, end) : (Double(raw) ?? 0)
                scroll.contentView.scroll(to: NSPoint(x: 0, y: offset))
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
                .write(to: URL(fileURLWithPath: out).appendingPathComponent("\(scenario.name)-\(tag).png"))
            window.close()
        }
    }
}
