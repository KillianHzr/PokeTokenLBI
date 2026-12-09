import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import Tokedex

/// Three proposals for the Dragon egg, rendered beside the current one and the bosses' eggs (PTB_SHOT_DIR). Never
/// committed: the chosen one moves into `EggDesigns`.
@MainActor
final class ZZDragonEggsTests: XCTestCase {
    typealias C = EggColor
    static func rgb(_ hex: Int) -> C {
        C(Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
    }

    // MARK: Tools

    /// A point around the egg (angle 0 facing the viewer, turning with it), `out` egg units off its surface, seen a
    /// little from above; whether it is on the near side.
    static func around(_ f: EggFrame, _ angle: Double, _ y: Double, out: Double) -> (x: Double, y: Double, near: Bool) {
        let a = angle - f.yaw
        let r = EggProfile.radius(max(-0.97, min(0.97, y))) + out
        let ex = r * sin(a), ez = r * cos(a)
        let (px, py) = f.pixel(ex, y - ez * 0.14)
        return (px, py, ez > 0)
    }

    static func tube(_ canvas: inout EggCanvas, _ points: [(Double, Double, Double)], _ body: C, edge: C) {
        for (x, y, r) in points { canvas.ball(x, y, r + 0.9, edge, gloss: 0) }
        for (x, y, r) in points { canvas.ball(x, y, r, body, gloss: 0.3) }
    }

    static func frac(_ x: Double) -> Double { x - x.rounded(.down) }

    /// Overlapping scales hanging like roof tiles, in front coordinates: how far inside its scale a point is (0 at the
    /// scale's centre, 1 on its edge) and whether it sits on the darker rim.
    static func scale(_ a: Double, _ y: Double, rowH: Double, colW: Double) -> (inside: Double, rim: Bool) {
        let row = ((y + 1.2) / rowH).rounded(.down)
        let fy = (y + 1.2) / rowH - row
        let shift = row.truncatingRemainder(dividingBy: 2) == 0 ? 0.0 : 0.5
        let fx = frac(a / colW + shift) - 0.5
        // A round scale hanging from the top of its cell.
        let d = (fx * fx * 1.1 + (1 - fy) * (1 - fy) * 0.55).squareRoot() / 0.62
        return (min(1, d), d > 0.82)
    }

    // MARK: A, scales and wings

    static let indigo = rgb(0x2C2378), violet = rgb(0x6A57E0), lilac = rgb(0xA99BFF), cream = rgb(0xF6E3B4),
               creamD = rgb(0xCDA864), gold = rgb(0xF3CB64), goldD = rgb(0xB0812A)

    static var scalesAndWings: EggDesign {
        var surface = EggSurface(albedo: { p in
            let (a, y) = EggDesigns.front(p)
            // The belly's plates down the front.
            let half = 0.28 - max(0, y - 0.3) * 0.5
            if abs(a) < half, y < 0.66, y > -0.9 {
                let band = frac((y + 1) / 0.21)
                if band < 0.14 || abs(a) > half - 0.035 { return creamD }
                return cream.mixed(with: .white, max(0, 0.25 - abs(a) * 0.8)).mixed(with: creamD, band * 0.25)
            }
            let s = scale(a, y, rowH: 0.3, colW: 0.38)
            let height = (y + 1) / 2
            let body = indigo.mixed(with: violet, 0.35 + height * 0.55)
            if s.rim { return body.mixed(with: .black, 0.45) }
            // Lit in its middle, a pale edge along its lower rim.
            let edge = s.inside > 0.66 ? 0.22 : 0.0
            return body.mixed(with: lilac, max(0, 0.6 - s.inside * 0.62) + edge)
        }, gloss: 0.55, shininess: 55)
        surface.normal = { n, p in
            let (a, y) = EggDesigns.front(p)
            guard abs(a) >= 0.28 || y >= 0.66 else { return n }
            let s = scale(a, y, rowH: 0.3, colW: 0.38)
            let bump = s.inside * 0.35
            return EggLight.normalize((n.x, n.y - bump, n.z))
        }
        return EggDesign(surface: surface, back: { canvas, f in
            // Two bat wings behind, beating slowly.
            for side in [-1.0, 1.0] {
                let beat = sin(f.phase * 2) * 0.18
                let (sx, sy) = f.pixel(side * 0.55, 0.25)
                func wing(_ ang: Double, _ len: Double) -> (Double, Double) {
                    let a = ang + side * beat
                    return (sx + side * cos(a) * len, sy - sin(a) * len)
                }
                let tips = [wing(1.15, 25), wing(0.72, 27), wing(0.32, 23), wing(-0.05, 17)]
                let low = (sx + side * 6, sy + 12.0)
                var membrane: [(Double, Double)] = [(sx, sy - 2)]
                for (i, tip) in tips.enumerated() {
                    membrane.append(tip)
                    if i < tips.count - 1 {
                        let next = tips[i + 1]
                        // The membrane sags between two fingers.
                        let mx = (tip.0 + next.0) / 2 - side * 2.5, my = (tip.1 + next.1) / 2 + 3
                        membrane.append((mx, my))
                    }
                }
                membrane.append(low)
                canvas.polygon(membrane, lilac.mixed(with: violet, 0.35))
                for tip in tips { canvas.line(sx, sy, tip.0, tip.1, width: 1.6, indigo) }
                canvas.ball(sx, sy - 1, 2.2, indigo, gloss: 0.2)
                let claw = tips[0]
                canvas.polygon([(claw.0 - 1, claw.1 + 1), (claw.0 + side * 3, claw.1 - 3), (claw.0 + 1, claw.1 + 1)], gold)
            }
        }, front: { canvas, f in
            // Two horns curving back, and a small crest between them.
            for side in [-1.0, 1.0] {
                let (bx, by) = f.pixel(side * 0.3, 0.86)
                canvas.polygon([(bx - 2.6, by + 2), (bx + 2.6, by + 2), (bx + side * 5, by - 6), (bx + side * 9.5, by - 12),
                                (bx + side * 3, by - 5.5)], gold)
                canvas.line(bx + side * 1, by + 1, bx + side * 7, by - 9, width: 0.8, goldD)
            }
            let (tx, ty) = f.pixel(0, 0.97)
            canvas.polygon([(tx - 2, ty + 1), (tx, ty - 5), (tx + 2, ty + 1)], violet)
        }, outline: rgb(0x150F45), glow: { canvas, f in
            // Golden embers rising past it.
            for i in 0..<6 {
                let t = frac(f.t + Double(i) / 6)
                let x = 6 + Double(i) * 10.5 + 2 * sin(t * 7 + Double(i)), y = 62 - t * 58
                guard t < 0.9 else { continue }
                EggDesigns.light(&canvas, x, y, i.isMultiple(of: 2) ? gold : rgb(0xFFF1B8), behind: true)
                if t < 0.5 { EggDesigns.light(&canvas, x, y + 1, goldD, behind: true) }
            }
        })
    }

    // MARK: B, the dragon's eye

    static let obsidian = rgb(0x1B1736), obsidianL = rgb(0x3A3170), rune = rgb(0x8F7BFF), runeHot = rgb(0xC9F4FF),
               amber = rgb(0xF7B733), amberD = rgb(0xD9631E)

    /// How open the eye is over the loop: a blink a little past the middle.
    static func openness(_ phase: Double) -> Double {
        let t = phase / (2 * .pi)
        let d = abs(t - 0.62)
        return d < 0.05 ? d / 0.05 : 1
    }

    static var dragonEye: EggDesign {
        var surface = EggSurface(albedo: { p in
            let (a, y) = EggDesigns.front(p)
            let open = openness(p.phase)
            // The eye, almond-shaped, in the middle of the front.
            let ex = a / 0.36, ey = (y - 0.12) / (0.2 * max(0.05, open))
            if ex * ex + ey * ey < 1, open > 0.08 {
                let r = (ex * ex * 0.6 + ((y - 0.12) / 0.2) * ((y - 0.12) / 0.2)).squareRoot()
                if abs(a) < 0.045 * (1 - abs(y - 0.12) * 2.2) { return .black }   // the slit
                let iris = amber.mixed(with: amberD, min(1, r * 1.1))
                let ring = abs(r - 0.55) < 0.06 ? iris.mixed(with: amberD, 0.5) : iris
                return ring
            }
            // The lid's edge, a ridge of scales above and below.
            if ex * ex + ((y - 0.12) / 0.26) * ((y - 0.12) / 0.26) < 1 { return obsidianL.mixed(with: rune, 0.25) }
            let n = EggLight.noise(p.angle * 9, p.y * 9)
            let s = scale(a, y, rowH: 0.24, colW: 0.3)
            return (s.rim ? obsidian.mixed(with: .black, 0.3) : obsidian.mixed(with: obsidianL, 0.35 - s.inside * 0.3))
                .mixed(with: .black, n * 0.12)
        }, gloss: 0.8, shininess: 80)
        surface.emission = { p in
            let (a, y) = EggDesigns.front(p)
            // Glowing runes: two arcs and branches, a pulse running along them.
            var on = false
            for side in [-1.0, 1.0] {
                let arc = abs(a - side * (0.55 - 0.18 * y * y)) < 0.042 && y > -0.75 && y < 0.7
                let branch = abs(y - (-0.42 + side * 0.04) - (abs(a) - 0.3) * 0.5) < 0.038 && abs(a) > 0.2 && abs(a) < 0.5
                let crown = abs(y - (0.58 - abs(a) * 0.45)) < 0.038 && abs(a) < 0.42
                if (arc || branch || crown), a * side > 0 || crown { on = true }
            }
            guard on else { return nil }
            let wave = 0.5 + 0.5 * sin(y * 9 + abs(a) * 6 - p.phase * 3)
            return rune.mixed(with: runeHot, wave * wave)
        }
        return EggDesign(surface: surface, back: { canvas, f in
            // Violet dragonfire licking up its sides.
            for k in 0..<6 {
                let side = k.isMultiple(of: 2) ? -1.0 : 1.0
                let tt = frac(f.t * 1.3 + Double(k / 2) * 0.33)
                let (bx, by) = f.pixel(side * (EggProfile.radius(-0.45 + Double(k / 2) * 0.35) + 0.02), -0.45 + Double(k / 2) * 0.35)
                canvas.flame(baseX: bx, baseY: by, height: 9 + 7 * sin(tt * .pi), width: 3.4, lean: side * (0.35 + 0.15 * sin(tt * 6)),
                             outer: rgb(0x3F25A8), middle: rgb(0x8C6BFF), core: rgb(0xEDE6FF))
            }
        }, front: { canvas, f in
            // Small horns, swept back.
            for side in [-1.0, 1.0] {
                let (bx, by) = f.pixel(side * 0.33, 0.82)
                canvas.polygon([(bx - 2.5, by + 2), (bx + 2.5, by + 2), (bx + side * 5, by - 6), (bx + side * 8.5, by - 11),
                                (bx + side * 2.5, by - 4)], rgb(0x9A90D6))
                canvas.line(bx, by + 1, bx + side * 7, by - 9, width: 0.8, runeHot)
            }
        }, outline: rgb(0x0B0820), glow: { canvas, f in
            // A ring of dragon's breath pulsing out behind it.
            let (cx, cy) = f.pixel(0, 0)
            let t = frac(f.t * 2)
            let rx = 21 + t * 9, ry = 27 + t * 6
            for step in 0..<220 {
                let ang = Double(step) / 220 * 2 * .pi
                if t > 0.55, (step / 5).isMultiple(of: 2) { continue }
                let c = t < 0.4 ? rgb(0xCFC4FF) : rgb(0x7B5CF0)
                EggDesigns.light(&canvas, cx + cos(ang) * rx, cy + sin(ang) * ry, c, behind: true)
            }
            // Embers drifting up.
            for i in 0..<5 {
                let t = frac(f.t + Double(i) * 0.2)
                let x = 10 + Double(i) * 11 + 2 * sin(t * 6 + Double(i)), y = 60 - t * 56
                if t < 0.85 { EggDesigns.light(&canvas, x, y, i.isMultiple(of: 2) ? rgb(0xB9A8FF) : rgb(0xC9F4FF), behind: true) }
            }
        })
    }

    // MARK: C, a dragon coiled around

    static let pearl = rgb(0xF1ECFF), pearlS = rgb(0xC9BEF0), serpent = rgb(0x4F74E8), serpentD = rgb(0x22348F),
               belly = rgb(0xFBE7B0), fin = rgb(0xF2C94C)

    /// The coil: an angle around the egg and a height for each step from its tail (0) to its head (1).
    static func coil(_ s: Double, wave: Double) -> (angle: Double, y: Double) {
        let turns = 1.6
        let angle = -.pi * 0.95 + s * turns * 2 * .pi
        let y = -0.78 + s * 1.42 + 0.03 * sin(s * 14 + wave)
        return (angle, y)
    }

    static var coiledDragon: EggDesign {
        let surface = EggSurface(albedo: { p in
            let (a, y) = EggDesigns.front(p)
            let s = scale(a, y, rowH: 0.22, colW: 0.26)
            let base = pearl.mixed(with: pearlS, EggLight.smoothstep(0.4, -1, y) * 0.6)
            let tint = EggDesigns.hue(0.7 + p.normal.x * 0.12).mixed(with: .white, 0.85)
            return (s.rim ? base.mixed(with: pearlS, 0.55) : base).mixed(with: tint, 0.35)
        }, gloss: 0.9, shininess: 90)
        func body(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            let steps = 140
            var points: [(Double, Double, Double)] = [], bellies: [(Double, Double, Double)] = []
            for i in 0...steps {
                let s = Double(i) / Double(steps)
                let (angle, y) = coil(s, wave: f.phase)
                let r = 0.8 + 3.0 * min(1, s * 4) * (s > 0.93 ? 1.2 : 1)
                let pt = around(f, angle, y, out: 0.08)
                guard pt.near == near else {
                    if !points.isEmpty { tube(&canvas, points, serpent, edge: serpentD); points = [] }
                    continue
                }
                points.append((pt.x, pt.y, r))
                if i % 2 == 0, s > 0.1, s < 0.93 { bellies.append((pt.x, pt.y + r * 0.5, r * 0.5)) }
            }
            if !points.isEmpty { tube(&canvas, points, serpent, edge: serpentD) }
            for (x, y, r) in bellies { canvas.ball(x, y, r, belly, gloss: 0.1) }
            // Fins along its back, every few steps.
            for i in stride(from: 20, through: 120, by: 16) {
                let s = Double(i) / Double(steps)
                let (angle, y) = coil(s, wave: f.phase)
                let pt = around(f, angle, y, out: 0.08), up = around(f, angle, y + 0.06, out: 0.1)
                guard pt.near == near else { continue }
                canvas.polygon([(pt.x - 2.2, pt.y - 2), (up.x, up.y - 6), (pt.x + 2.2, pt.y - 2)], fin)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in body(&canvas, f, near: false) }, front: { canvas, f in
            body(&canvas, f, near: true)
            // The head, at the coil's end, if it faces us.
            let (angle, y) = coil(1, wave: f.phase)
            let head = around(f, angle, y + 0.04, out: 0.12)
            guard head.near else { return }
            let (hx, hy) = (head.x, head.y)
            for side in [-1.0, 1.0] {
                canvas.polygon([(hx + side * 1.5, hy - 2), (hx + side * 4.5, hy - 8), (hx + side * 3, hy - 1.5)], fin)
                canvas.line(hx + side * 2.5, hy + 2, hx + side * 8, hy + 4 + sin(f.phase * 2) * 1.5, width: 0.7, fin)
            }
            canvas.ellipse(hx, hy, 5.6, 4.4, serpentD, gloss: 0, flat: true)
            canvas.ellipse(hx, hy, 5, 3.8, serpent, gloss: 0.3)
            canvas.ellipse(hx, hy + 2, 3.2, 1.7, belly, gloss: 0.1)
            for side in [-1.0, 1.0] {
                canvas.ball(hx + side * 2.2, hy - 1, 1.2, fin, gloss: 0.6)
                canvas.ball(hx + side * 2.2, hy - 1, 0.6, .black, gloss: 0)
            }
        }, outline: rgb(0x2B2266), glow: { canvas, f in
            for (i, spot) in [(12.0, 14.0), (52.0, 20.0), (8.0, 46.0), (55.0, 50.0)].enumerated() {
                let pulse = max(0, sin(f.phase * 2 + Double(i) * 1.7))
                if pulse > 0.4 { canvas.sparkle(spot.0, spot.1, 1.5 + 2 * pulse, rgb(0xF6E7A8)) }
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

    func testDragonOnly() throws {
        try strip([EggDesigns.design(for: .dragon)], name: "dragon-egg")
    }

    func testDragonEggs() throws {
        try strip([EggDesigns.design(for: .dragon), Self.scalesAndWings, Self.dragonEye, Self.coiledDragon], name: "dragon-props")
        try strip([EggDesigns.design(for: .dragon), EggDesigns.design(for: .fire), EggDesigns.design(for: .ghost),
                   try XCTUnwrap(LegendEggArt.design(483)), try XCTUnwrap(LegendEggArt.design(484)),
                   try XCTUnwrap(LegendEggArt.design(487)), EggDesigns.legendary], name: "dragon-refs", scale: 3)
    }
}
