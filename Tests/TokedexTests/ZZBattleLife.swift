import AppKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import Tokedex

/// Not committed: the arena around one hit, frame by frame, as a GIF (the leap and the red knock-back).
@MainActor
final class ZZBattleLife: XCTestCase {
    func testGIF() async throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        guard SpriteStore.shared.directory.path.contains("/fakehome") else { XCTFail("CFFIXED_USER_HOME"); return }
        var s = CompanionState()
        s.language = .fr
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("zzlife-\(UUID()).json")
        try JSONEncoder().encode(s).write(to: file)
        let store = CompanionStore(provider: PokeAPIClient.shared, fileURL: file)
        let ours = try XCTUnwrap(BattlerSpec.make(id: "a", speciesID: 248, level: 100))
        let foe = try XCTUnwrap(BattlerSpec.make(id: "b", speciesID: 94, level: 100, hpFactor: 3))
        let setup = BattleSetup(sides: [BattleSideSpec(battlers: [ours], active: 1), BattleSideSpec(battlers: [foe], active: 1)], seed: 4)
        let outcome = BattleEngine.run(setup)
        let hits = outcome.events.compactMap { e -> Int? in if case .hit = e.event { return e.time } else { return nil } }
        let first = try XCTUnwrap(hits.first), second = hits.dropFirst().first ?? first
        var images: [CGImage] = []
        let width: CGFloat = 332, height: CGFloat = 236
        var times: [Int] = Array(stride(from: first - 40, through: first + 260, by: 20))
        times += Array(stride(from: second - 40, through: second + 260, by: 20))
        for t in times {
            let frame = BattleFrame.at(t, setup: outcome.setup, events: outcome.events)
            let view = BattleArena(store: store, frame: frame, setup: outcome.setup, elapsed: t)
                .frame(width: width, height: height).environment(\.colorScheme, .dark)
                .background(Color(nsColor: NSColor(calibratedWhite: 0.13, alpha: 1)))
            if images.isEmpty {
                // Once on screen, so the sprites reach the cache before the frames are drawn.
                let host = NSHostingView(rootView: view)
                host.frame = NSRect(x: 0, y: 0, width: width, height: height)
                let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: width, height: height), styleMask: .borderless,
                                      backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.contentView = host
                window.orderFront(nil)
                try await Task.sleep(for: .milliseconds(3000))
                window.close()
            }
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image: CGImage = try XCTUnwrap(renderer.cgImage)
            images.append(image)
        }
        let url = URL(fileURLWithPath: out + "/battle-life.gif")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, images.count, nil))
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        // 20 battle ms a frame at the replay's half speed: 40 ms on screen.
        for image in images {
            CGImageDestinationAddImage(dest, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.04]] as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }
}
