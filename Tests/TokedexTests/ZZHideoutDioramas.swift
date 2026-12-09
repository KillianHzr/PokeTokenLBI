import AppKit
import XCTest
@testable import Tokedex

/// Not committed: the five hideouts' dioramas, side by side at four times their size, with Power Plant for scale.
@MainActor
final class ZZHideoutDioramas: XCTestCase {
    func testStrip() throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let images = VillainTeam.allCases.compactMap(DungeonSprites.hideoutImage) + [DungeonSprites.image(.powerPlant)].compactMap { $0 }
        let cell = 64 * 4
        let ctx = try XCTUnwrap(CGContext(data: nil, width: cell * images.count, height: cell, bitsPerComponent: 8, bytesPerRow: 0,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: cell * images.count, height: cell))
        ctx.interpolationQuality = .none
        for (i, image) in images.enumerated() { ctx.draw(image, in: CGRect(x: i * cell, y: 0, width: cell, height: cell)) }
        let rep = NSBitmapImageRep(cgImage: try XCTUnwrap(ctx.makeImage()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: out + "/hideouts.png"))
    }
}
