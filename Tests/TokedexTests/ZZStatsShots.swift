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
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus { throw LimitsError.keychainInteractionNotAllowed }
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
        let frames = (animated ? [0, 3] : [0]).map { lift in draw { pokemon(id, colors: colors, shiny: shiny, lift: CGFloat(lift)) } }
        return animated ? gif(frames) : png(frames[0])
    }

    /// A CGContext rather than `NSImage.lockFocus`: URLSession calls `startLoading` off the main thread.
    private static func draw(_ body: () -> Void) -> CGImage {
        let context = CGContext(data: nil, width: 96, height: 96, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        body()
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()!
    }

    private static func pokemon(_ id: Int, colors: [NSColor], shiny: Bool, lift: CGFloat) {
        let main = colors.first ?? .systemGray
        let body = NSBezierPath(roundedRect: NSRect(x: 18, y: 12 + lift, width: 60, height: 62), xRadius: 26, yRadius: 26)
        main.setFill(); body.fill()
        if colors.count > 1 {
            colors[1].setFill()
            NSBezierPath(ovalIn: NSRect(x: 32, y: 16 + lift, width: 32, height: 24)).fill()
        }
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: 34, y: 54 + lift, width: 8, height: 9)).fill()
        NSBezierPath(ovalIn: NSRect(x: 54, y: 54 + lift, width: 8, height: 9)).fill()
        if shiny {
            NSColor(calibratedRed: 1, green: 0.82, blue: 0.2, alpha: 1).setStroke()
            body.lineWidth = 4; body.stroke()
            star(at: NSPoint(x: 80, y: 80))
        }
        let text = "#\(id)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: NSColor.white]
        let size = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: 48 - size.width / 2, y: 34 + lift), withAttributes: attrs)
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


/// Temporary harness (never committed): the Stats page with a sample history, two tools and placeholder sprites.
/// Run with CFFIXED_USER_HOME at an empty folder so the app's own sprite cache is not read.
@MainActor
final class ZZStatsShotsTests: XCTestCase {
    static func scrollViews(in view: NSView) -> [NSScrollView] {
        (view as? NSScrollView).map { [$0] } ?? [] + view.subviews.flatMap { scrollViews(in: $0) }
    }

    private func noise(_ i: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: i &* 2_654_435_761 &+ 97)
        x ^= x >> 13; x = x &* 0x5bd1e995; x ^= x >> 15
        return Double(x % 1000) / 1000
    }

    /// Tokens of one day: weekdays busy, weekends light, Tuesdays the busiest, some days off.
    private func tokens(_ date: Date, _ i: Int) -> Int {
        let weekday = Calendar.current.component(.weekday, from: date)
        let base: Double = [1: 6, 2: 48, 3: 66, 4: 52, 5: 50, 6: 38, 7: 9][weekday] ?? 30
        if noise(i) < 0.08 { return 0 }
        return Int(base * (0.55 + noise(i + 7) * 0.9) * 1_000_000)
    }

    func testRenderStats() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let tag = ProcessInfo.processInfo.environment["PTB_SHOT_TAG"] ?? "after"
        URLProtocol.registerClass(PlaceholderSprites.self)
        defer { URLProtocol.unregisterClass(PlaceholderSprites.self) }
        let formatter = LocalUsageReader.localDayFormatter()
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        let monthStart = LocalUsageReader.startOfMonth(now)
        let historyStart = calendar.date(byAdding: .day, value: -270, to: today)!

        let suite = "ZZStatsShots-\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        var ledger: [String: Int] = [:]
        var costs: [String: Double] = [:]
        var cursor = historyStart
        var i = 0
        while cursor < monthStart {
            let t = tokens(cursor, i)
            if t > 0 {
                ledger[formatter.string(from: cursor)] = t
                costs[formatter.string(from: cursor)] = Double(t) / 1_000_000 * 0.92
            }
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
            i += 1
        }
        defaults.set(ledger, forKey: UsageLedger.defaultsKey)
        defaults.set(formatter.string(from: historyStart), forKey: UsageLedger.coverageKey)
        #if AFTER
        if ProcessInfo.processInfo.environment["PTB_NO_COSTS"] == nil { defaults.set(costs, forKey: CostLedger.defaultsKey) }
        #endif

        func series(share: Double, offset: Int) -> [DailyUsage] {
            var days: [DailyUsage] = []
            var day = monthStart
            var k = 0
            while day <= today {
                let total = Int(Double(tokens(day, 1000 + k)) * (day == today ? 0.45 : 1) * share
                                * (offset == 0 ? 1 : 0.7 + noise(k + offset) * 0.6))
                let cacheRead = Int(Double(total) * 0.905), cacheWrite = Int(Double(total) * 0.062)
                let input = Int(Double(total) * 0.024), output = total - cacheRead - cacheWrite - input
                let cost = Double(total) / 1_000_000 * (offset == 0 ? 0.95 : 0.6)
                #if AFTER
                let shares: [(String, Double)] = offset == 0 ? [("claude-opus-5-5", 0.7), ("claude-sonnet-5-5", 0.3)]
                                                             : [("gpt-6.1-sol", 1)]
                let models = Dictionary(uniqueKeysWithValues: shares.map { model, part in
                    (model, ModelUsage(input: Int(Double(input) * part), output: Int(Double(output) * part),
                                       cacheWrite: Int(Double(cacheWrite) * part), cacheRead: Int(Double(cacheRead) * part),
                                       cost: cost * part))
                })
                days.append(DailyUsage(date: formatter.string(from: day), inputTokens: input, outputTokens: output,
                                       cacheCreationTokens: cacheWrite, cacheReadTokens: cacheRead, totalTokens: total,
                                       totalCost: cost, modelUsage: models))
                #else
                days.append(DailyUsage(date: formatter.string(from: day), inputTokens: input, outputTokens: output,
                                       cacheCreationTokens: cacheWrite, cacheReadTokens: cacheRead, totalTokens: total,
                                       totalCost: cost))
                #endif
                day = calendar.date(byAdding: .day, value: 1, to: day)!
                k += 1
            }
            return days
        }
        let weekKey = formatter.string(from: LocalUsageReader.startOfWeek(now))
        func provider(_ id: String, _ name: String, _ days: [DailyUsage]) -> ZZProvider {
            ZZProvider(id: id, displayName: name, today: days.last!,
                enrichment: ProviderEnrichment(blocksOK: true,
                    weekTotal: PeriodUsage(period: weekKey, daily: days.filter { $0.date >= weekKey }),
                    monthTotal: PeriodUsage(period: LocalUsageReader.monthKey(now), daily: days),
                    monthDaily: days, periodsOK: true))
        }
        let providers: [any UsageProvider] = ProcessInfo.processInfo.environment["PTB_ONE_TOOL"] != nil
            ? [provider("claude_code", "Claude Code", series(share: 1, offset: 0))]
            : [provider("claude_code", "Claude Code", series(share: 0.8, offset: 0)),
               provider("codex", "Codex", series(share: 0.25, offset: 31))]

        var state = CompanionState()
        state.language = ProcessInfo.processInfo.environment["PTB_LANG"].flatMap(AppLanguage.init(rawValue:)) ?? .fr
        state.installBaselineSet = true
        state.lastDate = LocalUsageReader.todayKey()
        state.usedSinceInstall = 9_870_000_000
        #if AFTER
        state.claimedEventEggs = Set(EventEgg.allCases.flatMap { [$0.key(year: 2026), $0.key(year: 2027)] })
        #endif
        let ids: [Int] = [1, 4, 7, 25, 133, 147, 152, 155, 158, 246, 249, 252, 255, 258, 280, 304, 371, 374, 387, 390,
                          393, 443, 447, 495, 498, 501, 570, 607, 610, 633, 650, 653, 656, 704]
        let rares: Set<Int> = [147, 246, 371, 374, 443, 633, 704]
        var dex: [DexEntry] = []
        for (k, id) in ids.enumerated() {
            let rarity: Rarity = id == 249 ? .legendary : (rares.contains(id) ? .rare : .common)
            let caught: Date = today.addingTimeInterval(-Double(k) * 86_400 * 7.3 + 3600 * 15)
            dex.append(DexEntry(baseID: id, finalID: id, chainOrder: [id], rarity: rarity, caughtAt: caught,
                                isShiny: k % 9 == 4))
        }
        state.dex = dex
        state.active = MonState(baseID: 4, pathIDs: [4, 5], plannedPathIDs: [4, 5, 6], stageIndex: 1,
                                usedAtStage: 60_000_000, rarity: .common, totalForms: 3, nature: .brave)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(suite).json")
        try JSONEncoder().encode(state).write(to: file)
        let companion = CompanionStore(provider: PokeAPIClient.shared, fileURL: file, defaults: defaults)
        defaults.set(Array(Changelog.days.flatMap(\.entries).map(\.id)), forKey: "changelogSeenIDs")
        defaults.set("2099-01-01", forKey: "changelogSeen")
        let usage = UsageStore(providers: providers, claudeLimitsProvider: ZZClaude(), discoverClaudeConfigDirs: { [] },
            readDefaultIdentity: { nil }, claudeUsageEntries: { _ in [] }, codexLimitsProvider: ZZCodex(),
            antigravityLimitsProvider: ZZAntigravity(), cursorLimitsProvider: ZZCursor(), statusProvider: ZZStatus(),
            autoRefresh: false, defaults: defaults)
        await usage.refresh(scheduleEmptyRetry: false)
        let nav = PopoverNavigation()
        nav.showingRecap = true
        let light = ProcessInfo.processInfo.environment["PTB_LIGHT"] != nil
        let height = 640.0
        let host = NSHostingView(rootView: PopoverView().environment(usage).environment(companion)
            .environment(UpdateChecker(defaults: defaults)).environment(nav)
            .environment(\.colorScheme, light ? .light : .dark)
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
        if let raw = ProcessInfo.processInfo.environment["PTB_SCOPE"], let index = Int(raw) {
            func controls(_ view: NSView) -> [NSSegmentedControl] {
                ((view as? NSSegmentedControl).map { [$0] } ?? []) + view.subviews.flatMap(controls)
            }
            if let control = controls(host).first {
                control.selectedSegment = index
                _ = control.sendAction(control.action, to: control.target)
            }
            try await Task.sleep(for: .milliseconds(1500))
            host.layoutSubtreeIfNeeded()
        }
        #if AFTER
        // The card's "By tool | By model" picker: the segmented control whose second segment reads "By model".
        if ProcessInfo.processInfo.environment["PTB_SPLIT"] != nil {
            func controls(_ view: NSView) -> [NSSegmentedControl] {
                ((view as? NSSegmentedControl).map { [$0] } ?? []) + view.subviews.flatMap(controls)
            }
            if let control = controls(host).first(where: { $0.segmentCount == 2 && $0.label(forSegment: 1) == L(state.language).statsByModel }) {
                control.selectedSegment = 1
                _ = control.sendAction(control.action, to: control.target)
            }
            try await Task.sleep(for: .milliseconds(1500))
            host.layoutSubtreeIfNeeded()
        }
        #endif
        let scroll = Self.scrollViews(in: host).max { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }
        let documentHeight = scroll?.documentView?.frame.height ?? 0
        let visible = scroll?.contentView.bounds.height ?? 0
        var offsets: [Double] = [0]
        while let last = offsets.last, last + visible < documentHeight { offsets.append(min(last + visible - 40, documentHeight - visible)) }
        for (index, offset) in offsets.enumerated() {
            if let scroll {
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
                .write(to: URL(fileURLWithPath: out).appendingPathComponent("stats-\(tag)-\(index + 1).png"))
        }
        window.close()
    }
}
