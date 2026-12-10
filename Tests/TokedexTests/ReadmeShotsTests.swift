import AppKit
import SwiftUI
import XCTest
@testable import Tokedex

/// The README's pictures: the production views, drawn with a sample save, sample usage and sample limits, in English,
/// Korean and Japanese. Skipped unless `PTB_README_DIR` names a folder. The sprites and PokéAPI's data are fetched into
/// a fake home, so the real one (its save, its logs, its caches) is never read:
///
///     export CFFIXED_USER_HOME=$(mktemp -d) PTB_STATE_DIR=$(mktemp -d)
///     PTB_README_DIR=/tmp/readme/shots swift test --filter ReadmeShotsTests/testReadmePictures
///     PTB_README_FILM_DIR=/tmp/readme/films swift test --filter ReadmeShotsTests/testReadmeFilms
///     python3 scripts/readme/compose.py /tmp/readme/shots /tmp/readme/films
///
/// `PTB_README_ONLY` keeps the pictures whose name starts with it, `PTB_README_LANGS` the languages (`en,ko,ja`),
/// `PTB_README_WAIT` the milliseconds given to each page to fetch its sprites (more on a cold cache).
///
/// Pictures are 2x, 360 pt wide like the popover. AppKit controls (the limits' bars, segmented pickers, switches) are
/// drawn by AppKit in their inactive colors in a test process; `ShotWindow` gives them their active look.
@MainActor
final class ReadmeShotsTests: XCTestCase {
    private var out: URL!
    private var wait: Int = 4000

    func testReadmePictures() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["PTB_README_DIR"] else { throw XCTSkip("PTB_README_DIR not set: the README pictures are made on demand") }
        // Never the real home: its sprite cache, save and logs stay out of the pictures.
        let realHome = String(cString: getpwuid(getuid()).pointee.pw_dir)
        guard env["CFFIXED_USER_HOME"] != nil, NSHomeDirectory() != realHome,
              !SpriteStore.shared.directory.path.hasPrefix(realHome + "/") else {
            return XCTFail("run with CFFIXED_USER_HOME at an empty folder (sprites at \(SpriteStore.shared.directory.path))")
        }
        out = URL(fileURLWithPath: dir)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        wait = Int(env["PTB_README_WAIT"] ?? "") ?? 4000
        let only = env["PTB_README_ONLY"]
        let languages = (env["PTB_README_LANGS"] ?? "en,ko,ja").split(separator: ",").compactMap { AppLanguage(rawValue: String($0)) }

        // Names of the sample Pokédex, fetched once from PokéAPI and kept for every page and language.
        let named = try await namedState()
        // Settings show the app's version: the one `scripts/build-app.sh` builds, not the test runner's.
        let version = try Self.appVersion()
        ReadmeVersion.value = version
        ReadmeVersion.swap()
        defer { ReadmeVersion.swap() }

        for language in languages {
            let suffix = language == .en ? "" : "-\(language.rawValue)"
            for page in Self.pages where only == nil || page.name.hasPrefix(only!) {
                var state = named
                page.state(&state)
                let scene = try await Scene(state: state, language: language)
                let nav = PopoverNavigation()
                try await page.setup(scene.companion, nav)
                // The Stats page on its "Breakdown" tab, as `PopoverView` hosts the page.
                let view: AnyView = page.name == "breakdown"
                    ? AnyView(StatsScreen(store: scene.usage, companion: scene.companion, initialTab: .breakdown) {}
                        .frame(width: PopoverMetrics.width).hoverTipHost()
                        .environment(\.locale, language.displayLocale))
                    : AnyView(PopoverView().environment(scene.usage).environment(scene.companion)
                        .environment(scene.updater).environment(nav))
                try await shoot(view, name: "\(page.name)\(suffix)", scrolled: page.scrolled)
                scene.close()
            }
            if only == nil || only!.hasPrefix("pet") {
                let scene = try await Scene(state: named, language: language)
                try await shootPet(scene, name: "pet\(suffix)", frames: language == languages.first)
                scene.close()
            }
            // The menu bar item says numbers only: one set for every language.
            if language == languages.first, only == nil || only!.hasPrefix("menubar") {
                // As it comes (tokens to the next stage, and the Shop's), today's tokens with the Claude limit,
                // today's tokens and cost, and the Pokémon alone.
                let variants: [(String, [String: Bool])] = [
                    ("companion", ["showEvolutionInMenu": true, "showShopInMenu": true]),
                    ("limit", ["showTokensInMenu": true, "showLimitInMenu": true]),
                    ("cost", ["showTokensInMenu": true, "showCostInMenu": true]),
                    ("still", [:]),
                ]
                for (variant, settings) in variants {
                    let scene = try await Scene(state: named, language: language, menu: settings)
                    try await shootMenuBar(scene, name: "menubar-\(variant)")
                    scene.close()
                }
            }
        }
    }

    // MARK: Films

    /// The README's films: the same views, picture by picture, while what they show moves as it does in the app (today's
    /// tokens climbing and the Pokémon growing, the limits filling, the Pokédex filling, a battle replayed, an egg
    /// hatching). Skipped unless `PTB_README_FILM_DIR` names a folder; each film is a folder of PNGs and `times.json`,
    /// the milliseconds at which each picture was taken. Same fake home as the pictures.
    func testReadmeFilms() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["PTB_README_FILM_DIR"] else { throw XCTSkip("PTB_README_FILM_DIR not set: the README films are made on demand") }
        let realHome = String(cString: getpwuid(getuid()).pointee.pw_dir)
        guard env["CFFIXED_USER_HOME"] != nil, NSHomeDirectory() != realHome,
              !SpriteStore.shared.directory.path.hasPrefix(realHome + "/") else {
            return XCTFail("run with CFFIXED_USER_HOME at an empty folder (sprites at \(SpriteStore.shared.directory.path))")
        }
        out = URL(fileURLWithPath: dir)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        wait = Int(env["PTB_README_WAIT"] ?? "") ?? 4000
        let only = env["PTB_README_ONLY"]
        let languages = (env["PTB_README_LANGS"] ?? "en,ko,ja").split(separator: ",").compactMap { AppLanguage(rawValue: String($0)) }
        let named = try await namedState()
        ReadmeVersion.value = try Self.appVersion()
        ReadmeVersion.swap()
        defer { ReadmeVersion.swap() }
        for language in languages {
            let suffix = language == .en ? "" : "-\(language.rawValue)"
            if only == nil || "home".hasPrefix(only!) { try await filmHome(named, language, "home\(suffix)") }
            if only == nil || "limits".hasPrefix(only!) { try await filmLimits(named, language, "limits\(suffix)") }
            if only == nil || "dex".hasPrefix(only!) { try await filmDex(named, language, "dex\(suffix)") }
            if only == nil || "battle".hasPrefix(only!) { try await filmBattle(named, language, "battle\(suffix)") }
            if only == nil || "egg".hasPrefix(only!) { try await filmEgg(named, language, "egg\(suffix)") }
            if only == nil || "fusion".hasPrefix(only!) { try await filmFusion(named, language, "fusion\(suffix)") }
        }
    }

    /// Pictures of one view at a steady pace, with the time each was taken.
    @MainActor
    private final class Film {
        let folder: URL
        let start = Date()
        var times: [Int] = []
        let host: NSView
        let window: NSWindow
        let interval: Double

        init(_ folder: URL, host: NSView, window: NSWindow, fps: Double = 13, fresh: Bool = true) throws {
            self.folder = folder
            self.host = host
            self.window = window
            interval = 1 / fps
            if fresh { try? FileManager.default.removeItem(at: folder) }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }

        /// One picture, then the rest of the frame's time.
        func take() async throws {
            let began = Date()
            host.layoutSubtreeIfNeeded()
            let bounds = host.bounds
            let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 2),
                pixelsHigh: Int(bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            bitmap.size = bounds.size
            host.cacheDisplay(in: bounds, to: bitmap)
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: folder.appendingPathComponent(String(format: "%04d.png", times.count)))
            times.append(Int(Date().timeIntervalSince(start) * 1000))
            let left = interval - Date().timeIntervalSince(began)
            if left > 0 { try await Task.sleep(for: .milliseconds(Int(left * 1000))) }
        }

        func finish() throws {
            try JSONEncoder().encode(times).write(to: folder.appendingPathComponent("times.json"))
            print("README>> film \(folder.lastPathComponent): \(times.count) pictures in \(times.last ?? 0) ms")
            window.close()
        }
    }

    /// The popover as it opens, in a window of its natural height (or `height`), scrollers out of sight.
    private func popoverHost(_ scene: Scene, _ nav: PopoverNavigation, height: CGFloat? = nil) async throws -> (NSHostingView<AnyView>, NSWindow) {
        let content = AnyView(PopoverView().environment(scene.usage).environment(scene.companion)
            .environment(scene.updater).environment(nav)
            .environment(\.colorScheme, .dark)
            .frame(width: PopoverMetrics.width)
            .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1))))
        let host = NSHostingView(rootView: content)
        let window = Self.window(for: host, size: NSSize(width: PopoverMetrics.width, height: height ?? 800))
        try await Task.sleep(for: .milliseconds(wait))
        host.layoutSubtreeIfNeeded()
        let fit = height ?? max(200, host.fittingSize.height)
        window.setContentSize(NSSize(width: PopoverMetrics.width, height: fit))
        host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: fit)
        try await Task.sleep(for: .milliseconds(600))
        host.layoutSubtreeIfNeeded()
        for scroll in Self.views(NSScrollView.self, in: host) {
            scroll.verticalScroller?.alphaValue = 0
            scroll.horizontalScroller?.alphaValue = 0
        }
        return (host, window)
    }

    private static func scrollToEnd(_ host: NSView) {
        guard let scroll = scrollViews(in: host)
            .max(by: { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }) else { return }
        let end = (scroll.documentView?.frame.height ?? 0) - scroll.contentView.bounds.height
        scroll.contentView.scroll(to: NSPoint(x: 0, y: max(0, end)))
        scroll.reflectScrolledClipView(scroll.contentView)
        scroll.verticalScroller?.alphaValue = 0
    }

    /// Home while Claude Code works: today's tokens climb, the Dragonair grows and evolves into Dragonite.
    private func filmHome(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        var state = named
        state.active?.usedAtStage = 92_000_000   // 8M short of Dragonite
        let scene = try await Scene(state: state, language: language)
        let (host, window) = try await popoverHost(scene, PopoverNavigation())
        let film = try Film(out.appendingPathComponent(name), host: host, window: window)
        let claude = scene.providers[0]
        var tokens = claude.todayTokens
        for frame in 0..<96 {
            if (6..<72).contains(frame) {
                tokens += 300_000 + Int(Self.noise(frame) * 120_000)
                claude.setToday(tokens)
                await scene.usage.refresh(scheduleEmptyRetry: false)
                scene.feed()
            }
            try await film.take()
        }
        try film.finish()
        scene.close()
    }

    /// Home scrolled to the official limits, two Claude accounts: the main one's session fills, then the other tab's.
    private func filmLimits(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        let work = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".claude-work")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let main = SampleClaudeLimits(fiveHour: 34, week: 62.2)
        let other = SampleClaudeLimits(fiveHour: 9, week: 18)
        let scene = try await Scene(state: named, language: language, claudeLimits: main, accounts: [work], accountLimits: other)
        let nav = PopoverNavigation()
        let (host, window) = try await popoverHost(scene, nav)
        Self.scrollToEnd(host)
        try await Task.sleep(for: .milliseconds(400))
        let film = try Film(out.appendingPathComponent(name), host: host, window: window)
        for frame in 0..<92 {
            if (4..<40).contains(frame) {
                main.fiveHour += 0.65
                main.week += 0.04
            }
            if frame == 46 { nav.claudeAccountID = ClaudeAccountRoots.pathKey(for: work) }
            if (52..<86).contains(frame) {
                other.fiveHour += 0.9
                other.week += 0.12
            }
            if (4..<40).contains(frame) || (52..<86).contains(frame) || frame == 46 {
                await scene.usage.refresh(scheduleEmptyRetry: false)
                Self.scrollToEnd(host)
            }
            try await film.take()
        }
        try film.finish()
        scene.close()
    }

    /// The Pokédex's first Kanto rows, filling line by line: each picture a Pokédex with one more line graduated.
    private func filmDex(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        let lines: [[Int]] = [[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 12], [13, 14, 15], [16, 17, 18], [19, 20]]
        let roots = Set(lines.map { $0[0] })
        let folder = out.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for step in 0...lines.count {
            var state = named
            state.dex.removeAll { roots.contains($0.baseID) }
            for (k, chain) in lines.prefix(step).enumerated() {
                let rarity = Rarity.from(captureRate: SpeciesInfo.all[chain[0]]?.captureRate ?? 255, isLegendary: false, isMythical: false)
                state.dex.append(DexEntry(baseID: chain[0], finalID: chain.last!, chainOrder: chain, rarity: rarity,
                                          caughtAt: Date().addingTimeInterval(-Double(k) * 3600), nature: .hardy))
            }
            let scene = try await Scene(state: state, language: language)
            let nav = PopoverNavigation()
            nav.tab = .collection
            nav.dexScope = .all
            let (host, window) = try await popoverHost(scene, nav)
            let film = try Film(folder, host: host, window: window, fresh: false)
            film.times = Array(repeating: 0, count: step)
            try await film.take()
            if step == lines.count { try film.finish() } else { window.close() }
            scene.close()
        }
    }

    /// The arena replaying the longest battle of an expedition three floors into Mt. Moon.
    private func filmBattle(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        let scene = try await Scene(state: named, language: language)
        let store = scene.companion
        _ = store.startExpedition(.mtMoon, team: store.composeTeam(for: .mtMoon))
        let context = ExpeditionContext(tier: .t2, shinyDenominator: 64, now: Date())
        store.changeDungeons { progress in
            guard var e = progress.expedition else { return }
            for _ in 0..<4 { _ = ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context) }
            progress.expedition = e
        }
        let battle = store.state.dungeons.expedition?.log.compactMap { entry -> ExpeditionBattle? in
            if case .battle(let b) = entry.kind { return b } else { return nil }
        }.max { $0.duration < $1.duration }
        let nav = PopoverNavigation()
        nav.replayBattle = battle
        nav.replayStart = 0
        let (host, window) = try await popoverHost(scene, nav)
        let film = try Film(out.appendingPathComponent(name), host: host, window: window)
        for _ in 0..<120 { try await film.take() }
        try film.finish()
        scene.close()
    }

    /// Home with an egg: the tokens fill it until it hatches, whatever it brings.
    private func filmEgg(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        var state = named
        state.active = nil
        state.eggUsage = 0
        let scene = try await Scene(state: state, language: language)
        let (host, window) = try await popoverHost(scene, PopoverNavigation())
        let film = try Film(out.appendingPathComponent(name), host: host, window: window)
        let claude = scene.providers[0]
        var tokens = claude.todayTokens
        let step = max(10_000, scene.companion.eggHatchThreshold / 24)
        for frame in 0..<110 {
            if (5..<34).contains(frame) {
                tokens += step
                claude.setToday(tokens)
                await scene.usage.refresh(scheduleEmptyRetry: false)
                scene.feed()
            }
            try await film.take()
        }
        try film.finish()
        scene.close()
    }

    /// Tokedex 3's showcase as it begins: two Pokémon come apart into their pixels, wind into a double helix and
    /// rebuild as their fusion; the camera pulls back onto a wall of fusions and "Fusions." lands on it.
    private func filmFusion(_ named: CompanionState, _ language: AppLanguage, _ name: String) async throws {
        let scene = try await Scene(state: named, language: language)
        UpdateShowcaseView.chosen = FusionKey(head: 6, body: 94)
        defer { UpdateShowcaseView.chosen = nil }
        func view(_ t: Double) -> AnyView {
            AnyView(UpdateShowcaseView(store: scene.companion, onDone: {}, frozenTime: t)
                .environment(\.colorScheme, .dark)
                .frame(width: PopoverMetrics.width, height: UpdateShowcaseView.minHeight)
                .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1))))
        }
        let host = NSHostingView(rootView: view(0))
        let window = Self.window(for: host, size: NSSize(width: PopoverMetrics.width, height: UpdateShowcaseView.minHeight))
        // The pair's sprites, the fusion's and the wall's sheets.
        try await Task.sleep(for: .milliseconds(max(wait, 10_000)))
        let film = try Film(out.appendingPathComponent(name), host: host, window: window)
        var t = 0.0
        while t <= 7.3 {
            host.rootView = view(t)
            try await film.take()
            t += 1.0 / 13
        }
        try film.finish()
        scene.close()
    }

    private typealias Page = (name: String, state: (inout CompanionState) -> Void,
                              setup: @MainActor (CompanionStore, PopoverNavigation) async throws -> Void,
                              scrolled: Double?)

    /// Every page the README shows, with what each needs on top of the sample save.
    private static let pages: [Page] = {
        let same: (inout CompanionState) -> Void = { _ in }
        func nav(_ change: @escaping @MainActor @Sendable (PopoverNavigation) -> Void)
            -> @MainActor (CompanionStore, PopoverNavigation) async throws -> Void {
            { _, nav in change(nav) }
        }
        // A T2 dungeon, three floors in: Home tells the expedition, the arena replays its first battle.
        let expedition: @MainActor (CompanionStore, PopoverNavigation) async throws -> Void = { store, _ in
            _ = store.startExpedition(.mtMoon, team: store.composeTeam(for: .mtMoon))
            let context = ExpeditionContext(tier: .t2, shinyDenominator: 64, now: Date())
            store.changeDungeons { progress in
                guard var e = progress.expedition else { return }
                for _ in 0..<4 { _ = ExpeditionEngine.feed(&e, tokens: e.floorCost, context: context) }
                progress.expedition = e
            }
        }
        return [
            ("home", same, nav { _ in }, nil),
            ("limits", same, nav { _ in }, 1),
            ("stats", same, nav { $0.showingRecap = true }, nil),
            ("breakdown", same, nav { _ in }, nil),
            ("pokedex", same, nav { $0.tab = .collection; $0.dexScope = .all }, nil),
            ("profile", same, nav { $0.tab = .collection; $0.dexDetailCollectionID = "6" }, nil),
            ("catchlog", same, nav { $0.tab = .collection; $0.showingCollectionLog = true }, nil),
            ("battleforms", same, nav { $0.tab = .collection; $0.showingBattleForms = true }, nil),
            ("collectionstats", same, nav { $0.tab = .collection; $0.showingCollectionStats = true }, nil),
            ("costumes", same, nav { $0.tab = .collection; $0.showingCostumes = true }, nil),
            ("bag", same, nav { $0.tab = .bag }, nil),
            ("shop", same, nav { $0.tab = .shop }, nil),
            ("achievements", same, nav { $0.tab = .achievements }, nil),
            ("dungeons", same, nav { $0.tab = .dungeons }, nil),
            // The fusion Pokédex, the Pokédex switched to Fusions: a dozen had, some shiny, two liked.
            ("fusiondex", { state in
                let had: [(Int, Int, Bool)] = [(6, 94, false), (149, 248, false), (25, 6, true), (150, 149, false),
                                               (94, 143, true), (130, 6, false), (144, 25, false), (133, 94, true),
                                               (1, 7, false), (6, 3, false), (6, 3, true), (25, 133, false)]
                state.fusionDex = had.enumerated().map { i, fusion in
                    FusionDexEntry(key: FusionKey(head: fusion.0, body: fusion.1), isShiny: fusion.2,
                                   firstAt: Date(timeIntervalSince1970: 1_796_000_000 + Double(i) * 3600))
                }
                state.favoriteFusions = Set([FusionKey(head: 6, body: 94), FusionKey(head: 150, body: 149)]
                    .compactMap(FusionCatalog.code))
            }, nav { $0.tab = .collection; $0.dexShowsFusions = true }, nil),
            ("expedition", same, expedition, nil),
            ("replay", same, { store, nav in
                try await expedition(store, nav)
                // Its longest battle, a third of the way in.
                let battle = store.state.dungeons.expedition?.log.compactMap { entry -> ExpeditionBattle? in
                    if case .battle(let b) = entry.kind { return b } else { return nil }
                }.max { $0.duration < $1.duration }
                nav.replayBattle = battle
                nav.replayStart = (battle?.duration ?? 0) / 3
            }, nil),
            ("ambush", { state in
                state.dungeons.ambushes = [VillainAmbush(id: "readme-1", team: .magma, item: "rareCandy", count: 6,
                                                         at: Date().addingTimeInterval(-1800), seed: 7, grunts: [218, 322, 228],
                                                         won: nil, battle: nil, collapsed: nil)]
            }, nav { _ in }, nil),
            ("hideout", { state in
                state.dungeons.stashes = [VillainStash(team: .aqua, items: ["mint": 2, "ultraBall": 3])]
            }, nav { $0.tab = .dungeons }, nil),
            ("advent", { state in
                let day = Calendar.current.component(.day, from: Date())
                state.advent?.opened = Set(1..<max(2, min(day, 25)))
            }, nav { $0.showingAdvent = true }, nil),
            ("calendar", same, nav { $0.showingCalendar = true }, nil),
            ("luck", same, nav { $0.showingLuck = true }, nil),
            ("settings", same, nav { $0.showSettings = true }, nil),
            ("advanced", same, nav { $0.showSettings = true; $0.expandAdvancedOnOpen = true }, 0.8),
        ]
    }()

    // MARK: The sample save

    /// A few weeks of play: a Pokédex filled the way eggs fill it (Kanto most, then fewer each region), a Dragonair
    /// growing, a Bag and a Shop balance, the first dungeons won.
    private func namedState() async throws -> CompanionState {
        let state = Self.sampleState()
        let suite = "ReadmeShots-names-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try JSONEncoder().encode(state).write(to: file)
        let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
        await companion.backfillMissingDexNames()
        // The achievements this Pokédex has earned, claimed as a player would: their stones and artifacts in the Bag.
        _ = companion.claimAllAchievements()
        return companion.state
    }

    private static func appVersion() throws -> String {
        let script = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("scripts/build-app.sh")
        let text = try String(contentsOf: script, encoding: .utf8)
        let line = try XCTUnwrap(text.split(separator: "\n").first { $0.hasPrefix("VERSION=") })
        return line.dropFirst("VERSION=".count).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
    }

    nonisolated static func noise(_ seed: Int) -> Double {
        let value = sin(Double(seed) * 12.9898 + 78.233) * 43_758.5453
        return value - floor(value)
    }

    private static func sampleState() -> CompanionState {
        let now = Date()
        var state = CompanionState()
        state.installBaselineSet = true
        state.lastDate = LocalUsageReader.todayKey()
        state.usedSinceInstall = 7_420_000_000
        state.spentTokens = 4_870_000_000
        // No event egg waiting: the pages show what they are for.
        state.claimedEventEggs = Set(EventEgg.allCases.flatMap { [$0.key(year: 2026), $0.key(year: 2027)] })

        // Lines as eggs bring them: most of Kanto, fewer in each later region, a few legendaries, three shinies.
        let share: [Int: Double] = [1: 0.78, 2: 0.5, 3: 0.36, 4: 0.28, 5: 0.2, 6: 0.16, 7: 0.14, 8: 0.12, 9: 0.12]
        let legendaries: Set<Int> = [145, 243]
        // The Dragonair being raised is a line new to this Pokédex.
        let raised = 147
        var dex: [DexEntry] = []
        let roots = SpeciesInfo.all.values.filter { $0.evolvesFrom == nil && $0.id <= 1025 }.map(\.id).sorted()
        for root in roots {
            guard root != raised, let info = SpeciesInfo.all[root] else { continue }
            let kept = [1, 4, 7, 63, 133, 172].contains(root)
            let rarity = Rarity.from(captureRate: info.captureRate, isLegendary: info.isLegendary, isMythical: false)
            // Commons hatch most, rares seldom.
            let weights: [Rarity: Double] = [.common: 1.2, .uncommon: 0.8, .rare: 0.35]
            let weight = weights[rarity] ?? 0
            if !kept, info.isLegendary ? !legendaries.contains(root) : noise(root) >= (share[info.generation] ?? 0.1) * weight {
                continue
            }
            var chain = [root]
            while let next = PokemonEvolutionData.children(of: chain.last!, form: nil).first, chain.count < 3 {
                chain.append(next)
            }
            let k = dex.count
            dex.append(DexEntry(baseID: root, finalID: chain.last!, chainOrder: chain,
                                rarity: rarity,
                                caughtAt: now.addingTimeInterval(-Double(k) * 4.1 * 3600 - 3600),
                                isShiny: [7, 41, 88].contains(k),
                                nature: PokemonNature.allCases[(root * 7) % PokemonNature.allCases.count]))
        }
        // Two of December's costumes, collected: a Pichu line and an Eevee in their holiday outfits.
        for (chain, code, days) in [([172, 25, 26], "HOLIDAY_2016", 2.0), ([133, 134], "HOLIDAY_2022", 3.0)] {
            var entry = DexEntry(baseID: chain[0], finalID: chain.last!, chainOrder: chain, rarity: .common,
                                 caughtAt: now.addingTimeInterval(-days * 86_400), nature: .jolly)
            entry.costume = code
            dex.append(entry)
        }
        state.dex = dex
        // Three Mega Evolutions won in the daily dungeon.
        state.dungeons.battleForms = ["3-mega", "6-mega-x", "65-mega"]
        state.active = MonState(baseID: 147, pathIDs: [147, 148], plannedPathIDs: [147, 148, 149], stageIndex: 1,
                                usedAtStage: 64_000_000, rarity: .rare, totalForms: 3, nature: .modest)
        state.inventory = ["rareCandy": 4, "mint": 2, "uncommonEgg": 1, "greatBall": 6, "ultraBall": 2,
                           "sitrusBerry": 5, "revive": 2]
        // The Claude windows' Rare Candy as the app records them once it has seen the limits: a Max 5x plan, five
        // candies a session and twenty-five a week, two and fifteen of them paid so far (42% and 63%).
        state.candyWindowPlan = ["claude.fiveHour": 5, "claude.sevenDay": 5]
        state.candyGrantTier = ["claude.fiveHour": 2, "claude.sevenDay": 15]
        // December's Advent calendar, opened: no banner over the pages.
        let year = Calendar.current.component(.year, from: now)
        state.advent = AdventProgress(year: year, opened: Set(1...25))
        state.dungeons.wins = [DungeonID.viridianForest.rawValue: 3, DungeonID.diglettsCave.rawValue: 2,
                               DungeonID.mtMoon.rawValue: 1]
        state.dungeons.bossesBeaten = [DungeonProgress.bossKey(.viridianForest, 15), DungeonProgress.bossKey(.diglettsCave, 51),
                                      DungeonProgress.bossKey(.mtMoon, DungeonCatalog.dungeon(.mtMoon).bosses[0])]
        return state
    }

    // MARK: A page's world: the save, the usage, the limits

    @MainActor
    private final class Scene {
        let companion: CompanionStore
        let usage: UsageStore
        let updater: UpdateChecker
        let defaults: UserDefaults
        let suite: String
        let file: URL
        let providers: [SampleProvider]

        init(state base: CompanionState, language: AppLanguage, menu: [String: Bool] = [:],
             claudeLimits: SampleClaudeLimits = SampleClaudeLimits(), accounts: [URL] = [],
             accountLimits: SampleClaudeLimits = SampleClaudeLimits()) async throws {
            var state = base
            state.language = language
            suite = "ReadmeShots-\(UUID().uuidString)"
            defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
            try JSONEncoder().encode(state).write(to: file)
            companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
            companion.usagePacePerDay = 160_000_000
            defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
            defaults.set("2099-01-01", forKey: "changelogSeen")
            let menuItems = ["showTokensInMenu": false, "showLimitInMenu": false, "showCostInMenu": false,
                             "showEvolutionInMenu": false, "showShopInMenu": false].merging(menu) { _, new in new }
            defaults.set(true, forKey: UsageStore.companionMenuDefaultsKey)
            for (key, value) in menuItems { defaults.set(value, forKey: key) }
            // The floating pet larger than its default and at its smoothest, for its film.
            defaults.set("smooth", forKey: "animationQuality")
            defaults.set(144.0, forKey: "floatingPetSize")
            providers = Self.providers()
            usage = UsageStore(providers: providers, claudeLimitsProvider: claudeLimits,
                               additionalClaudeLimitsProvider: { _ in accountLimits },
                               discoverClaudeConfigDirs: { accounts }, readDefaultIdentity: { nil },
                               claudeUsageEntries: { _ in [] }, codexLimitsProvider: NoCodexLimits(),
                               antigravityLimitsProvider: NoAntigravityLimits(), cursorLimitsProvider: NoCursorLimits(),
                               statusProvider: NoIncidents(), autoRefresh: false, defaults: defaults)
            usage.localizationLanguage = language
            updater = UpdateChecker(defaults: defaults)
            await usage.refresh(scheduleEmptyRetry: false)
            companion.todayUsageDetails = usage.todayUsageDetails
            companion.providerNames = Dictionary(usage.snapshots.map { ($0.providerID, $0.displayName) },
                                                 uniquingKeysWith: { a, _ in a })
            // Today's tokens as `AppDelegate.updateCompanion` hands them over. The sample save has no ledger yet, so
            // this first look only seeds it: nothing is credited, and the Pokémon works along instead of sleeping.
            feed()
            for _ in 0..<800 where companion.currentLine == nil { try await Task.sleep(nanoseconds: 10_000_000) }
            // The companion's numbers for the menu bar, as `AppDelegate.observeCompanionMenu` hands them over.
            usage.companionMenu = UsageStore.CompanionMenu(toNext: companion.menuTokensToNext, shop: companion.availableTokens,
                                                           dungeonFloor: companion.dungeonMenuFloor,
                                                           dungeonAlert: companion.dungeonNeedsAttention)
        }

        /// Today's tokens as `AppDelegate.updateCompanion` hands them over: the first look seeds the ledger of a save
        /// that has none (nothing is credited), the next ones credit what was added since.
        func feed() {
            companion.update(todayTokensByProvider: usage.todayTokensByProvider, todayDate: LocalUsageReader.todayKey(),
                             monthTotal: usage.monthTotalTokens, burnTier: usage.burnTier, limitWarning: false,
                             hasUsageData: usage.hasUsageData)
        }

        func close() {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: file)
        }

        /// Claude Code and Codex, this month day by day: quiet weekends, busy weekdays, today half done.
        static func providers() -> [SampleProvider] {
            let calendar = Calendar.current
            let now = Date()
            let formatter = LocalUsageReader.localDayFormatter()
            let monthStart = LocalUsageReader.startOfMonth(now)
            let lastMonthStart = calendar.date(byAdding: .month, value: -1, to: monthStart)!
            let weekKey = formatter.string(from: LocalUsageReader.startOfWeek(now))
            func series(share: Double, cost: Double, seed: Int) -> [DailyUsage] {
                var days: [DailyUsage] = []
                var day = lastMonthStart
                var k = 0
                while day <= now {
                    let weekday = calendar.component(.weekday, from: day)
                    let weekend = weekday == 1 || weekday == 7
                    let base = weekend ? 40_000_000 + noise(k + seed) * 60_000_000 : 150_000_000 + noise(k + seed) * 190_000_000
                    let today = calendar.isDate(day, inSameDayAs: now)
                    let total = Int(base * share * (today ? 0.62 : 1))
                    days.append(SampleProvider.day(formatter.string(from: day), total: total, costPerMillion: cost))
                    day = calendar.date(byAdding: .day, value: 1, to: day)!
                    k += 1
                }
                return days
            }
            // A 5-hour block under way, two hours in: the Pokémon works along, and the forecast has a pace.
            let iso = ISO8601DateFormatter()
            func provider(_ id: String, _ name: String, _ all: [DailyUsage], perMinute: Double, cost: Double) -> SampleProvider {
                let block = BlockUsage(id: "\(id)-block", startTime: iso.string(from: now.addingTimeInterval(-2 * 3600)),
                                       endTime: iso.string(from: now.addingTimeInterval(3 * 3600)), isActive: true,
                                       totalTokens: Int(perMinute * 120), costUSD: perMinute * 120 / 1_000_000,
                                       tokensPerMinute: perMinute)
                return SampleProvider(id: id, displayName: name, days: all, block: block, costPerMillion: cost,
                                      weekKey: weekKey, monthKey: LocalUsageReader.monthKey(now),
                                      monthStartKey: formatter.string(from: monthStart))
            }
            return [provider("claude_code", "Claude Code", series(share: 0.78, cost: 0.92, seed: 0), perMinute: 210_000, cost: 0.92),
                    provider("codex", "Codex", series(share: 0.22, cost: 0.55, seed: 71), perMinute: 40_000, cost: 0.55)]
        }
    }

    // MARK: Pictures

    /// A page as the popover shows it, its natural height.
    /// `scrolled`: how far down the page's scroll goes, 0 the top, 1 the end.
    private func shoot(_ view: some View, name: String, scrolled: Double? = nil) async throws {
        let content = view.environment(\.colorScheme, .dark)
            .frame(width: PopoverMetrics.width)
            .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
        let host = NSHostingView(rootView: content)
        let window = Self.window(for: host, size: NSSize(width: PopoverMetrics.width, height: 800))
        try await Task.sleep(for: .milliseconds(wait))
        host.layoutSubtreeIfNeeded()
        let fit = max(200, host.fittingSize.height)
        window.setContentSize(NSSize(width: PopoverMetrics.width, height: fit))
        host.frame = NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: fit)
        try await Task.sleep(for: .milliseconds(800))
        host.layoutSubtreeIfNeeded()
        if let scrolled, let scroll = Self.scrollViews(in: host)
            .max(by: { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }) {
            let end = (scroll.documentView?.frame.height ?? 0) - scroll.contentView.bounds.height
            scroll.contentView.scroll(to: NSPoint(x: 0, y: max(0, end * scrolled)))
            scroll.reflectScrolledClipView(scroll.contentView)
            try await Task.sleep(for: .milliseconds(500))
            host.layoutSubtreeIfNeeded()
        }
        // Scrollers as a trackpad shows them: out of sight until one scrolls.
        for scroll in Self.views(NSScrollView.self, in: host) {
            scroll.verticalScroller?.alphaValue = 0
            scroll.horizontalScroller?.alphaValue = 0
        }
        try await Task.sleep(for: .milliseconds(100))
        try write(host, name: name)
        window.close()
    }

    private static func views<T: NSView>(_ type: T.Type, in view: NSView) -> [T] {
        ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { views(type, in: $0) }
    }

    private static func scrollViews(in view: NSView) -> [NSScrollView] { views(NSScrollView.self, in: view) }

    /// The floating pet as it stands on the desktop, and the callout its hover shows, side by side on nothing.
    private func shootPet(_ scene: Scene, name: String, frames: Bool) async throws {
        let size = CGFloat(scene.usage.floatingPetSize)
        let pet = FloatingPetView(animated: false).environment(scene.usage).environment(scene.companion)
            .frame(width: size, height: size)
        let host = NSHostingView(rootView: pet)
        let window = Self.window(for: host, size: NSSize(width: size, height: size), clear: true)
        try await Task.sleep(for: .milliseconds(wait))
        host.layoutSubtreeIfNeeded()
        try write(host, name: name)
        window.close()

        // The pet as it moves: a picture every 50 ms for four seconds, its GIF's frames among them.
        if frames {
            let moving = NSHostingView(rootView: FloatingPetView(animated: true).environment(scene.usage)
                .environment(scene.companion).frame(width: size, height: size))
            let film = Self.window(for: moving, size: NSSize(width: size, height: size), clear: true)
            let folder = "\(name)-frames"
            try FileManager.default.createDirectory(at: out.appendingPathComponent(folder), withIntermediateDirectories: true)
            try await Task.sleep(for: .milliseconds(wait))
            for index in 0..<80 {
                moving.layoutSubtreeIfNeeded()
                try write(moving, name: "\(folder)/\(String(format: "%03d", index))", quiet: true)
                try await Task.sleep(for: .milliseconds(50))
            }
            film.close()
        }

        // The hover callout, as `FloatingPetController.showHoverCallout` builds it, in the dark appearance.
        let appearance = try XCTUnwrap(NSAppearance(named: .darkAqua))
        let colors = FloatingPetController.hoverCalloutColors(for: appearance)
        let text = FloatingPetView.hoverTooltip(todayTokens: scene.usage.todayTotalTokens,
                                                limitUtilization: scene.usage.highestLimitUtilization,
                                                mode: scene.usage.limitDisplayMode, l: L(scene.companion.language))
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11)
        label.textColor = colors.text
        label.sizeToFit()
        let pad: CGFloat = 8
        let container = NSView(frame: NSRect(x: 0, y: 0, width: label.bounds.width + pad * 2,
                                             height: label.bounds.height + pad * 2))
        container.appearance = appearance
        container.wantsLayer = true
        container.layer?.backgroundColor = colors.background.cgColor
        container.layer?.cornerRadius = 8
        container.layer?.borderWidth = 0.5
        container.layer?.borderColor = colors.border.cgColor
        label.frame.origin = NSPoint(x: pad, y: pad)
        container.addSubview(label)
        let callout = Self.window(for: container, size: container.frame.size, clear: true)
        try await Task.sleep(for: .milliseconds(300))
        try write(container, name: "\(name)-callout")
        callout.close()
    }

    /// The menu bar item as `AppDelegate` sets its button up: the Pokémon's still fitted by `menuBarImage`, then its
    /// text, one line in the menu bar's font or several stacked in a smaller one (`applyMenuText`), with the limits'
    /// colors (`MenuLimitColoring`). Drawn by an `NSButton`, the class the status bar button is made of, in a window
    /// of the menu bar's height.
    private func shootMenuBar(_ scene: Scene, name: String) async throws {
        let subject = scene.companion.representativeSubject
        let sprite = await SpriteLoader.image(speciesID: subject.speciesID ?? 148, animated: false, shiny: subject.isShiny,
                                              form: subject.form)
        let image = AppDelegate.menuBarImage(from: try XCTUnwrap(sprite), up: false)
        let lines = scene.usage.menuLines
        let colors = scene.usage.menuLimitColorRuns()
        let thickness = NSStatusBar.system.thickness
        let button = NSButton(title: "", image: image, target: nil, action: nil)
        button.isBordered = false
        button.imagePosition = lines.isEmpty ? .imageOnly : .imageLeading
        button.appearance = NSAppearance(named: .darkAqua)
        if lines.count >= 2 {
            let share = thickness / CGFloat(lines.count)
            let fontSize = min(11, max(8, (share * 0.85).rounded(.down)))
            let lineHeight = min(share, (fontSize * 1.28).rounded())
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            paragraph.minimumLineHeight = lineHeight
            paragraph.maximumLineHeight = lineHeight
            let title = NSMutableAttributedString(string: lines.joined(separator: "\n"), attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .regular), .paragraphStyle: paragraph,
                .foregroundColor: NSColor.white])
            MenuLimitColoring.apply(colors, to: title)
            button.attributedTitle = title
        } else if let line = lines.first {
            let title = NSMutableAttributedString(string: " " + line, attributes: [
                .font: NSFont.menuBarFont(ofSize: 0), .foregroundColor: NSColor.white])
            MenuLimitColoring.apply(colors, to: title)
            button.attributedTitle = title
        }
        button.sizeToFit()
        let size = NSSize(width: ceil(button.frame.width) + 8, height: thickness)
        let bar = NSView(frame: NSRect(origin: .zero, size: size))
        button.frame = NSRect(x: 4, y: 0, width: size.width - 8, height: thickness)
        bar.addSubview(button)
        let window = Self.window(for: bar, size: size, clear: true)
        try await Task.sleep(for: .milliseconds(300))
        // The stacked lines, centered on the bar as `applyMenuText` measures them.
        if lines.count >= 2, let cell = button.cell as? NSButtonCell, let title = button.attributedTitle.mutableCopy() as? NSMutableAttributedString {
            let box = cell.titleRect(forBounds: button.bounds)
            title.addAttribute(.baselineOffset, value: box.midY - button.bounds.midY, range: NSRange(location: 0, length: title.length))
            button.attributedTitle = title
            try await Task.sleep(for: .milliseconds(100))
        }
        try write(bar, name: name)
        window.close()
    }

    private static func window(for view: NSView, size: NSSize, clear: Bool = false) -> NSWindow {
        view.frame = NSRect(origin: .zero, size: size)
        let window = ShotWindow(contentRect: NSRect(x: -10000, y: -10000, width: size.width, height: size.height),
                                styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        if clear {
            window.isOpaque = false
            window.backgroundColor = .clear
        }
        window.contentView = view
        window.orderFront(nil)
        return window
    }

    private func write(_ view: NSView, name: String, quiet: Bool = false) throws {
        let bounds = view.bounds
        let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 2),
            pixelsHigh: Int(bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = bounds.size
        view.cacheDisplay(in: bounds, to: bitmap)
        let url = out.appendingPathComponent("\(name).png")
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: url)
        if !quiet { print("README>> \(url.lastPathComponent) \(Int(bounds.width))x\(Int(bounds.height))") }
    }
}

/// The main bundle's version, as the app's own Info.plist gives it, while the pictures are made.
private enum ReadmeVersion {
    nonisolated(unsafe) static var value = "?"
    static func swap() {
        guard let original = class_getInstanceMethod(Bundle.self, #selector(Bundle.object(forInfoDictionaryKey:))),
              let replacement = class_getInstanceMethod(Bundle.self, #selector(Bundle.readmeObject(forInfoDictionaryKey:)))
        else { return }
        method_exchangeImplementations(original, replacement)
    }
}

extension Bundle {
    @objc fileprivate func readmeObject(forInfoDictionaryKey key: String) -> Any? {
        if self == Bundle.main, key == "CFBundleShortVersionString" { return ReadmeVersion.value }
        return readmeObject(forInfoDictionaryKey: key)   // the original, swapped
    }
}

/// A window AppKit takes for the active one, so its controls draw in their active colors (a test process is never the
/// active app, and AppKit then draws progress bars and pickers grey).
private final class ShotWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    @objc func _hasActiveAppearance() -> Bool { true }
    @objc func _hasActiveAppearanceIgnoringKeyFocus() -> Bool { true }
    @objc func _hasKeyAppearance() -> Bool { true }
    @objc func _hasMainAppearance() -> Bool { true }
}

/// One tool's usage, this month and last, day by day; today's total can climb while a film runs.
private final class SampleProvider: UsageProvider, @unchecked Sendable {
    let id: String
    let displayName: String
    let reportsCost = true
    private var days: [DailyUsage]
    private let block: BlockUsage
    private let costPerMillion: Double
    private let weekKey: String, monthKey: String, monthStartKey: String

    init(id: String, displayName: String, days: [DailyUsage], block: BlockUsage, costPerMillion: Double,
         weekKey: String, monthKey: String, monthStartKey: String) {
        self.id = id
        self.displayName = displayName
        self.days = days
        self.block = block
        self.costPerMillion = costPerMillion
        self.weekKey = weekKey
        self.monthKey = monthKey
        self.monthStartKey = monthStartKey
    }

    var todayTokens: Int { days.last?.totalTokens ?? 0 }

    /// Today's total, split as the other days are.
    func setToday(_ total: Int) {
        guard let last = days.last else { return }
        days[days.count - 1] = Self.day(last.date, total: total, costPerMillion: costPerMillion)
    }

    static func day(_ date: String, total: Int, costPerMillion: Double) -> DailyUsage {
        let cacheRead = Int(Double(total) * 0.905), cacheWrite = Int(Double(total) * 0.058)
        let input = Int(Double(total) * 0.021), output = total - cacheRead - cacheWrite - input
        return DailyUsage(date: date, inputTokens: input, outputTokens: output, cacheCreationTokens: cacheWrite,
                          cacheReadTokens: cacheRead, totalTokens: total, totalCost: Double(total) / 1_000_000 * costPerMillion)
    }

    func fetchDaily() async throws -> DailyUsage? { days.last }
    func fetchEnrichment() async -> ProviderEnrichment {
        let month = days.filter { $0.date >= monthStartKey }
        var enrichment = ProviderEnrichment(blocksOK: true,
            weekTotal: PeriodUsage(period: weekKey, daily: days.filter { $0.date >= weekKey }),
            monthTotal: PeriodUsage(period: monthKey, daily: month), monthDaily: month, periodsOK: true)
        enrichment.activeBlock = block
        enrichment.lastUsage = Date().addingTimeInterval(-40)
        return enrichment
    }
}

/// A Max plan's limits, mid-week: the session at 42%, the week at 63% unless a film moves them.
private final class SampleClaudeLimits: ClaudeLimitsProviding, @unchecked Sendable {
    var fiveHour: Double
    var week: Double
    init(fiveHour: Double = 42, week: Double = 63) {
        self.fiveHour = fiveHour
        self.week = week
    }
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus {
        let iso = ISO8601DateFormatter()
        let session = iso.string(from: Date().addingTimeInterval(2.4 * 3600))
        let reset = iso.string(from: Date().addingTimeInterval(3.2 * 86_400))
        let json = "{\"five_hour\":{\"utilization\":\(fiveHour),\"resets_at\":\"\(session)\"},"
            + "\"seven_day\":{\"utilization\":\(week),\"resets_at\":\"\(reset)\"}}"
        var status = try JSONDecoder().decode(LimitStatus.self, from: Data(json.utf8))
        status.rateLimitTier = "default_claude_max_5x"
        status.subscriptionType = "max"
        return status
    }
    func sessionKeyChanged() {}
}
private struct NoCodexLimits: CodexLimitsProviding { func fetch() async throws -> CodexRateLimitStatus? { nil } }
private struct NoAntigravityLimits: AntigravityLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct NoCursorLimits: CursorLimitsProviding { func fetch() async throws -> CursorRateLimitStatus? { nil } }
private struct NoIncidents: ProviderStatusProviding { func fetch() async -> [String: ProviderStatus] { [:] } }
