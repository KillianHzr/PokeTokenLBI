import AppKit
import XCTest
@testable import Tokedex

/// The fusion sprite of a head and a body is the body's cell in the head's sheet, downloaded once.
final class FusionSpriteTests: XCTestCase {
    /// A sheet whose only opaque cell is the body's, painted orange.
    private func sheet(body: Int) -> Data {
        let size = FusionSpriteStore.cell, columns = FusionSpriteStore.columns
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size * columns, pixelsHigh: size * 26,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        // Pixel coordinates run from the top-left, as the sheet's rows do.
        let x0 = (body % columns) * size, y0 = (body / columns) * size
        for x in x0..<(x0 + size) { for y in y0..<(y0 + size) { rep.setColor(NSColor(deviceRed: 1, green: 0.5, blue: 0, alpha: 1), atX: x, y: y) } }
        return rep.representation(using: .png, properties: [:])!
    }

    private final class Counter: @unchecked Sendable { var calls: [URL] = [] }

    func testTheBodysCellOfTheHeadsSheetIsTheSprite() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fusion-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let counter = Counter()
        let data = sheet(body: 2)
        let store = FusionSpriteStore(directory: dir) { url in counter.calls.append(url); return data }
        let first = await store.data(FusionKey(head: 4, body: 2), shiny: false)
        let png = try XCTUnwrap(first)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: png))
        XCTAssertEqual(rep.pixelsWide, 96)
        let color = try XCTUnwrap(rep.colorAt(x: 48, y: 48)?.usingColorSpace(.deviceRGB))
        XCTAssertGreaterThan(color.redComponent, 0.9, "the orange cell, not an empty one")
        XCTAssertEqual(counter.calls.map(\.lastPathComponent), ["4.png"])

        let blank = await store.data(FusionKey(head: 4, body: 3), shiny: false)
        let empty = try XCTUnwrap(blank)
        XCTAssertEqual(NSBitmapImageRep(data: empty)?.colorAt(x: 48, y: 48)?.alphaComponent ?? 0, 0, accuracy: 0.01)
        XCTAssertEqual(counter.calls.count, 1, "one download per head")

        let again = FusionSpriteStore(directory: dir) { url in counter.calls.append(url); return Data() }
        let cached = await again.data(FusionKey(head: 4, body: 2), shiny: false)
        XCTAssertNotNil(cached)
        XCTAssertEqual(counter.calls.count, 1, "the sheet stays in the cache")
    }

    func testAShinyFusionHasItsColoursTurned() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("fusion-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let data = sheet(body: 2)
        let store = FusionSpriteStore(directory: dir) { _ in data }
        let turned = await store.data(FusionKey(head: 4, body: 2), shiny: true)
        let shiny = try XCTUnwrap(turned)
        let color = try XCTUnwrap(NSBitmapImageRep(data: shiny)?.colorAt(x: 48, y: 48)?.usingColorSpace(.deviceRGB))
        // Charmander's and Ivysaur's hand-set offsets add up to -45 degrees: orange (30) turns to a pinkish red (345).
        XCTAssertLessThan(color.greenComponent, 0.3, "orange had 0.5")
        XCTAssertGreaterThan(color.blueComponent, 0.1, "orange had none")
        XCTAssertEqual(FusionSpriteStore.shinyHueOffset(head: 1, body: 4),
                       (FusionData.shinyHueOffsets[1] ?? 0) + (FusionData.shinyHueOffsets[4] ?? 0))
    }

    func testFusionNumbersFollowInfiniteFusions() {
        XCTAssertEqual(FusionKey(head: 1, body: 25).headNumber, 1)
        XCTAssertEqual(FusionKey(head: 252, body: 1).headNumber, 276, "past Gen 2, Infinite Fusion numbers its own way: Treecko is 276")
        XCTAssertEqual(FusionCatalog.number(speciesID: 741, form: PokemonForm("pom-pom")), 431)
        XCTAssertEqual(FusionCatalog.number(speciesID: 741, form: nil), 430)
        XCTAssertEqual(FusionCatalog.number(speciesID: 800, form: PokemonForm("ultra")), 470)
        XCTAssertNil(FusionCatalog.number(speciesID: 906, form: nil), "Sprigatito is not in Infinite Fusion")
    }
}
