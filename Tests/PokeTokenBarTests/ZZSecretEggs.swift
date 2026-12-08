import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import PokeTokenBar

/// Three proposals for the Secret Egg, one for every secret boss (the owner, 2026-11-10), rendered beside the
/// Legendary, Dark and Dragon eggs (PTB_SHOT_DIR). Never committed: the chosen one moves into `EggDesigns`.
@MainActor
final class ZZSecretEggsTests: XCTestCase {
    typealias C = EggColor

    static func front(_ p: EggSurfacePoint) -> (Double, Double) { (p.angle * EggProfile.radius(p.y), p.y) }

    // MARK: A · Veiled: a night shell, a silver question mark that breathes, a mist rising around it

    /// Whether a front point is on the question mark: its hook, its stem, its dot.
    static func onQuestion(_ a: Double, _ y: Double) -> Bool {
        let dx = a, dy = y - 0.28
        let r = (dx * dx + dy * dy).squareRoot(), theta = atan2(dy, dx)
        if r > 0.15, r < 0.24, theta > -1.45 || theta < -2.6 { return true }
        if abs(a - 0.02) < 0.045, y > -0.14, y < 0.12 { return true }
        let ddx = a - 0.02, ddy = y + 0.3
        return ddx * ddx + ddy * ddy < 0.055 * 0.055
    }

    static var veiled: EggDesign {
        let night = C(0.13, 0.11, 0.2), deep = C(0.24, 0.17, 0.36)
        var surface = EggSurface(albedo: { p in
            let (a, y) = front(p)
            if onQuestion(a, y) { return C(0.82, 0.84, 0.92) }
            let star = EggLight.noise(p.angle * 13 + 3, p.y * 13) > 0.92
            if star { return C(0.62, 0.6, 0.78) }
            return night.mixed(with: deep, max(0, min(1, (p.y + 1) * 0.35)))
        }, gloss: 0.55, shininess: 70)
        surface.emission = { p in
            let (a, y) = front(p)
            guard onQuestion(a, y) else { return nil }
            let breath = 0.5 + 0.5 * sin(p.phase * 2)
            return C(0.78, 0.8, 0.95).mixed(with: .white, breath * 0.6)
        }
        return EggDesign(surface: surface, back: { canvas, f in
            for i in 0..<7 {
                let t = (f.t + Double(i) / 7).truncatingRemainder(dividingBy: 1)
                let a = Double(i) * 0.9 + t * 1.5
                let x = f.cx + cos(a) * 21, y = 56 - t * 34
                canvas.ball(x, y, 3.6 - t * 2.2, C(0.5, 0.4, 0.7).mixed(with: C(0.16, 0.13, 0.24), t * 0.7), gloss: 0)
            }
        }, outline: C(0.06, 0.05, 0.1), glow: { canvas, f in
            for (i, (ex, ey)) in [(-0.78, 0.55), (0.8, 0.1), (-0.6, -0.55), (0.62, -0.7)].enumerated() {
                let on = (f.t * 4 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1) < 0.5
                guard on else { continue }
                let (x, y) = f.pixel(ex * 1.25, ey)
                canvas.sparkle(x, y, 2, C(0.8, 0.82, 1))
            }
        })
    }

    // MARK: B · Sealed: old stone, a band of glyphs lighting one after the other, a seal at the front

    static var sealed: EggDesign {
        let stone = C(0.5, 0.49, 0.47), dark = C(0.33, 0.32, 0.31), cyan = C(0.35, 0.95, 0.95)
        func glyph(_ p: EggSurfacePoint) -> Int? {
            guard abs(p.y + 0.06) < 0.16 else { return nil }
            let u = (p.angle + .pi) / (2 * .pi) * 12, v = (p.y + 0.22) / 0.32 * 5
            let cell = Int(u.rounded(.down)), fu = u - u.rounded(.down), row = Int(v.rounded(.down))
            let column = Int((fu * 4).rounded(.down))
            let on = EggDesigns.hash(cell, row, column, seed: 77) > 0.42 && fu > 0.14 && fu < 0.86
            return on ? cell : nil
        }
        /// The lock: a gold plate, a black keyhole in it.
        func lock(_ a: Double, _ y: Double) -> C? {
            let dx = a, dy = y - 0.45
            guard abs(dx) < 0.17, abs(dy) < 0.15 else { return nil }
            let hole = (dx * dx + (dy - 0.04) * (dy - 0.04) < 0.045 * 0.045) || (abs(dx) < 0.022 && dy < 0.04 && dy > -0.09)
            if hole { return C(0.06, 0.05, 0.05) }
            return abs(dx) > 0.14 || abs(dy) > 0.12 ? C(0.62, 0.48, 0.18) : C(0.92, 0.76, 0.34)
        }
        var surface = EggSurface(albedo: { p in
            let (a, y) = front(p)
            if let plate = lock(a, y) { return plate }
            if glyph(p) != nil { return C(0.18, 0.42, 0.44) }
            let crack = abs(EggLight.noise(p.angle * 3 + 7, p.y * 3) - 0.5) < 0.018
            if crack { return dark.mixed(with: .black, 0.3) }
            return stone.mixed(with: dark, EggLight.noise(p.angle * 9, p.y * 9) * 0.6)
        }, gloss: 0.15, shininess: 20)
        surface.emission = { p in
            guard let cell = glyph(p) else { return nil }
            // A light runs around the band: each glyph lights up as it passes, the others glow dimly.
            let wave = (Double(cell) / 12 - p.phase / (2 * .pi) + 2).truncatingRemainder(dividingBy: 1)
            return wave < 0.35 ? cyan.mixed(with: .white, 0.4 * (1 - wave / 0.35)) : C(0.16, 0.5, 0.52)
        }
        return EggDesign(surface: surface, outline: C(0.16, 0.15, 0.15))
    }

    // MARK: C · Eclipse: a black egg over a hidden sun, its corona turning behind, a thin rim of light

    static var eclipse: EggDesign {
        let black = C(0.06, 0.05, 0.09), rim = C(1, 0.86, 0.5)
        var surface = EggSurface(albedo: { p in
            let star = EggLight.noise(p.angle * 16 + 11, p.y * 16) > 0.94
            return star ? C(0.4, 0.36, 0.5) : black
        }, gloss: 0.35, shininess: 50)
        surface.emission = { p in
            // Light only on the edge, as the hidden sun shows round the moon.
            let edge = 1 - p.normal.z
            return edge > 0.8 ? rim.mixed(with: .white, (edge - 0.8) * 2) : nil
        }
        // The sun's corona round the egg's own shape, a little wider: points of the egg's edge pushed out.
        func halo(_ f: EggFrame, out: Double) -> [(Double, Double)] {
            (0..<48).map { i in
                let y = -0.98 + 1.96 * Double(i) / 47
                let (x, py) = f.pixel(EggProfile.radius(y) + out, y)
                return (x, py)
            } + (0..<48).reversed().map { i in
                let y = -0.98 + 1.96 * Double(i) / 47
                let (x, py) = f.pixel(-EggProfile.radius(y) - out, y)
                return (x, py)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            canvas.polygon(halo(f, out: 0.16), C(0.95, 0.55, 0.12), shade: false)
            canvas.polygon(halo(f, out: 0.08), C(1, 0.86, 0.5), shade: false)
        }, outline: C(0.03, 0.02, 0.05), glow: { canvas, f in
            // The corona's rays, turning slowly, drawn after the outline: light has no border.
            let (cx, cy) = f.pixel(0, 0)
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi + f.t * 2 * .pi / 7
                let (rx, ry) = (f.radius(0) + 4, 24.0 + 4)
                let long = i.isMultiple(of: 2) ? 5.0 : 3.0
                canvas.line(cx + cos(a) * rx, cy + sin(a) * ry, cx + cos(a) * (rx + long), cy + sin(a) * (ry + long),
                            width: 1, C(1, 0.82, 0.45))
            }
            for (i, (ex, ey)) in [(-0.95, 0.8), (0.95, -0.5), (0.25, 1.2)].enumerated() {
                let on = (f.t * 3 + Double(i) / 3).truncatingRemainder(dividingBy: 1) < 0.4
                guard on else { continue }
                let (x, y) = f.pixel(ex, ey)
                canvas.sparkle(x, y, 2, .white)
            }
        })
    }

    // MARK: Render

    private func strip(_ designs: [EggDesign], name: String, scale: Int = 4) throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let cell = EggDesigns.pixels * scale
        let url = URL(fileURLWithPath: out).appendingPathComponent("\(name).gif")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString,
                                                                 EggRenderer.frameCount, nil))
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        var first: CGImage?
        for frame in 0..<EggRenderer.frameCount {
            let ctx = try XCTUnwrap(CGContext(data: nil, width: cell * designs.count, height: cell, bitsPerComponent: 8,
                                              bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: cell * designs.count, height: cell))
            ctx.interpolationQuality = .none
            for (i, design) in designs.enumerated() {
                let image = try XCTUnwrap(EggDesigns.render(design, phase: 2 * .pi * Double(frame) / Double(EggRenderer.frameCount)))
                ctx.draw(image, in: CGRect(x: i * cell, y: 0, width: cell, height: cell))
            }
            let image = try XCTUnwrap(ctx.makeImage())
            if frame == 3 { first = image }
            CGImageDestinationAddImage(dest, image,
                                       [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: EggRenderer.frameDelay]] as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        let png = try XCTUnwrap(CGImageDestinationCreateWithURL(URL(fileURLWithPath: out).appendingPathComponent("\(name).png") as CFURL,
                                                                UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(png, try XCTUnwrap(first), nil)
        XCTAssertTrue(CGImageDestinationFinalize(png))
    }

    func testSecretEggs() throws {
        try strip([Self.veiled, Self.sealed, Self.eclipse], name: "secret-props")
        try strip([EggDesigns.legendary, EggDesigns.design(for: .dark), EggDesigns.design(for: .dragon),
                   try XCTUnwrap(LegendEggArt.design(487))], name: "secret-refs", scale: 3)
    }
}
