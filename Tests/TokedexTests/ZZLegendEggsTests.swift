import AppKit
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import Tokedex

/// Temporary design harness (never committed): egg proposals for the dungeons' legendary bosses, drawn with the app's
/// own egg renderer (`EggDesigns.render`), exported as the app plays them (24 frames) and as a review sheet.
enum LegendEggs {
    typealias C = EggColor

    static func rgb(_ hex: Int) -> C {
        C(Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
    }

    static func h(_ i: Int, _ j: Int, _ seed: Int) -> Double { EggDesigns.hash(i, j, 0, seed: seed) }

    // MARK: Tools (copies of the app's private ones, and a few new)

    static let outlinePoints: [(Double, Double)] = (0...96).flatMap { i -> [(Double, Double)] in
        let y = -cos(Double(i) / 96 * .pi)
        return [(EggProfile.radius(y), y), (-EggProfile.radius(y), y)]
    }

    static func eggPoint(_ f: EggFrame, _ px: Double, _ py: Double) -> (x: Double, y: Double, inside: Bool) {
        let u = (px - f.cx) * f.unitsPerPixel, v = (f.cy - py - Double(f.lift)) * f.unitsPerPixel
        let x = u * cos(f.tilt) + v * sin(f.tilt), y = -u * sin(f.tilt) + v * cos(f.tilt)
        return (x, y, abs(y) < 1 && abs(x) < EggProfile.radius(y))
    }

    /// How far a pixel outside the egg is from its outline, in egg units, and where it is; nil on the egg.
    static func outside(_ f: EggFrame, _ px: Double, _ py: Double, within: Double) -> (d: Double, x: Double, y: Double)? {
        let (x, y, inside) = eggPoint(f, px, py)
        guard !inside, abs(x) < 0.8 + within, abs(y) < 1 + within else { return nil }
        var nearest = 99.0
        for (ox, oy) in outlinePoints { nearest = min(nearest, (x - ox) * (x - ox) + (y - oy) * (y - oy)) }
        let d = nearest.squareRoot()
        return d < within ? (d, x, y) : nil
    }

    static func rim(_ f: EggFrame, _ angle: Double, out: Double) -> (Double, Double) {
        let y = sin(angle) * 0.96
        let x = cos(angle) * EggProfile.radius(y)
        let l = max(0.01, (x * x + y * y).squareRoot())
        return f.pixel(x + x / l * out, y + y / l * out)
    }

    static func sparkles(_ canvas: inout EggCanvas, _ f: EggFrame, _ spots: [(Double, Double)], _ color: C) {
        for (i, (x, y)) in spots.enumerated() {
            let pulse = max(0, sin(f.phase * 2 + Double(i) * 2.4))
            guard pulse > 0.3 else { continue }
            let (px, py) = f.pixel(x, y)
            canvas.sparkle(px, py, 1.5 + 3 * pulse * pulse, color)
        }
    }

    static func snowflake(_ canvas: inout EggCanvas, _ x: Double, _ y: Double, _ r: Double, _ c: C, behind: Bool) {
        EggDesigns.light(&canvas, x, y, c, behind: behind)
        guard r >= 1.5 else { return }
        for k in 0..<6 {
            let a = Double(k) * .pi / 3
            for step in 1...Int(r) {
                EggDesigns.light(&canvas, x + cos(a) * Double(step), y + sin(a) * Double(step), c, behind: behind)
            }
        }
    }

    static func falling(_ canvas: inout EggCanvas, _ f: EggFrame, count: Int, seed: Int, speed: Int = 1,
                        sway: Double = 2.5, draw: (inout EggCanvas, Double, Double, Int, Double) -> Void) {
        for i in 0..<count {
            let x0 = 3 + h(i, 0, seed) * 58
            let age = (f.t * Double(speed) + h(i, 1, seed)).truncatingRemainder(dividingBy: 1)
            draw(&canvas, x0 + sway * sin(age * 2 * .pi + Double(i)), -4 + age * 70, i, age)
        }
    }

    /// A point around the egg (angle 0 facing the viewer, turning with the egg), `out` egg units off its surface, seen a
    /// little from above; whether it is on the near side.
    static func around(_ f: EggFrame, _ angle: Double, _ y: Double, out: Double) -> (x: Double, y: Double, near: Bool) {
        let a = angle - f.yaw
        let r = EggProfile.radius(max(-0.97, min(0.97, y))) + out
        let ex = r * sin(a), ez = r * cos(a)
        let (px, py) = f.pixel(ex, y - ez * 0.14)
        return (px, py, ez > 0)
    }

    /// A ring around the egg at a height, seen a little from above: the pixel of an angle (sin > 0 is the near side).
    static func ringPoint(_ f: EggFrame, _ a: Double, rx: Double, ry: Double, tilt: Double, at height: Double) -> (Double, Double) {
        let (cx, cy) = f.pixel(0, height)
        let x = cos(a) * rx, y = sin(a) * ry
        let (s, c) = (sin(tilt), cos(tilt))
        return (cx + x * c - y * s, cy + x * s + y * c)
    }

    /// A wing of fanned feathers at a side (-1 left, 1 right), beating with `beat` (-1...1).
    static func wing(_ canvas: inout EggCanvas, _ f: EggFrame, side: Double, at height: Double = 0.2, beat: Double,
                     feathers: Int = 4, length: Double = 18, width: Double = 3.2, colors: [C], tip: C? = nil) {
        let (rx, ry) = f.pixel(side * EggProfile.radius(height) * 0.9, height)
        for k in 0..<feathers {
            let spread = 1.05 - Double(k) * 0.32 + beat * 0.3
            let angle = side > 0 ? spread : .pi - spread
            let len = length - Double(k) * 1.4
            canvas.ellipse(rx + cos(angle) * len / 2, ry - sin(angle) * len / 2, len / 2, width, angle: angle,
                           colors[k % colors.count], gloss: 0.1)
            if let tip {
                canvas.ellipse(rx + cos(angle) * len * 0.86, ry - sin(angle) * len * 0.86, len * 0.16, width * 0.8,
                               angle: angle, tip, gloss: 0.1)
            }
        }
    }

    /// A tube following points (x, y, radius): a darker edge, then its body, lit like a rope.
    static func tube(_ canvas: inout EggCanvas, _ points: [(Double, Double, Double)], _ body: C, edge: C) {
        for (x, y, r) in points { canvas.ball(x, y, r + 0.9, edge, gloss: 0) }
        for (x, y, r) in points { canvas.ball(x, y, r, body, gloss: 0.25) }
    }

    /// A glow around the egg's outline, `reach` egg units, in bands from the egg out.
    static func aura(_ canvas: inout EggCanvas, _ f: EggFrame, reach: Double, _ bands: [C], wobble: Double = 0) {
        for py in 0..<canvas.size {
            for px in 0..<canvas.size {
                guard let o = outside(f, Double(px) + 0.5, Double(py) + 0.5, within: reach * 1.4) else { continue }
                let wave = 1 + wobble * sin(atan2(o.y, o.x) * 6 + f.phase * 2)
                let edge = reach * wave
                guard o.d < edge else { continue }
                let k = min(bands.count - 1, Int(o.d / edge * Double(bands.count)))
                canvas.set(px, py, bands[k])
            }
        }
    }

    // Cut solids (the app's gem cut and chiseled egg are private).
    static let surfacePoints: [EggVector] = (0...40).flatMap { i -> [EggVector] in
        let y = -cos(Double(i) / 40 * .pi), r = EggProfile.radius(y)
        return (0..<48).map { k in (r * sin(Double(k) / 48 * 2 * .pi), y, r * cos(Double(k) / 48 * 2 * .pi)) }
    }

    static func touch(_ n: EggVector) -> Double { surfacePoints.map { n.x * $0.x + n.y * $0.y + n.z * $0.z }.max() ?? 1 }

    static func cutEgg(rings: [(elevation: Double, count: Int)]) -> [(n: EggVector, d: Double)] {
        var planes: [(n: EggVector, d: Double)] = []
        for (r, ring) in rings.enumerated() {
            for k in 0..<ring.count {
                let a = (Double(k) + (r.isMultiple(of: 2) ? 0 : 0.5)) / Double(ring.count) * 2 * .pi
                let n: EggVector = (cos(ring.elevation) * sin(a), sin(ring.elevation), cos(ring.elevation) * cos(a))
                planes.append((n, touch(n)))
            }
        }
        planes.append(((0, 1, 0), touch((0, 1, 0)) * 0.96))
        planes.append(((0, -1, 0), 0.95))
        return planes
    }

    static let crystalPlanes = cutEgg(rings: [(-1.0, 6), (-0.45, 6), (0.05, 6), (0.5, 6), (1.0, 6)])
    static let armorPlanes = cutEgg(rings: [(-0.9, 10), (-0.3, 10), (0.3, 10), (0.85, 8)])

    // MARK: Articuno

    static let azure = rgb(0x8ACDF5), iceBlue = rgb(0x2F6FB7), frost = rgb(0xE8F7FF), crest = rgb(0x2A5CAA)

    /// Frost-tipped feathers in rows down the shell, a crest of three plumes, icy wings beating, snow falling.
    static var articunoPlumage: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            if p.y > 0.62 + 0.05 * sin(p.angle * 9) { return frost }
            let rows: Double = (p.y + 1) * 5
            let row = rows.rounded(.down)
            let col: Double = p.angle * 3.2 + (row.truncatingRemainder(dividingBy: 2) == 0 ? 0.5 : 0)
            let fx: Double = col - col.rounded(.down) - 0.5, fy: Double = rows - row
            let tip: Double = 0.22 + 2.2 * fx * fx
            let base = frost.mixed(with: azure, EggLight.smoothstep(0.75, -0.2, p.y))
                .mixed(with: iceBlue, EggLight.smoothstep(-0.2, -1, p.y) * 0.45)
            if fy < tip - 0.14 { return base.mixed(with: iceBlue, 0.3) }
            if fy < tip { return base.mixed(with: .white, 0.5) }
            return base
        }, gloss: 0.45)
        return EggDesign(surface: surface, back: { canvas, f in
            let beat = sin(f.phase * 2) * 0.9
            for side in [-1.0, 1.0] {
                wing(&canvas, f, side: side, at: 0.15, beat: beat, feathers: 4, length: 17, width: 3, colors: [azure, frost], tip: iceBlue)
            }
        }, front: { canvas, f in
            let (tx, ty) = f.pixel(0, 0.93)
            for k in -1...1 {
                let sway = 0.13 * sin(f.phase + Double(k) * 0.9)
                let angle = .pi / 2 + Double(k) * 0.45 + sway
                let len: Double = k == 0 ? 15 : 11
                canvas.ellipse(tx + cos(angle) * len / 2, ty - sin(angle) * len / 2, len / 2, 2, angle: angle, crest, gloss: 0.35)
            }
            falling(&canvas, f, count: 7, seed: 811) { c, x, y, i, _ in
                if i % 2 == 0 { snowflake(&c, x, y, 2, frost, behind: true) } else { EggDesigns.light(&c, x, y, .white, behind: true) }
            }
        }, outline: rgb(0x1C3D6E))
    }

    /// Cut ice with a blue collar; Articuno's long tail spirals up around it, waving; diamond dust glints.
    static var articunoTail: EggDesign {
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            if p.y > 0.58 + 0.07 * sin(p.angle * 7) { return .white }
            return frost.mixed(with: azure, EggLight.smoothstep(0.6, -0.9, p.y) * 0.85)
        }, gloss: 0.75, shininess: 80)
        surface.normal = { n, _ in
            EggLight.normalize(((n.x * 3).rounded() / 3, (n.y * 3).rounded() / 3, max(0.2, (n.z * 3).rounded() / 3)))
        }
        func tail(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            var points: [(Double, Double, Double)] = []
            for step in 0..<70 {
                let s = Double(step) / 70
                let angle: Double = -2.6 + s * 5.2 + f.phase
                let y: Double = -0.86 + s * 1.5 + 0.05 * sin(s * 14 - f.phase * 2)
                let point = around(f, angle, y, out: 0.1 + 0.12 * s)
                guard point.near == near else { continue }
                points.append((point.x, point.y, 2.6 - 1.5 * s))
            }
            tube(&canvas, points, near ? azure : azure.mixed(with: iceBlue, 0.35), edge: iceBlue)
        }
        return EggDesign(surface: surface, back: { canvas, f in tail(&canvas, f, near: false) },
                         front: { canvas, f in
                             tail(&canvas, f, near: true)
                             sparkles(&canvas, f, [(-0.7, 0.55), (0.75, 0.2), (-0.15, -0.95), (0.55, 0.85)], .white)
                         }, outline: rgb(0x1C3D6E))
    }

    /// A shell veined with frost; a blizzard whirls around it, ice shards spinning in it.
    static var articunoBlizzard: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let c = EggDesigns.cells(p.x * 3 + 2, p.y * 3, p.z * 3)
            let base = frost.mixed(with: azure, EggLight.smoothstep(0.7, -0.9, p.y) * 0.7)
            if c.second - c.near < 0.07 { return rgb(0xB5E3FF).mixed(with: .white, 0.3) }
            return base
        }, gloss: 0.6, shininess: 60)
        func storm(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            let tones = [C.white, frost, rgb(0xC9E9FB)]
            for band in 0..<3 {
                for step in 0..<60 {
                    let s = Double(step) / 60
                    let angle = f.phase * 1.0 + Double(band) * 2.1 + s * 3.4
                    let point = around(f, angle, -0.8 + Double(band) * 0.6 + s * 0.35, out: 0.14 + 0.1 * s)
                    guard point.near == near else { continue }
                    canvas.ball(point.x, point.y, 0.6 + 1.1 * sin(s * .pi), near ? tones[band % 2] : tones[2], gloss: 0)
                }
            }
            for i in 0..<6 {
                let angle = f.phase * 1.4 + h(i, 0, 29) * 2 * .pi
                let point = around(f, angle, -0.7 + 1.5 * h(i, 1, 29), out: 0.22)
                guard point.near == near else { continue }
                let spin = f.phase * 2 + Double(i)
                canvas.polygon([(point.x + cos(spin) * 2.6, point.y + sin(spin) * 2.6), (point.x - sin(spin) * 1.2, point.y + cos(spin) * 1.2),
                                (point.x - cos(spin) * 2.6, point.y - sin(spin) * 2.6), (point.x + sin(spin) * 1.2, point.y - cos(spin) * 1.2)],
                               rgb(0xBDE6FF))
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in storm(&canvas, f, near: false) },
                         front: { canvas, f in
                             storm(&canvas, f, near: true)
                             let (tx, ty) = f.pixel(0, 0.95)
                             for k in -1...1 {
                                 let angle = .pi / 2 + Double(k) * 0.5 + 0.1 * sin(f.phase * 2 + Double(k))
                                 let len: Double = k == 0 ? 11 : 8
                                 canvas.ellipse(tx + cos(angle) * len / 2, ty - sin(angle) * len / 2, len / 2, 1.7, angle: angle, crest, gloss: 0.3)
                             }
                         }, outline: rgb(0x1C3D6E))
    }

    // MARK: Lugia

    static let silver = rgb(0xF4F6FB), silverShade = rgb(0xC3CCE0), navy = rgb(0x2E3D78), belly = rgb(0x8DA4D9)

    /// White and silver, its blue belly, the navy plates of its back showing over the top, its great hand-like
    /// wings opening and closing.
    static var lugiaGuardian: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            let b: Double = (a / 0.5) * (a / 0.5) + ((y + 0.62) / 0.55) * ((y + 0.62) / 0.55)
            let base = silver.mixed(with: silverShade, EggLight.smoothstep(0.4, -1, p.y) * 0.5)
            return b < 1 ? base.mixed(with: belly, 0.75 * (1 - EggLight.smoothstep(0.55, 1, b))) : base
        }, gloss: 0.5)
        return EggDesign(surface: surface, back: { canvas, f in
            // The plates down its back, peeking over the top of the egg.
            for (k, angle) in [1.15, 1.45, 1.75].enumerated() {
                let (bx, by) = rim(f, angle, out: -0.08)
                let (tx, ty) = rim(f, angle, out: k == 1 ? 0.5 : 0.38)
                let nx = -(ty - by), ny = tx - bx, l = max(1, (nx * nx + ny * ny).squareRoot())
                canvas.polygon([(bx + nx / l * 4, by + ny / l * 4), (tx, ty), (bx - nx / l * 4, by - ny / l * 4)], navy)
            }
            let beat = sin(f.phase) * 0.8
            for side in [-1.0, 1.0] {
                wing(&canvas, f, side: side, at: 0.05, beat: beat, feathers: 5, length: 23, width: 3.1,
                     colors: [silver, rgb(0xE3E8F3)], tip: navy)
            }
        }, outline: rgb(0x26305E))
    }

    /// Silver, a blue belly; Aeroblast's wind twists up around it while the sea foams at its foot.
    static var lugiaAeroblast: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            let b: Double = (a / 0.5) * (a / 0.5) + ((y + 0.62) / 0.55) * ((y + 0.62) / 0.55)
            let base = silver.mixed(with: silverShade, EggLight.smoothstep(0.4, -1, p.y) * 0.5)
            return b < 1 ? base.mixed(with: belly, 0.75 * (1 - EggLight.smoothstep(0.55, 1, b))) : base
        }, gloss: 0.5)
        func wind(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for band in 0..<2 {
                for step in 0..<80 {
                    let s = Double(step) / 80
                    let angle = -f.phase * 1.5 + Double(band) * .pi + s * 6.2
                    let point = around(f, angle, -0.7 + s * 1.55, out: 0.12 + 0.18 * s)
                    guard point.near == near else { continue }
                    let white = (step / 6 + band).isMultiple(of: 2)
                    canvas.ball(point.x, point.y, 0.9 + 0.5 * s, white ? .white : rgb(0xB9CDF2), gloss: 0)
                }
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            wind(&canvas, f, near: false)
        }, front: { canvas, f in
            wind(&canvas, f, near: true)
            // The sea: a band of waves at its foot, foam rolling along.
            let (cx, by) = f.pixel(0, -0.92)
            canvas.fill(cx - 24, by - 4, cx + 24, by + 4) { x, y in
                let wave = 2 * sin((x - cx) * 0.45 + f.phase * 2)
                let top = by - 1 + wave
                guard y > top, abs(x - cx) < 24 - abs(y - by) * 2 else { return nil }
                return y < top + 1.4 ? .white : rgb(0x5C86D6)
            }
        }, outline: rgb(0x26305E))
    }

    /// Silver, a great silver feather laid on its front; feathers drift down around it.
    static var lugiaSilverWing: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            // The feather: a vane along a slanted shaft, its tip navy.
            let (s, c) = (sin(0.5), cos(0.5))
            let u: Double = a * c - (y + 0.05) * s, v: Double = a * s + (y + 0.05) * c
            let half: Double = 0.26 * (1 - pow(abs(v) / 0.82, 2))
            if abs(v) < 0.82, abs(u) < half + 0.035 {
                if abs(u) >= half { return navy.mixed(with: .white, 0.25) }
                if abs(u) < 0.028 { return .white }
                if v > 0.48 { return navy.mixed(with: .white, 0.1) }
                let barb = (v * 14 + abs(u) * 18 + 20).truncatingRemainder(dividingBy: 1) < 0.3
                return barb ? silverShade : rgb(0xE6EBF6)
            }
            return silver.mixed(with: belly, EggLight.smoothstep(0.2, -1, p.y) * 0.5)
        }, gloss: 0.6)
        return EggDesign(surface: surface, front: { canvas, f in
            falling(&canvas, f, count: 4, seed: 821, sway: 5) { c, x, y, i, age in
                let angle = sin(age * 2 * .pi * 2 + Double(i)) * 0.8 + .pi / 3
                guard c.isEmpty(Int(x), Int(y)) else { return }
                c.ellipse(x, y, 5, 1.9, angle: angle, i.isMultiple(of: 2) ? .white : rgb(0xDCE3F2), gloss: 0.2)
                c.ellipse(x + cos(angle) * 4, y - sin(angle) * 4, 1.6, 1.4, angle: angle, navy, gloss: 0.2)
            }
        }, outline: rgb(0x26305E))
    }

    // MARK: Suicune

    static let sBlue = rgb(0x62B6E4), sDeep = rgb(0x2C6CAE), mane = rgb(0x9A80DA), maneDark = rgb(0x6C54B5)

    static func diamonds(_ p: EggSurfacePoint) -> Bool {
        let (a, y) = EggDesigns.front(p)
        let cell = 0.3
        let j = (y / cell + 50).rounded(.down)
        let shift: Double = Int(j).isMultiple(of: 2) ? 0.5 : 0
        let i = (a / cell + 50 + shift).rounded(.down)
        let u = a - (i - 50 - shift + 0.5) * cell, v = y - (j - 50 + 0.5) * cell
        guard p.y < 0.55 else { return false }
        return abs(u) / 0.07 + abs(v) / 0.1 < 1
    }

    /// Suicune's mane flowing back off the top, its hexagonal crystal in front of it.
    static func maneAndCrystal(_ canvas: inout EggCanvas, _ f: EggFrame) {
        let (tx, ty) = f.pixel(0, 0.88)
        for k in 0..<5 {
            let s = Double(k) / 4
            let wave = 1.5 * sin(f.phase * 2 - Double(k) * 0.9)
            canvas.ellipse(tx + s * 19, ty + 1 - s * 5 + wave, 7 - s * 2.6, 4.6 - s * 1.6, angle: 0.35, k.isMultiple(of: 2) ? mane : maneDark, gloss: 0.3)
        }
        let hex: [(Double, Double)] = (0..<6).map { k in
            let a = Double(k) * .pi / 3 + .pi / 6
            return (tx - 2 + cos(a) * 3.2, ty - 3 + sin(a) * 3.6)
        }
        canvas.polygon(hex, rgb(0xEAF9FF))
    }

    /// The two white ribbons of its tail floating out behind it, waving.
    static func ribbons(_ canvas: inout EggCanvas, _ f: EggFrame) {
        for side in [-1.0, 1.0] {
            var points: [(Double, Double, Double)] = []
            let (bx, by) = f.pixel(side * 0.5, 0.2)
            for step in 0..<30 {
                let s = Double(step) / 30
                let x = bx + side * (s * 19 + 2 * sin(s * 3.2)), y = by + 7 * sin(s * 2.6) - s * s * 10 + 2 * sin(s * 7 - f.phase * 2 + side)
                points.append((x, y, 1.5 - s * 0.7))
            }
            tube(&canvas, points, .white, edge: rgb(0xB9D6EE))
        }
    }

    /// Clear water with white diamonds; its mane and crystal on top, ribbons behind, rings on the water below.
    static var suicunePure: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            if diamonds(p) { return .white }
            return rgb(0xBDEBFA).mixed(with: sBlue, EggLight.smoothstep(0.7, -0.4, p.y)).mixed(with: sDeep, EggLight.smoothstep(-0.3, -1, p.y) * 0.6)
        }, gloss: 0.75, shininess: 60)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.98)
            for k in 0..<2 {
                let t = (f.t + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                let rx = 8 + t * 18, ry = 2 + t * 4
                for step in 0..<90 {
                    let a = Double(step) / 90 * 2 * .pi
                    EggDesigns.light(&canvas, cx + cos(a) * rx, cy + sin(a) * ry, t < 0.6 ? rgb(0x9FDDF2) : rgb(0xD5F1FA), behind: true)
                }
            }
        }, front: { canvas, f in maneAndCrystal(&canvas, f) }, outline: rgb(0x1B4F7E))
    }

    /// Deep blue with white diamonds; the northern lights ripple behind it.
    static var suicuneAurora: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            if diamonds(p) { return .white }
            return sBlue.mixed(with: sDeep, EggLight.smoothstep(0.6, -0.8, p.y))
        }, gloss: 0.6, shininess: 50)
        return EggDesign(surface: surface, front: { canvas, f in maneAndCrystal(&canvas, f) }, outline: rgb(0x1B4F7E), glow: { canvas, f in
            let colors = [rgb(0xC6A6FF), rgb(0x9C88F0), rgb(0x62D6EA), rgb(0x78EFB4)]
            for px in 0..<64 {
                let x = Double(px)
                let top = 4 + 3 * sin(x * 0.13 + f.phase) + 1.5 * sin(x * 0.31 - f.phase * 2)
                let length = 13 + 4 * sin(x * 0.09 + f.phase + 1)
                let ray = EggLight.noise(x * 0.45 + 5, f.t * 8, periodY: 8)
                for py in max(0, Int(top))..<min(42, Int(top + length)) {
                    let s = (Double(py) - top) / length
                    if s > 0.65, !(px + py).isMultiple(of: 2) { continue }
                    let c = colors[min(3, Int(s * 4))].mixed(with: .white, ray > 0.7 ? 0.35 : 0)
                    EggDesigns.light(&canvas, x, Double(py), ray < 0.25 ? c.mixed(with: rgb(0x2C3150), 0.4) : c, behind: true)
                }
            }
        })
    }

    /// A crystal cut like a gem, a white diamond in each face's heart; ribbons behind it, glints.
    static var suicuneCrystal: EggDesign {
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let tone = EggDesigns.hash(EggDesigns.face(crystalPlanes, p), 0, 0, seed: 77)
            let c = rgb(0x9FDCF6).mixed(with: sDeep, tone * 0.55)
            return diamonds(p) ? c.mixed(with: .white, 0.75) : c
        }, gloss: 0.95, shininess: 75)
        surface.solid = { o, dir in EggDesigns.enter(crystalPlanes, o, dir) }
        return EggDesign(surface: surface, front: { canvas, f in
            maneAndCrystal(&canvas, f)
            sparkles(&canvas, f, [(-0.75, 0.4), (0.8, -0.1), (0.1, -1.05), (-0.85, -0.5), (0.7, 0.75)], .white)
        }, outline: rgb(0x1B4F7E))
    }

    // MARK: Mewtwo

    static let lav = rgb(0xEDE3F5), lavShade = rgb(0xC5AEDC), purple = rgb(0x8A55B5), purpleDark = rgb(0x5B3184), psyGlow = rgb(0xC69CFF)

    /// Mewtwo's tail coiled around the egg's foot, and the tube down the back of its neck.
    static func mewtwoShell(_ p: EggSurfacePoint) -> C {
        let (a, y) = EggDesigns.front(p)
        let coil: Double = -0.52 + 0.2 * sin(p.angle - 0.8)
        let d = abs(p.y - coil)
        if d < 0.13 { return d < 0.1 ? purple.mixed(with: .white, d < 0.04 ? 0.12 : 0) : purpleDark }
        if abs(a - (0.28 + 0.25 * (y - 0.35))) < 0.045, y > 0.3, y < 0.85 { return lavShade.mixed(with: .white, 0.25) }
        return lav.mixed(with: lavShade, EggLight.smoothstep(0.3, -1, p.y) * 0.7)
    }

    static func orbit(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool, count: Int, radius: Double, color: C) {
        for k in 0..<count {
            let a = f.phase + Double(k) * 2 * .pi / Double(count)
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 27, ry: 8, tilt: -0.2, at: 0.05)
            canvas.ball(x, y, radius, color, gloss: 0.5)
        }
    }

    /// The tail coiled at its foot; a psychic aura breathes around it, three orbs circle it.
    static var mewtwoAura: EggDesign {
        let surface = EggSurface(albedo: mewtwoShell, gloss: 0.45)
        return EggDesign(surface: surface, back: { canvas, f in
            let breath = 0.13 + 0.05 * sin(f.phase * 2)
            aura(&canvas, f, reach: breath, [rgb(0xE3CCFF), psyGlow, rgb(0x9B6BE0)], wobble: 0.25)
            orbit(&canvas, f, near: false, count: 3, radius: 2.3, color: purple.mixed(with: .white, 0.3))
        }, front: { canvas, f in
            orbit(&canvas, f, near: true, count: 3, radius: 2.3, color: purple.mixed(with: .white, 0.3))
        }, outline: rgb(0x3C2158))
    }

    /// In its lab tank: green fluid, bubbles rising, glass glinting, steel caps.
    static var mewtwoTank: EggDesign {
        let surface = EggSurface(albedo: mewtwoShell, gloss: 0.45)
        let fluid = rgb(0xB8EEDC), fluidDeep = rgb(0x86D9C2), steel = rgb(0x606B7C)
        return EggDesign(surface: surface, back: { canvas, f in
            canvas.fill(10, 7, 54, 60) { x, y in
                let wave = 1.2 * sin(x * 0.5 + f.phase * 2)
                guard y > 10 + wave else { return rgb(0xE5F6F1) }
                return fluid.mixed(with: fluidDeep, (y - 10) / 50)
            }
            for i in 0..<7 {
                let t = (f.t * Double(1 + i % 2) + h(i, 1, 61)).truncatingRemainder(dividingBy: 1)
                let x = 14 + h(i, 0, 61) * 36 + 1.5 * sin(t * 12 + Double(i)), y = 58 - t * 46
                canvas.fill(x - 2, y - 2, x + 2, y + 2) { px, py in
                    let d = ((px - x) * (px - x) + (py - y) * (py - y)).squareRoot()
                    return d < 1.6 && d > 0.6 ? .white : nil
                }
            }
        }, front: { canvas, f in
            canvas.ellipse(32, 6.5, 23, 3, steel, gloss: 0.5)
            canvas.ellipse(32, 60.5, 23, 3, steel, gloss: 0.5)
            canvas.line(13, 10, 13, 57, width: 1, rgb(0xF2FFFB))
            canvas.line(51, 10, 51, 57, width: 1, rgb(0xCDEDE5))
            let glint = 18 + (f.t * 30).truncatingRemainder(dividingBy: 30)
            canvas.line(glint, 12, glint - 3, 22, width: 1, .white)
        }, outline: rgb(0x2A3340))
    }

    /// A psychic barrier around it, hexagons lighting up, waves of thought going out.
    static var mewtwoBarrier: EggDesign {
        let surface = EggSurface(albedo: mewtwoShell, gloss: 0.45)
        return EggDesign(surface: surface, outline: rgb(0x3C2158), glow: { canvas, f in
            let r = 29.0, (cx, cy) = f.pixel(0, 0)
            for py in 0..<canvas.size {
                for px in 0..<canvas.size {
                    let x = Double(px) + 0.5 - cx, y = Double(py) + 0.5 - cy
                    let d = (x * x + y * y).squareRoot()
                    guard d < r else { continue }
                    if d > r - 1.6 { EggDesigns.light(&canvas, Double(px), Double(py), rgb(0xE4D2FF), behind: true); continue }
                    // Hex grid lines.
                    let q = x / 8, s = y / (8 * 0.866)
                    let row = s.rounded(.down)
                    let col = q + (Int(row).isMultiple(of: 2) ? 0 : 0.5)
                    let fx = abs(col - col.rounded()), fy = abs(s - row - 0.5)
                    let lit = EggLight.noise(col.rounded() * 3 + row * 7, f.t * 6, periodY: 6) > 0.55
                    guard lit, fx > 0.4 || fy > 0.4 else { continue }
                    EggDesigns.light(&canvas, Double(px), Double(py), d > r - 5 ? rgb(0xF0E4FF) : psyGlow, behind: true)
                }
            }
            let (wx, wy) = f.pixel(0, 0.1)
            let t = f.t
            for step in 0..<120 {
                let a = Double(step) / 120 * 2 * .pi
                EggDesigns.light(&canvas, wx + cos(a) * (12 + t * 20), wy + sin(a) * (16 + t * 22), t < 0.7 ? psyGlow : rgb(0xE9DCFF), behind: true)
            }
        })
    }

    // MARK: Dialga

    static let dSteel = rgb(0x5873B5), dDeep = rgb(0x2F4682), dLight = rgb(0xC3D3EF), ridge = rgb(0xE6EDF8), gem = rgb(0x8FE6FF)

    /// Blue steel reflecting a sky, silver ridges down its sides, the diamond of its chest glowing.
    static func dialgaShell(_ p: EggSurfacePoint) -> C {
        let ry: Double = 2 * p.normal.z * p.normal.y
        let sky = dLight.mixed(with: dSteel, max(0, 0.55 - ry * 0.5))
        let ground = dSteel.mixed(with: dDeep, EggLight.smoothstep(0, -0.8, ry))
        return ry > 0.02 ? sky : ground.mixed(with: sky, EggLight.smoothstep(-0.25, 0.02, ry))
    }

    static func chestDiamond(_ p: EggSurfacePoint, pulse: Double) -> C? {
        let (a, y) = EggDesigns.front(p)
        let d = abs(a) / 0.15 + abs(y - 0.02) / 0.22
        guard d < 1 else { return nil }
        let facet = a > 0 ? 0.0 : 0.25
        return gem.mixed(with: .white, (d < 0.5 ? 0.45 : 0.1) + facet * 0.4 + pulse * 0.3)
    }

    /// The time ring around it, ticking: twelve marks, one lit mark going round.
    static func timeRing(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
        for step in 0..<180 {
            let a = Double(step) / 180 * 2 * .pi
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 28, ry: 7.5, tilt: -0.12, at: -0.1)
            canvas.ball(x, y, 0.8, ridge, gloss: 0)
        }
        for k in 0..<12 {
            let a = Double(k) * .pi / 6
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 28, ry: 7.5, tilt: -0.12, at: -0.1)
            canvas.ball(x, y, k % 3 == 0 ? 2 : 1.4, dLight, gloss: 0.5)
        }
        let hand = Double(EggDesigns.loopFrame(f.t)) / 24 * 2 * .pi
        if (sin(hand) > 0) == near {
            let (x, y) = ringPoint(f, hand, rx: 28, ry: 7.5, tilt: -0.12, at: -0.1)
            canvas.ball(x, y, 2.4, rgb(0x6FE8F4), gloss: 0.7)
        }
    }

    static var dialgaDiamond: EggDesign {
        var surface = EggSurface(albedo: dialgaShell, gloss: 0.8, shininess: 85)
        surface.emission = { p in chestDiamond(p, pulse: max(0, sin(p.phase * 2))) }
        return EggDesign(surface: surface, back: { canvas, f in timeRing(&canvas, f, near: false) },
                         front: { canvas, f in timeRing(&canvas, f, near: true) }, outline: rgb(0x16244A))
    }

    /// Its front a clock face whose hands turn with the loop; Dialga's steel fins at its sides.
    static var dialgaClock: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y0) = EggDesigns.front(p)
            let y = y0 - 0.08
            let r = (a * a + y * y).squareRoot()
            if r < 0.36 {
                if r > 0.31 { return ridge }
                let angle = atan2(a, y)
                let tick = abs((angle / (.pi / 6)).rounded() * (.pi / 6) - angle) * r < 0.02 && r > 0.24
                if tick { return dDeep }
                let minute = -p.phase, hour = -p.phase / 12 + 1.2
                for (hand, length, width) in [(minute, 0.27, 0.022), (hour, 0.18, 0.032)] {
                    let hx = sin(hand), hy = cos(hand)
                    let along = a * hx + y * hy, across = abs(a * hy - y * hx)
                    if along > -0.03, along < length, across < width { return dDeep }
                }
                if r < 0.035 { return gem }
                return rgb(0xF5F8FF)
            }
            return dialgaShell(p)
        }, gloss: 0.7, shininess: 80)
        return EggDesign(surface: surface, back: { canvas, f in
            for side in [-1.0, 1.0] {
                for (k, ey) in [0.5, 0.15, -0.2].enumerated() {
                    let (x, y) = f.pixel(side * EggProfile.radius(ey) * 0.85, ey)
                    let len = 9.0 - Double(k) * 1.5
                    canvas.polygon([(x, y - 3.5), (x + side * len, y - 5 + sin(f.phase + Double(k)) * 0.8), (x + side * 2, y + 2.5)],
                                   k == 0 ? dLight : dSteel)
                }
            }
        }, outline: rgb(0x16244A))
    }

    /// Armor plates of blue steel, its crest on top, the diamond glowing; the Adamant Orb floats beside it.
    static var dialgaAdamant: EggDesign {
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let tone = EggDesigns.hash(EggDesigns.face(armorPlanes, p), 0, 0, seed: 91)
            return tone < 0.5 ? dSteel.mixed(with: dDeep, (0.5 - tone) * 0.9) : dSteel.mixed(with: dLight, (tone - 0.5) * 1.1)
        }, gloss: 0.8, shininess: 80)
        surface.solid = { o, dir in EggDesigns.enter(armorPlanes, o, dir) }
        surface.emission = { p in chestDiamond(p, pulse: max(0, sin(p.phase * 2))) }
        return EggDesign(surface: surface, front: { canvas, f in
            let (tx, ty) = f.pixel(0, 0.9)
            canvas.polygon([(tx - 7, ty + 3), (tx - 3, ty - 4), (tx, ty - 10), (tx + 3, ty - 4), (tx + 7, ty + 3)], dLight)
            canvas.polygon([(tx - 2, ty), (tx, ty - 7), (tx + 2, ty)], ridge)
            let bob = 2 * sin(f.phase)
            let (ox, oy) = f.pixel(0.95, 0.75)
            canvas.ball(ox + 2, oy + bob, 4.2, rgb(0xA9C2E8), gloss: 0.8)
            canvas.ball(ox + 2, oy + bob, 2.2, rgb(0xDDEBFF), gloss: 0.9)
        }, outline: rgb(0x16244A))
    }

    // MARK: Palkia

    static let pearl = rgb(0xF8F0F7), pearlShade = rgb(0xDCC5DB), pinkS = rgb(0xE07AB2), pinkD = rgb(0xB24C8E), space = rgb(0x7C67D6)

    static func palkiaShell(_ p: EggSurfacePoint) -> C {
        let (a, y) = EggDesigns.front(p)
        for side in [-1.0, 1.0] {
            let dx = a - side * 0.4, dy = y - 0.2
            let d = (dx * dx + dy * dy).squareRoot()
            if d < 0.13 {
                if d > 0.105 { return pinkD }
                let light = max(0, 1 - ((dx + 0.04) * (dx + 0.04) + (dy - 0.04) * (dy - 0.04)).squareRoot() / 0.08)
                return rgb(0xF4C6E2).mixed(with: .white, 0.15 + light * 0.75)
            }
        }
        for (height, bend) in [(0.18, 0.12), (-0.35, 0.1)] {
            let band = height + bend * cos(a * 2.4)
            let d = abs(y - band)
            if d < 0.055 { return d < 0.03 ? pinkS : pinkD }
        }
        let tint = EggDesigns.hue(0.83 + p.normal.x * 0.18 + p.yaw * 0.08).mixed(with: .white, 0.84)
        return pearl.mixed(with: tint, 0.6).mixed(with: pearlShade, EggLight.smoothstep(0.2, -1, p.y) * 0.5)
    }

    static func shoulderPearls(_ canvas: inout EggCanvas, _ f: EggFrame) {
        for side in [-1.0, 1.0] {
            let (x, y) = f.pixel(side * EggProfile.radius(-0.1) * 0.98, -0.1)
            let glow = 0.5 + 0.5 * sin(f.phase * 2 + side)
            canvas.ball(x, y, 4.8, pinkD, gloss: 0.3)
            canvas.ball(x, y, 3.8, rgb(0xF6D0E8).mixed(with: .white, glow * 0.45), gloss: 0.9)
        }
    }

    /// Pearl, iridescent as it turns, Palkia's pink lines across it and its two pearls at the shoulders, glowing.
    static var palkiaPearls: EggDesign {
        let surface = EggSurface(albedo: palkiaShell, gloss: 0.85, shininess: 70)
        return EggDesign(surface: surface, front: { canvas, f in
            sparkles(&canvas, f, [(-0.4, 0.2), (0.4, 0.2), (0.0, -0.75)], rgb(0xFFE6F5))
        }, outline: rgb(0x6A2D57))
    }

    /// Space bends around it in a grid; Spacial Rend tears the air in two bright slashes.
    static var palkiaRend: EggDesign {
        let surface = EggSurface(albedo: palkiaShell, gloss: 0.85, shininess: 70)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.05)
            for py in 0..<canvas.size {
                for px in 0..<canvas.size {
                    let x = Double(px) + 0.5 - cx, y = Double(py) + 0.5 - cy
                    let a = atan2(y, x), d = (x * x / (29 * 29) + y * y / (27 * 27)).squareRoot()
                    let edge = 1 + 0.06 * sin(a * 7 + f.phase * 2)
                    guard d < edge else { continue }
                    if d > edge - 0.07 { canvas.set(px, py, rgb(0xD9B8F0)); continue }
                    var c = space.mixed(with: rgb(0x2A1F5C), 1 - d * 0.6)
                    let star = EggDesigns.hash(px, py, 0, seed: 71)
                    if star > 0.965 { c = star > 0.985 && sin(f.phase * 2 + star * 40) > 0 ? .white : rgb(0xC8B8FF) }
                    canvas.set(px, py, c)
                }
            }
        }, front: { canvas, f in
            for k in 0..<2 {
                let t = (f.t * 2 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                guard t < 0.45 else { continue }
                let grow = min(1, t / 0.2)
                let (x0, y0): (Double, Double) = k == 0 ? (8, 14) : (56, 18)
                let (x1, y1): (Double, Double) = k == 0 ? (24, 54) : (40, 58)
                let xe = x0 + (x1 - x0) * grow, ye = y0 + (y1 - y0) * grow
                EggDesigns.streak(&canvas, from: (x0, y0), to: (xe, ye), rgb(0xFFD6EE), behind: false)
                EggDesigns.streak(&canvas, from: (x0 + 1, y0), to: (xe + 1, ye), .white, behind: false)
            }
        }, outline: rgb(0x6A2D57))
    }

    /// The Lustrous Orb floating over it, glowing; water circling it.
    static var palkiaOrb: EggDesign {
        let surface = EggSurface(albedo: palkiaShell, gloss: 0.85, shininess: 70)
        func water(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for step in 0..<90 {
                let s = Double(step) / 90
                let angle = f.phase + s * 2 * .pi
                let point = around(f, angle, -0.3 + 0.12 * sin(s * 4 * .pi), out: 0.16)
                guard point.near == near else { continue }
                canvas.ball(point.x, point.y, 1.5, step.isMultiple(of: 9) ? .white : rgb(0x7FB8F0), gloss: 0.4)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in water(&canvas, f, near: false) }, front: { canvas, f in
            water(&canvas, f, near: true)
            let bob = 1.5 * sin(f.phase)
            let (ox, oy) = f.pixel(0, 1.12)
            canvas.ball(ox, oy - 3 + bob, 5, rgb(0xE9A6CF), gloss: 0.9)
            canvas.ball(ox - 1.5, oy - 4.5 + bob, 1.8, rgb(0xFFF0F8), gloss: 0)
            sparkles(&canvas, f, [(-0.35, 1.2), (0.38, 1.05)], rgb(0xFFE6F5))
        }, outline: rgb(0x6A2D57))
    }

    /// A pearl resting in an open shell, pearls around it, bubbles rising.
    static var palkiaOyster: EggDesign {
        let surface = EggSurface(albedo: palkiaShell, gloss: 0.85, shininess: 70)
        let shellPink = rgb(0xF1C9DD), shellRidge = rgb(0xD596B9)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.55)
            let open = 0.04 * sin(f.phase)
            canvas.fill(cx - 30, cy - 34, cx + 30, cy + 2) { x, y in
                let dx = x - cx, dy = cy - y
                let a = atan2(dy, dx), r = (dx * dx + dy * dy).squareRoot()
                guard a > 0.25 + open, a < .pi - 0.25 - open, r < 29 - 2 * abs(sin(a * 9)) else { return nil }
                return abs(sin(a * 9)) < 0.18 ? shellRidge : shellPink.mixed(with: .white, (1 - r / 29) * 0.4)
            }
            for i in 0..<4 {
                let t = (f.t + h(i, 1, 66)).truncatingRemainder(dividingBy: 1)
                let x = 12 + h(i, 0, 66) * 40, y = 50 - t * 44
                canvas.fill(x - 2, y - 2, x + 2, y + 2) { px, py in
                    let d = ((px - x) * (px - x) + (py - y) * (py - y)).squareRoot()
                    return d < 1.5 && d > 0.5 ? rgb(0xF7E4F0) : nil
                }
            }
        }, front: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.88)
            canvas.fill(cx - 28, cy - 4, cx + 28, cy + 6) { x, y in
                let dx = (x - cx) / 28, dy = (y - cy) / 6
                guard dx * dx + dy * dy < 1, y > cy - 1 + 3 * dx * dx else { return nil }
                return abs(sin(dx * 9)) < 0.25 ? shellRidge : shellPink
            }
            for (k, x) in [-22.0, -15, 16, 23].enumerated() {
                canvas.ball(cx + x, cy + 1 - Double(k % 2), 1.8, pearl, gloss: 0.9)
            }
        }, outline: rgb(0x6A2D57))
    }

    // MARK: Giratina

    static let gGray = rgb(0x73737F), gDark = rgb(0x3B3A46), gBlack = rgb(0x17151D), gGold = rgb(0xE8C05A), gRed = rgb(0xC4303A)

    static func giratinaShell(_ p: EggSurfacePoint) -> C {
        let (a, y) = EggDesigns.front(p)
        for height in [0.32, -0.02] {
            let band = height + 0.05 * abs(sin(a * 7))
            if abs(y - band) < 0.06 { return gGold.mixed(with: .white, y > band ? 0.2 : 0) }
            if abs(y - band + 0.1) < 0.025 { return gRed }
        }
        return gGray.mixed(with: gDark, EggLight.smoothstep(0.5, -0.9, p.y))
    }

    /// Shadow wings: long black ribs fanned out at its sides, red spikes at their ends, beating slowly.
    static func shadowWings(_ canvas: inout EggCanvas, _ f: EggFrame, ribs: Int, length: Double) {
        let beat = sin(f.phase) * 0.25
        for side in [-1.0, 1.0] {
            let (rx, ry) = f.pixel(side * 0.5, 0.35)
            for k in 0..<ribs {
                let spread = 1.25 - Double(k) * 0.42 + beat
                let angle = side > 0 ? spread : .pi - spread
                let len = length - Double(k) * 2
                let tx = rx + cos(angle) * len, ty = ry - sin(angle) * len
                let nx = sin(angle) * 2.2, ny = cos(angle) * 2.2
                canvas.polygon([(rx + nx, ry + ny), (tx, ty), (rx - nx, ry - ny)], gBlack, shade: false)
                canvas.polygon([(tx - nx * 0.6, ty - ny * 0.6), (tx + cos(angle) * 4, ty - sin(angle) * 4), (tx + nx * 0.6, ty + ny * 0.6)], gRed)
            }
        }
    }

    static var giratinaWings: EggDesign {
        let surface = EggSurface(albedo: giratinaShell, gloss: 0.5)
        return EggDesign(surface: surface, back: { canvas, f in
            let beat = sin(f.phase) * 2.5
            for side in [-1.0, 1.0] {
                let (rx, ry) = f.pixel(side * 0.55, 0.45)
                let tip = (rx + side * 27, ry - 12 + beat), mid = (rx + side * 20, ry + 6 + beat * 0.6), low = (rx + side * 10, ry + 16)
                canvas.polygon([(rx, ry - 3), tip, mid, (rx + side * 14, ry + 8), low, (rx, ry + 10)], gBlack, shade: false)
                for (k, s) in [0.25, 0.5, 0.75].enumerated() {
                    let x = rx + (tip.0 - rx) * s, y = ry - 3 + (tip.1 - ry + 3) * s
                    canvas.polygon([(x - 2, y + 1), (x + side * 1, y - 5 - Double(k)), (x + 2, y + 1)], gRed)
                }
                canvas.line(rx, ry - 2, tip.0, tip.1, width: 1.2, gGray)
                canvas.line(rx, ry, mid.0, mid.1, width: 1, gDark)
            }
        }, outline: rgb(0x0B0A0F))
    }

    /// Its foot dissolving into the Distortion World; rocks drift up and around it; a dark rift below.
    static var giratinaDistortion: EggDesign {
        var surface = EggSurface(albedo: giratinaShell, gloss: 0.5)
        surface.keep = { p in
            let edge = -0.74 + 0.1 * sin(Double(p.px) * 0.8)
            if p.y < edge { return false }
            if p.y < -0.42 { return (p.px + p.py).isMultiple(of: 2) || p.y > -0.5 }
            return true
        }
        func rocks(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for i in 0..<5 {
                let angle = f.phase * 0.5 + Double(i) * 1.26
                let point = around(f, angle, -0.6 + 0.3 * Double(i % 3) + 0.08 * sin(f.phase + Double(i)), out: 0.3)
                guard point.near == near else { continue }
                let s = 2.0 + Double(i % 2)
                canvas.polygon([(point.x - s, point.y), (point.x - s * 0.3, point.y - s), (point.x + s, point.y - s * 0.4),
                                (point.x + s * 0.6, point.y + s * 0.8)], i.isMultiple(of: 2) ? gGray : gDark)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.95)
            canvas.ellipse(cx, cy + 1, 22, 4.5, gBlack, flat: true)
            canvas.ellipse(cx, cy + 1, 15, 2.6, rgb(0x3A1E36), flat: true)
            for i in 0..<3 {
                let t = (f.t + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                canvas.flame(baseX: cx - 14 + Double(i) * 14, baseY: cy - t * 30, height: 7, width: 2.4, lean: 0.2 * sin(t * 6),
                             outer: gBlack, middle: gDark, core: rgb(0x6A4A70))
            }
            rocks(&canvas, f, near: false)
        }, front: { canvas, f in rocks(&canvas, f, near: true) }, outline: rgb(0x0B0A0F))
    }

    /// Origin Forme: black, its gold headplate on top, six shadow tendrils waving out behind, red-tipped.
    static var giratinaOrigin: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            if abs(y - (0.05 + 0.04 * abs(sin(a * 6)))) < 0.035 { return gRed }
            if abs(y + 0.4) < 0.03 { return gRed }
            return gDark.mixed(with: gBlack, EggLight.smoothstep(0.6, -0.8, p.y) * 0.7)
        }, gloss: 0.5)
        return EggDesign(surface: surface, back: { canvas, f in
            for k in 0..<6 {
                let side: Double = k < 3 ? -1 : 1
                let base = Double(k % 3)
                let (bx, by) = f.pixel(side * 0.45, 0.4 - base * 0.35)
                let height = 22 - base * 3 + 2 * sin(f.phase * 2 + Double(k))
                let lean = side * (0.5 + base * 0.32) + 0.08 * sin(f.phase + Double(k))
                canvas.flame(baseX: bx, baseY: by, height: height, width: 6, lean: lean,
                             outer: gBlack, middle: rgb(0x2A2433), core: rgb(0x3E3349))
                canvas.ball(bx + lean * height, by - height, 1.5, gRed, gloss: 0.4)
            }
        }, front: { canvas, f in
            let (tx, ty) = f.pixel(0, 0.86)
            canvas.polygon([(tx - 10, ty + 3), (tx - 8, ty - 4), (tx - 4, ty), (tx, ty - 7), (tx + 4, ty), (tx + 8, ty - 4), (tx + 10, ty + 3)], gGold)
            canvas.ball(tx, ty - 1, 1.6, gRed, gloss: 0.6)
        }, outline: rgb(0x0B0A0F))
    }

    // MARK: Arceus

    static let aWhite = rgb(0xFBF9F1), aCream = rgb(0xEAE2CB), aGray = rgb(0x9C9784), aGold = rgb(0xF2C232), aGoldDark = rgb(0xB8891A)

    static func arceusShell(_ p: EggSurfacePoint) -> C {
        let edge = -0.42 + 0.06 * sin(p.angle * 6)
        if p.y < edge {
            if p.y > edge - 0.07 { return aGold }
            return aGray.mixed(with: aCream, 0.25)
        }
        return aWhite.mixed(with: aCream, EggLight.smoothstep(0.5, -0.4, p.y) * 0.8)
    }

    static let plateColors: [C] = PokemonType.allCases.map { EggDesigns.color($0) }

    /// The golden wheel around it, its back half behind the egg; four jewels ride it round.
    static func wheel(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool, jewels: Bool) {
        for step in 0..<200 {
            let a = Double(step) / 200 * 2 * .pi
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 28, ry: 8, tilt: -0.08, at: -0.05)
            canvas.ball(x, y, 2.3, near ? aGold : aGoldDark, gloss: 0.6)
        }
        guard jewels else { return }
        for k in 0..<4 {
            let a = f.phase * 0.5 + Double(k) * .pi / 2
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 28, ry: 8, tilt: -0.08, at: -0.05)
            canvas.ball(x, y, 3, [EggDesigns.color(.fire), EggDesigns.color(.water), EggDesigns.color(.grass), EggDesigns.color(.electric)][k], gloss: 0.8)
        }
    }

    static var arceusWheel: EggDesign {
        let surface = EggSurface(albedo: arceusShell, gloss: 0.5)
        return EggDesign(surface: surface, back: { canvas, f in wheel(&canvas, f, near: false, jewels: true) },
                         front: { canvas, f in wheel(&canvas, f, near: true, jewels: true) }, outline: rgb(0x5E4A12))
    }

    /// Its eighteen Plates circle it, each its type's color.
    static var arceusPlates: EggDesign {
        let surface = EggSurface(albedo: arceusShell, gloss: 0.5)
        func plates(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for k in 0..<18 {
                let a = f.phase * 0.5 + Double(k) * 2 * .pi / 18
                guard (sin(a) > 0) == near else { continue }
                let (x, y) = ringPoint(f, a, rx: 28, ry: 9, tilt: -0.1, at: 0)
                let w = 1.3 + 1.0 * abs(cos(a)) * 0 + (near ? 0.6 : 0)
                canvas.fill(x - w, y - 2.2, x + w, y + 2.2) { _, py in plateColors[k].mixed(with: .white, py < y - 1 ? 0.35 : 0) }
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in plates(&canvas, f, near: false) },
                         front: { canvas, f in plates(&canvas, f, near: true) }, outline: rgb(0x5E4A12))
    }

    /// Judgment: light rays turning behind it, the golden wheel, orbs of every type's color raining down.
    static var arceusJudgment: EggDesign {
        let surface = EggSurface(albedo: arceusShell, gloss: 0.5)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.1)
            for k in 0..<16 {
                let a = Double(k) / 16 * 2 * .pi + f.phase / 8
                let long: Double = k.isMultiple(of: 2) ? 31 : 24
                EggDesigns.streak(&canvas, from: (cx + cos(a) * 20, cy + sin(a) * 24), to: (cx + cos(a) * long, cy + sin(a) * (long + 4)),
                                  k.isMultiple(of: 2) ? rgb(0xFFE79A) : rgb(0xFFF6D6), behind: true)
            }
            wheel(&canvas, f, near: false, jewels: false)
        }, front: { canvas, f in
            wheel(&canvas, f, near: true, jewels: false)
            falling(&canvas, f, count: 6, seed: 931, speed: 1, sway: 1) { c, x, y, i, _ in
                guard c.isEmpty(Int(x), Int(y)) else { return }
                c.ball(x, y, 1.8, plateColors[(i * 5) % 18], gloss: 0.7)
                EggDesigns.light(&c, x - 0.5, y - 0.5, .white, behind: false)
            }
        }, outline: rgb(0x5E4A12))
    }

    // MARK: Dialga, second round

    static let timeCyan = rgb(0x8AF3FF), timeTeal = rgb(0x2FB8E0), steelGlass = rgb(0xD3E5FB)

    /// Dialga's fins, fanned behind its top: steel plates edged with a line of cyan.
    static func dialgaFins(_ canvas: inout EggCanvas, _ f: EggFrame) {
        for (k, angle) in [0.95, 1.35, 1.8, 2.2].enumerated() {
            let (bx, by) = rim(f, angle, out: -0.1)
            let (tx, ty) = rim(f, angle, out: k == 1 || k == 2 ? 0.46 : 0.34)
            let nx = -(ty - by), ny = tx - bx, l = max(1, (nx * nx + ny * ny).squareRoot())
            let sway = 0.6 * sin(f.phase + Double(k))
            canvas.polygon([(bx + nx / l * 4.5, by + ny / l * 4.5), (tx + sway, ty), (bx - nx / l * 4.5, by - ny / l * 4.5)],
                           k.isMultiple(of: 2) ? dLight : dSteel.mixed(with: dLight, 0.4))
            canvas.line(bx, by, tx + sway, ty, width: 0.9, timeCyan)
        }
    }

    /// An hourglass of blue glass in a steel frame: the sand of time glows as it pours from the top bulb to the bottom.
    static var dialgaHourglass: EggDesign {
        let waist = -0.04
        func sand(_ p: EggSurfacePoint) -> Double? {
            let (a, _) = EggDesigns.front(p)
            if abs(a) < 0.04, p.y < waist + 0.06, p.y > -0.6 { return 1 }
            if p.y > waist, p.y < waist + 0.34 - 0.2 * max(0, 1 - abs(a) / 0.28) { return 0.75 }
            if p.y < -0.56 + 0.2 * max(0, 1 - abs(a) / 0.5) { return 0.6 }
            return nil
        }
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let ry: Double = 2 * p.normal.z * p.normal.y
            return steelGlass.mixed(with: dSteel, 0.2 + 0.35 * EggLight.smoothstep(0.35, -0.6, ry))
        }, gloss: 0.95, shininess: 90)
        surface.silhouette = { y, _ in 1 - 0.46 * exp(-pow((y - waist) / 0.17, 2)) }
        surface.emission = { (p: EggSurfacePoint) -> C? in
            guard let level = sand(p) else { return nil }
            let shift: Double = level == 1 ? p.phase / (2 * .pi) * 12 : 0
            let grain = EggLight.noise(p.angle * 10 + 3, p.y * 24 + shift, periodY: 12)
            let c = grain > 0.62 ? timeCyan.mixed(with: .white, 0.35) : grain > 0.35 ? timeCyan : timeTeal
            return c.mixed(with: dSteel, (1 - level) * 0.5)
        }
        return EggDesign(surface: surface, back: { canvas, f in
            for i in 0..<6 {
                let t = (f.t + h(i, 1, 141)).truncatingRemainder(dividingBy: 1)
                let x = 8 + h(i, 0, 141) * 48, y = 58 - t * 54
                EggDesigns.star(&canvas, x, y, t > 0.3 && t < 0.7 ? 2 : 1, timeCyan, behind: true)
            }
        }, front: { canvas, f in
            let (cx, top) = f.pixel(0, 0.84), (_, bottom) = f.pixel(0, -0.9)
            for side in [-1.0, 1.0] {
                canvas.line(cx + side * 17, top + 1, cx + side * 17, bottom - 1, width: 2.4, dSteel)
                canvas.line(cx + side * 16.6, top + 2, cx + side * 16.6, bottom - 2, width: 0.9, dLight)
            }
            canvas.ellipse(cx, top, 19, 3.6, dSteel.mixed(with: dLight, 0.3), gloss: 0.7)
            canvas.ellipse(cx, bottom, 19, 3.6, dSteel.mixed(with: dLight, 0.2), gloss: 0.7)
            canvas.polygon([(cx, top - 9), (cx + 3.5, top - 4), (cx, top + 0.5), (cx - 3.5, top - 4)], gem)
            EggDesigns.light(&canvas, cx - 1, top - 5, .white, behind: false)
        }, outline: rgb(0x16244A))
    }

    /// Roar of Time: lines of cyan light run out from its diamond across the steel in waves, its fins rise behind it,
    /// shock rings spread around it.
    static var dialgaRoar: EggDesign {
        var surface = EggSurface(albedo: dialgaShell, gloss: 0.8, shininess: 85)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            if let diamond = chestDiamond(p, pulse: max(0, sin(p.phase * 2))) { return diamond }
            let (a, y) = EggDesigns.front(p)
            guard y < 0.72, y > -0.85 else { return nil }
            var vein = false
            for c in [-0.42, -0.2, 0.2, 0.42] where abs(a - c * (1 - 0.35 * y * y) - 0.04 * sin(y * 5 + c * 9)) < 0.022 { vein = true }
            if abs(y - (0.42 - abs(a) * 0.6)) < 0.02, abs(a) < 0.5 { vein = true }
            guard vein else { return nil }
            let wave = 0.5 + 0.5 * sin(y * 10 - p.phase * 3)
            return timeTeal.mixed(with: timeCyan, wave).mixed(with: .white, wave > 0.85 ? 0.45 : 0)
        }
        return EggDesign(surface: surface, back: { canvas, f in dialgaFins(&canvas, f) },
                         outline: rgb(0x16244A), glow: { canvas, f in
            let (cx, cy) = f.pixel(0, 0)
            for k in 0..<2 {
                let t = (f.t + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                let rx = 19 + t * 12, ry = 25 + t * 8
                for step in 0..<160 {
                    let a = Double(step) / 160 * 2 * .pi
                    EggDesigns.light(&canvas, cx + cos(a) * rx, cy + sin(a) * ry, t < 0.5 ? timeCyan : timeTeal, behind: true)
                }
            }
        })
    }

    /// One gear (center, radius, teeth, turn): its color at an offset from its center, or nil off it.
    static func gear(_ dx: Double, _ dy: Double, radius R: Double, teeth: Int, turn: Double, _ body: C) -> C? {
        let r = (dx * dx + dy * dy).squareRoot()
        guard r < R * 1.2 else { return nil }
        let angle = atan2(dy, dx) - turn
        let tooth = cos(angle * Double(teeth)) > 0
        guard r < (tooth ? R * 1.18 : R) else { return nil }
        if r < R * 0.2 { return dDeep }
        if r < R * 0.32 { return ridge }
        if r > R * 0.4, r < R * 0.76, abs(sin(angle * 2)) > 0.62 { return rgb(0x0F1830) }
        return r > R * 0.84 ? body.mixed(with: dDeep, 0.25) : body
    }

    /// A window in its steel onto clockwork: three gears turning together, the middle one's axle glowing.
    static var dialgaClockwork: EggDesign {
        let gears: [(x: Double, y: Double, r: Double, teeth: Int, speed: Double, color: C)] = [
            (-0.12, 0.09, 0.27, 9, 1, rgb(0xDCE5F3)), (0.23, -0.17, 0.19, 6, -1.5, gem.mixed(with: dLight, 0.4))]
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            let r = (a * a + y * y).squareRoot()
            if r < 0.52 {
                var c = rgb(0x111B36)
                for g in gears {
                    if let gc = gear(a - g.x, y - g.y, radius: g.r, teeth: g.teeth, turn: p.phase * g.speed / 2, g.color) { c = gc; break }
                }
                if abs(a + y - 0.2) < 0.04 { c = c.mixed(with: .white, 0.35) }
                return c
            }
            if r < 0.59 {
                let rivet = abs((atan2(a, y) / (.pi / 6)).rounded() * (.pi / 6) - atan2(a, y)) * r < 0.02
                return rivet ? .white : ridge.mixed(with: dSteel, 0.2)
            }
            if abs(abs(y) - 0.6) < 0.02 { return dDeep }
            return dialgaShell(p)
        }, gloss: 0.85, shininess: 85)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            let (a, y) = EggDesigns.front(p)
            let d = ((a + 0.12) * (a + 0.12) + (y - 0.09) * (y - 0.09)).squareRoot()
            return d < 0.05 ? timeCyan.mixed(with: .white, 0.3 + 0.4 * max(0, sin(p.phase * 2))) : nil
        }
        return EggDesign(surface: surface, back: { canvas, f in dialgaFins(&canvas, f) }, outline: rgb(0x16244A))
    }

    // MARK: Arceus, second round

    static func goldMetal(_ p: EggSurfacePoint) -> C {
        let ry: Double = 2 * p.normal.z * p.normal.y
        let light = rgb(0xFFF0B5), mid = rgb(0xF0BF3C), deep = rgb(0xA06C14)
        return ry > 0.05 ? light.mixed(with: mid, max(0, 0.65 - ry * 0.6)) : mid.mixed(with: deep, EggLight.smoothstep(0.05, -0.8, ry))
    }

    /// Arceus's golden wheel around its middle, thin, four jewels set at its quarters, turning slowly.
    static func goldenWheel(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool, jewels: (Int, Double) -> C) {
        let turn = f.phase / 4
        for step in 0..<240 {
            let a = Double(step) / 240 * 2 * .pi
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 27, ry: 7.5, tilt: -0.1, at: -0.08)
            canvas.ball(x, y, 1.5, near ? rgb(0xF6CB45) : rgb(0xB8891A), gloss: 0.7)
        }
        for k in 0..<4 {
            let a = turn + Double(k) * .pi / 2
            guard (sin(a) > 0) == near else { continue }
            let (x, y) = ringPoint(f, a, rx: 27, ry: 7.5, tilt: -0.1, at: -0.08)
            canvas.polygon([(x, y - 5), (x + 3, y), (x, y + 4), (x - 3, y)], rgb(0xF6CB45))
            canvas.ball(x, y - 0.5, 2, jewels(k, f.t), gloss: 0.9)
        }
    }

    static func goldBand(_ p: EggSurfacePoint) -> Bool {
        let edge = -0.5 + 0.035 * abs(sin(p.angle * 8))
        return abs(p.y - edge) < 0.035
    }

    /// Arceus's cross-wheel on the front: a gold ring, four spokes, a jewel where each meets it.
    static func crossWheel(_ p: EggSurfacePoint) -> (gold: Bool, jewel: Int?) {
        let (a, y0) = EggDesigns.front(p)
        let y = y0 + 0.04
        for k in 0..<4 {
            let ang = Double(k) * .pi / 2
            let dx = a - sin(ang) * 0.36, dy = y - cos(ang) * 0.36
            if dx * dx + dy * dy < 0.065 * 0.065 { return (false, k) }
        }
        let r = (a * a + y * y).squareRoot()
        if abs(r - 0.36) < 0.03 { return (true, nil) }
        if r < 0.36, abs(a) < 0.022 || abs(y) < 0.022 { return (true, nil) }
        if r < 0.07 { return (true, nil) }
        return (false, nil)
    }

    static func porcelain(_ p: EggSurfacePoint) -> C {
        let sheen = EggDesigns.hue(p.angle * 0.25 + p.y * 0.35 + p.yaw * 0.6).mixed(with: .white, 0.88)
        return aWhite.mixed(with: sheen, 0.7).mixed(with: aCream, EggLight.smoothstep(0.2, -1, p.y) * 0.45)
    }

    /// Divine light: iridescent porcelain, the gold cross-wheel catching a gleam that sweeps across it, rays turning
    /// behind, a halo over it.
    static var arceusDivine: EggDesign {
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            goldBand(p) ? goldMetal(p) : porcelain(p)
        }, gloss: 0.7, shininess: 70)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            guard goldBand(p) else { return nil }
            let sweep = (p.angle - p.phase + 20 * .pi).truncatingRemainder(dividingBy: 2 * .pi)
            return sweep < 0.25 ? rgb(0xFFFBE6) : nil
        }
        let rainbow: (Int, Double) -> C = { k, t in EggDesigns.hue(Double(k) / 4 + t).mixed(with: .white, 0.3) }
        return EggDesign(surface: surface, back: { canvas, f in
            aura(&canvas, f, reach: 0.07, [rgb(0xFFF6D0), rgb(0xFFE38A)], wobble: 0.15)
            goldenWheel(&canvas, f, near: false, jewels: rainbow)
        }, front: { canvas, f in
            goldenWheel(&canvas, f, near: true, jewels: rainbow)
            let (hx, hy) = f.pixel(0, 1.12)
            for step in 0..<70 {
                let a = Double(step) / 70 * 2 * .pi
                canvas.ball(hx + cos(a) * 9, hy + sin(a) * 2.4 + sin(f.phase) * 0.8, 0.9, sin(a) > 0 ? rgb(0xFFD65A) : rgb(0xE0A92A), gloss: 0)
            }
            sparkles(&canvas, f, [(-0.85, 0.55), (0.9, 0.2), (-0.6, -0.95), (0.7, -0.75), (0.15, 1.3)], rgb(0xFFF3C4))
        }, outline: rgb(0x7A5A10), glow: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.05)
            for k in 0..<16 {
                let a = Double(k) / 16 * 2 * .pi + f.phase / 8
                let long: Double = k.isMultiple(of: 2) ? 32 : 26
                EggDesigns.streak(&canvas, from: (cx + cos(a) * 21, cy + sin(a) * 26), to: (cx + cos(a) * long, cy + sin(a) * (long + 3)),
                                  k.isMultiple(of: 2) ? rgb(0xFFE38A) : rgb(0xFFF6D6), behind: true)
            }
        })
    }

    /// The egg Arceus hatched from, in the chaos before the world: gold cracked with light, the chaos whirling around
    /// it, the three orbs of what it would create circling it.
    static var arceusChaos: EggDesign {
        func crack(_ p: EggSurfacePoint) -> (edge: Double, width: Double) {
            let c = EggDesigns.cells(p.x * 2.6 + 5, p.y * 2.6, p.z * 2.6)
            return (c.second - c.near, 0.045 + 0.02 * sin(p.phase * 2))
        }
        var surface = EggSurface(albedo: goldMetal, gloss: 0.85, shininess: 80)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            let (edge, width) = crack(p)
            guard edge < width else { return nil }
            return edge < width * 0.45 ? .white : rgb(0xFFF1B0)
        }
        func chaos(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            let tones = [rgb(0x3B2470), rgb(0x6A2C86), rgb(0x1F5F78), rgb(0x8E3A72)]
            for band in 0..<4 {
                for step in 0..<70 {
                    let s = Double(step) / 70
                    let angle = -f.phase + Double(band) * 1.57 + s * 4.2
                    let point = around(f, angle, -0.85 + Double(band) * 0.5 + s * 0.4, out: 0.18 + 0.14 * s)
                    guard point.near == near else { continue }
                    let tone = tones[(band + step / 10) % tones.count]
                    canvas.ball(point.x, point.y, 0.7 + 1.2 * sin(s * .pi), near ? tone.mixed(with: .white, 0.15) : tone, gloss: 0)
                }
            }
        }
        let orbs = [rgb(0xA9C2E8), rgb(0xEBA6CF), rgb(0xD8B14A)]
        func orbit(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for k in 0..<3 {
                let a = f.phase + Double(k) * 2 * .pi / 3
                guard (sin(a) > 0) == near else { continue }
                let (x, y) = ringPoint(f, a, rx: 27, ry: 8, tilt: -0.15, at: 0.15)
                canvas.ball(x, y, near ? 3 : 2.4, orbs[k], gloss: 0.9)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in chaos(&canvas, f, near: false); orbit(&canvas, f, near: false) },
                         front: { canvas, f in chaos(&canvas, f, near: true); orbit(&canvas, f, near: true) },
                         outline: rgb(0x5E3E0A))
    }

    static func plate(_ canvas: inout EggCanvas, _ x: Double, _ y: Double, angle: Double, w: Double, h: Double, _ c: C) {
        let (s, co) = (sin(angle), cos(angle))
        let corners: [(Double, Double)] = [(-w, -h), (w, -h), (w, h), (-w, h)]
        canvas.polygon(corners.map { (x + $0.0 * co - $0.1 * s, y + $0.0 * s + $0.1 * co) }, c)
    }

    /// The eighteen Plates in a ring of light behind it, framed in gold, turning slowly, one after another flaring.
    static var arceusMandala: EggDesign {
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            goldBand(p) ? goldMetal(p) : porcelain(p)
        }, gloss: 0.7, shininess: 70)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.02)
            let lit = EggDesigns.loopFrame(f.t) * 18 / 24
            for step in 0..<220 {
                let a = Double(step) / 220 * 2 * .pi
                canvas.ball(cx + cos(a) * 27, cy + sin(a) * 27, 0.7, rgb(0xE8B93A), gloss: 0)
            }
            for k in 0..<18 {
                let a = Double(k) / 18 * 2 * .pi + f.phase / 9
                let x = cx + cos(a) * 27, y = cy + sin(a) * 27
                plate(&canvas, x, y, angle: a + .pi / 2, w: 2.6, h: 3.8, rgb(0xE8B93A))
                plate(&canvas, x, y, angle: a + .pi / 2, w: 1.7, h: 2.9, plateColors[k].mixed(with: .white, k == lit ? 0.55 : 0))
            }
            goldenWheel(&canvas, f, near: false) { k, _ in plateColors[k * 4] }
        }, front: { canvas, f in
            goldenWheel(&canvas, f, near: true) { k, _ in plateColors[k * 4] }
        }, outline: rgb(0x7A5A10), glow: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.02)
            for k in 0..<18 {
                let a = Double(k) / 18 * 2 * .pi + f.phase / 9 + .pi / 18
                EggDesigns.streak(&canvas, from: (cx + cos(a) * 21, cy + sin(a) * 25), to: (cx + cos(a) * 25, cy + sin(a) * 25.5),
                                  rgb(0xFFF1C2), behind: true)
            }
        })
    }

    static var all: [(key: String, design: EggDesign)] { [
        ("artikodin-a", articunoPlumage), ("artikodin-b", articunoTail), ("artikodin-c", articunoBlizzard),
        ("lugia-a", lugiaGuardian), ("lugia-b", lugiaAeroblast), ("lugia-c", lugiaSilverWing),
        ("suicune-a", suicunePure), ("suicune-b", suicuneAurora), ("suicune-c", suicuneCrystal),
        ("mewtwo-a", mewtwoAura), ("mewtwo-b", mewtwoTank), ("mewtwo-c", mewtwoBarrier),
        ("dialga-a", dialgaDiamond), ("dialga-b", dialgaClock), ("dialga-c", dialgaAdamant),
        ("palkia-a", palkiaPearls), ("palkia-b", palkiaRend), ("palkia-c", palkiaOrb),
        ("giratina-a", giratinaWings), ("giratina-b", giratinaDistortion), ("giratina-c", giratinaOrigin),
        ("arceus-a", arceusWheel), ("arceus-b", arceusPlates), ("arceus-c", arceusJudgment),
        ("dialga-d", dialgaHourglass), ("dialga-e", dialgaRoar), ("dialga-f", dialgaClockwork),
        ("arceus-d", arceusDivine), ("arceus-e", arceusChaos), ("arceus-f", arceusMandala),
    ] }
}

@MainActor
final class ZZLegendEggsTests: XCTestCase {
    private func gif(_ images: [CGImage], to url: URL) throws {
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, images.count, nil))
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for image in images {
            CGImageDestinationAddImage(dest, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: EggRenderer.frameDelay]] as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    func testRender() throws {
        guard let out = ProcessInfo.processInfo.environment["PTB_SHOT_DIR"] else { throw XCTSkip("no dir") }
        let only = ProcessInfo.processInfo.environment["PTB_ONLY"].map { Set($0.split(separator: ",").map(String.init)) }
        let refs: [(String, EggKind)] = [("ref-legendary", .tier(.legendary)), ("ref-ice", .type(.ice)), ("ref-psychic", .type(.psychic)),
                                         ("ref-dragon", .type(.dragon)), ("ref-ghost", .type(.ghost)), ("ref-flying", .type(.flying)),
                                         ("ref-fire", .type(.fire)), ("ref-electric", .type(.electric)), ("ref-fossil", .fossil),
                                         ("ref-halloween", .event(.halloween)), ("ref-christmas", .event(.christmas))]
        if ProcessInfo.processInfo.environment["PTB_REFS"] != nil {
            let scale = 3, cell = EggDesigns.pixels * scale, phases = [0, 6, 12, 18]
            let ctx = try XCTUnwrap(CGContext(data: nil, width: cell * phases.count, height: cell * refs.count,
                                              bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: cell * phases.count, height: cell * refs.count))
            ctx.interpolationQuality = .none
            for (row, ref) in refs.enumerated() {
                let images = (EggDesigns.idleFrames(ref.1) ?? []).compactMap { $0.image.cgImage(forProposedRect: nil, context: nil, hints: nil) }
                for (col, i) in phases.enumerated() where i < images.count {
                    ctx.draw(images[i], in: CGRect(x: col * cell, y: (refs.count - 1 - row) * cell, width: cell, height: cell))
                }
            }
            let png = try XCTUnwrap(NSBitmapImageRep(cgImage: try XCTUnwrap(ctx.makeImage())).representation(using: .png, properties: [:]))
            try png.write(to: URL(fileURLWithPath: out).appendingPathComponent("refs.png"))
        }
        if only == nil {
            for (key, kind) in refs {
                let frames = EggDesigns.idleFrames(kind) ?? []
                let images = frames.compactMap { $0.image.cgImage(forProposedRect: nil, context: nil, hints: nil) }
                try gif(images, to: URL(fileURLWithPath: out).appendingPathComponent("\(key).gif"))
            }
        }
        let source = ProcessInfo.processInfo.environment["PTB_REFINED"] != nil ? LegendEggs.refined : LegendEggs.all
        let list = source.filter { only == nil || only!.contains($0.key) }
        let scale = 3, cell = EggDesigns.pixels * scale, phases = [0, 6, 12, 18]
        let ctx = try XCTUnwrap(CGContext(data: nil, width: cell * phases.count, height: cell * max(1, list.count),
                                          bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(CGColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: cell * phases.count, height: cell * max(1, list.count)))
        ctx.interpolationQuality = .none
        for (row, item) in list.enumerated() {
            let images = (0..<EggRenderer.frameCount).compactMap {
                EggDesigns.render(item.design, phase: 2 * Double.pi * Double($0) / Double(EggRenderer.frameCount))
            }
            for (col, i) in phases.enumerated() where i < images.count {
                ctx.draw(images[i], in: CGRect(x: col * cell, y: (list.count - 1 - row) * cell, width: cell, height: cell))
            }
            try gif(images, to: URL(fileURLWithPath: out).appendingPathComponent("\(item.key).gif"))
        }
        let png = try XCTUnwrap(NSBitmapImageRep(cgImage: try XCTUnwrap(ctx.makeImage())).representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: out).appendingPathComponent("sheet.png"))
    }
}

// MARK: Refined (02/11): to the level of the best eggs, stronger colors, thicker things around them

extension LegendEggs {
    static func facets(_ n: EggVector, _ p: EggSurfacePoint) -> EggVector {
        EggLight.normalize(((n.x * 3).rounded() / 3, (n.y * 3).rounded() / 3, max(0.2, (n.z * 3).rounded() / 3)))
    }

    /// A tube in two colors by stretch (alternating every `chunk` points), one dark edge under all of it.
    static func bandTube(_ canvas: inout EggCanvas, _ points: [(Double, Double, Double)], _ a: C, _ b: C, chunk: Int, edge: C) {
        for (x, y, r) in points { canvas.ball(x, y, r + 0.9, edge, gloss: 0) }
        for (i, (x, y, r)) in points.enumerated() { canvas.ball(x, y, r, (i / chunk).isMultiple(of: 2) ? a : b, gloss: 0.3) }
    }

    static var articunoTail2: EggDesign {
        let snow = rgb(0xF4FBFF), light = rgb(0xA9DCF7), mid = rgb(0x5FA8E6), deep = rgb(0x2B63B0)
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let icicle: Double = 0.56 + 0.05 * sin(p.angle * 7) - 0.08 * max(0, sin(p.angle * 13))
            if p.y > icicle { return snow }
            return light.mixed(with: mid, EggLight.smoothstep(0.5, -0.3, p.y)).mixed(with: deep, EggLight.smoothstep(-0.3, -1, p.y) * 0.8)
        }, gloss: 0.8, shininess: 80)
        surface.normal = facets
        func tail(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            var points: [(Double, Double, Double)] = []
            for step in 0..<90 {
                let s = Double(step) / 90
                let angle: Double = -2.6 + s * 5.6 + f.phase
                let y: Double = -0.9 + s * 1.55 + 0.06 * sin(s * 14 - f.phase * 2)
                let point = around(f, angle, y, out: 0.12 + 0.14 * s)
                guard point.near == near else { continue }
                points.append((point.x, point.y, 3.3 - 1.9 * s + 0.55 * max(0, sin(s * 38))))
            }
            tube(&canvas, points, near ? rgb(0xC4E9FC) : light.mixed(with: mid, 0.45), edge: deep)
            guard near else { return }
            for (x, y, r) in points where r > 1.8 { EggDesigns.light(&canvas, x - r * 0.3, y - r * 0.5, .white, behind: false) }
        }
        return EggDesign(surface: surface, back: { canvas, f in tail(&canvas, f, near: false) }, front: { canvas, f in
            tail(&canvas, f, near: true)
            let (tx, ty) = f.pixel(0, 0.93)
            for k in -1...1 {
                let angle = .pi / 2 + Double(k) * 0.45 + 0.13 * sin(f.phase + Double(k) * 0.9)
                let len: Double = k == 0 ? 15 : 11
                canvas.ellipse(tx + cos(angle) * len / 2, ty - sin(angle) * len / 2, len / 2, 2.2, angle: angle, deep, gloss: 0.4)
            }
            falling(&canvas, f, count: 6, seed: 811) { c, x, y, i, _ in
                if i % 2 == 0 { snowflake(&c, x, y, 2, .white, behind: true) } else { EggDesigns.light(&c, x, y, .white, behind: true) }
            }
            sparkles(&canvas, f, [(-0.7, 0.45), (0.75, 0.15), (0.55, 0.8)], .white)
        }, outline: rgb(0x17325E))
    }

    static var lugiaAeroblast2: EggDesign {
        let top = rgb(0xFBFCFF), shade = rgb(0xA9B5D2), bellyBlue = rgb(0x7391D6), bellyEdge = rgb(0x3F5CA8)
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            let b: Double = (a / 0.5) * (a / 0.5) + ((y + 0.6) / 0.55) * ((y + 0.6) / 0.55)
            let base = top.mixed(with: shade, EggLight.smoothstep(0.5, -1, p.y) * 0.75)
            if b < 1 { return b > 0.8 ? bellyEdge : bellyBlue.mixed(with: .white, 0.25 * (1 - b)) }
            return base
        }, gloss: 0.55)
        func wind(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for band in 0..<2 {
                var points: [(Double, Double, Double)] = []
                for step in 0..<90 {
                    let s = Double(step) / 90
                    let angle = -f.phase * 1.5 + Double(band) * .pi + s * 6.2
                    let point = around(f, angle, -0.72 + s * 1.6, out: 0.13 + 0.2 * s)
                    guard point.near == near else { continue }
                    points.append((point.x, point.y, 1.2 + 0.9 * s))
                }
                bandTube(&canvas, points, .white, rgb(0xA9C2F2), chunk: 5, edge: near ? rgb(0x5376C4) : rgb(0x8EA4D8))
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            for (k, angle) in [1.2, 1.57, 1.94].enumerated() {
                let (bx, by) = rim(f, angle, out: -0.08)
                let (tx, ty) = rim(f, angle, out: k == 1 ? 0.42 : 0.3)
                let nx = -(ty - by), ny = tx - bx, l = max(1, (nx * nx + ny * ny).squareRoot())
                canvas.polygon([(bx + nx / l * 4, by + ny / l * 4), (tx, ty), (bx - nx / l * 4, by - ny / l * 4)], navy)
            }
            wind(&canvas, f, near: false)
        }, front: { canvas, f in
            wind(&canvas, f, near: true)
            let (cx, by) = f.pixel(0, -0.92)
            canvas.fill(cx - 26, by - 6, cx + 26, by + 5) { x, y in
                let wave = 2 * sin((x - cx) * 0.42 + f.phase * 2)
                let crest = by - 2 + wave
                guard y > crest, abs(x - cx) < 26 - max(0, y - by) * 3 else { return nil }
                if y < crest + 1.5 { return .white }
                return y < by + 1.5 ? rgb(0x5A8BE0) : rgb(0x2F5BB0)
            }
        }, outline: rgb(0x22305E))
    }

    static var suicuneCrystal2: EggDesign {
        let light = rgb(0xA8E2F8), deep = rgb(0x2463A8)
        let maneLight = rgb(0xB9A3EC), maneMid = rgb(0x8C6FD6), maneDark2 = rgb(0x4E3A9A)
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let tone = EggDesigns.hash(EggDesigns.face(crystalPlanes, p), 0, 0, seed: 77)
            let c = light.mixed(with: deep, 0.15 + tone * 0.55).mixed(with: deep, EggLight.smoothstep(-0.2, -1, p.y) * 0.35)
            return diamonds(p) ? c.mixed(with: .white, 0.85) : c
        }, gloss: 0.95, shininess: 75)
        surface.solid = { o, dir in EggDesigns.enter(crystalPlanes, o, dir) }
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.97)
            canvas.ellipse(cx, cy + 1, 20, 4, rgb(0x3E86C8), flat: true)
            canvas.ellipse(cx, cy + 0.5, 16, 2.8, rgb(0x7CC4EC), flat: true)
            for k in 0..<2 {
                let t = (f.t + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                let rx = 10 + t * 18, ry = 2.4 + t * 4
                for step in 0..<120 {
                    let a = Double(step) / 120 * 2 * .pi
                    EggDesigns.light(&canvas, cx + cos(a) * rx, cy + 1 + sin(a) * ry, t < 0.6 ? rgb(0xBDEBFA) : rgb(0x7CC4EC), behind: true)
                }
            }
        }, front: { canvas, f in
            let (tx, ty) = f.pixel(-0.05, 0.86)
            for k in 0..<4 {
                var points: [(Double, Double, Double)] = []
                for step in 0..<26 {
                    let s = Double(step) / 26
                    let x = tx - 4 + Double(k) * 2.2 + s * (17 + Double(k) * 2)
                    let y = ty - 2 + s * (3 + Double(k) * 2.4) + 1.8 * sin(s * 5 - f.phase * 2 - Double(k) * 0.7)
                    points.append((x, y, 2.7 - s * 1.7))
                }
                tube(&canvas, points, k.isMultiple(of: 2) ? maneMid : maneLight, edge: maneDark2)
            }
            let hex: [(Double, Double)] = (0..<6).map { k in
                let a = Double(k) * .pi / 3 + .pi / 6
                return (tx - 3 + cos(a) * 3.6, ty - 3.5 + sin(a) * 4)
            }
            canvas.polygon(hex, rgb(0xF2FBFF))
            canvas.polygon(hex.map { (tx - 3 + ($0.0 - tx + 3) * 0.5, ty - 3.5 + ($0.1 - ty + 3.5) * 0.5) }, rgb(0x9FDDF7), shade: false)
            sparkles(&canvas, f, [(-0.75, 0.3), (0.8, -0.1), (0.1, -1.05), (-0.85, -0.55)], .white)
        }, outline: rgb(0x173F6E))
    }

    static var mewtwoAura2: EggDesign {
        let top = rgb(0xEDE3F6), low = rgb(0x9A78C6), coil = rgb(0x7E46B0), coilLight = rgb(0xB284E2), coilDark = rgb(0x45206E)
        let surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            let center: Double = -0.5 + 0.22 * sin(p.angle - 0.8)
            let d = p.y - center
            if abs(d) < 0.15 { return abs(d) > 0.12 ? coilDark : d > 0.05 ? coilLight : coil }
            if abs(a - (0.28 + 0.25 * (y - 0.35))) < 0.05, y > 0.3, y < 0.88 { return low }
            return top.mixed(with: low, EggLight.smoothstep(0.35, -1, p.y) * 0.85)
        }, gloss: 0.5)
        func orbs(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for k in 0..<3 {
                let a = f.phase + Double(k) * 2 * .pi / 3
                guard (sin(a) > 0) == near else { continue }
                let (x, y) = ringPoint(f, a, rx: 28, ry: 8, tilt: -0.2, at: 0.05)
                canvas.ball(x, y, 4.4, rgb(0xE2D2FF), gloss: 0)
                canvas.ball(x, y, 3.2, near ? rgb(0x7B5CF5) : rgb(0x5B43C2), gloss: 0.9)
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            let breath = 0.24 + 0.05 * sin(f.phase * 2)
            aura(&canvas, f, reach: breath, [rgb(0xF2E2FF), rgb(0xCDA4FF), rgb(0xA06CEE), rgb(0x7443CF), rgb(0x55299E)], wobble: 0.32)
            orbs(&canvas, f, near: false)
        }, front: { canvas, f in orbs(&canvas, f, near: true) }, outline: rgb(0x351A52))
    }

    static var palkiaRend2: EggDesign {
        let surface = EggSurface(albedo: palkiaShell, gloss: 0.85, shininess: 70)
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.05)
            for py in 0..<canvas.size {
                for px in 0..<canvas.size {
                    let x = Double(px) + 0.5 - cx, y = Double(py) + 0.5 - cy
                    let a = atan2(y, x), d = (x * x / (29 * 29) + y * y / (27 * 27)).squareRoot()
                    let edge = 1 + 0.06 * sin(a * 7 + f.phase * 2)
                    guard d < edge else { continue }
                    if d > edge - 0.06 { canvas.set(px, py, rgb(0xF2A8D8)); continue }
                    if d > edge - 0.11 { canvas.set(px, py, rgb(0xA77CE8)); continue }
                    var c = rgb(0x5A47B8).mixed(with: rgb(0x1E1648), 1 - d * 0.7)
                    let gx = x + 2.6 * sin(y * 0.2 + f.phase), gy = y + 2.6 * sin(x * 0.2 - f.phase)
                    let mx = (gx + 72).truncatingRemainder(dividingBy: 6), my = (gy + 72).truncatingRemainder(dividingBy: 6)
                    if mx < 1 || my < 1 { c = c.mixed(with: rgb(0xC9B4FF), 0.6) }
                    let star = EggDesigns.hash(px, py, 0, seed: 71)
                    if star > 0.97 { c = star > 0.985 && sin(f.phase * 2 + star * 40) > 0 ? .white : rgb(0xD8CCFF) }
                    canvas.set(px, py, c)
                }
            }
        }, front: { canvas, f in
            shoulderPearls(&canvas, f)
            for k in 0..<2 {
                let t = (f.t * 2 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                guard t < 0.5 else { continue }
                let grow = min(1, t / 0.18), fade = t > 0.35 ? 1.0 : 0.0
                let (x0, y0): (Double, Double) = k == 0 ? (7, 12) : (57, 16)
                let (x1, y1): (Double, Double) = k == 0 ? (25, 56) : (39, 59)
                let xe = x0 + (x1 - x0) * grow, ye = y0 + (y1 - y0) * grow
                if fade == 0 { canvas.line(x0, y0, xe, ye, width: 3.2, rgb(0xF07CC0)) }
                canvas.line(x0, y0, xe, ye, width: 1.8, rgb(0xFFD3EC))
                canvas.line(x0, y0, xe, ye, width: 0.8, .white)
            }
        }, outline: rgb(0x5E2450))
    }

    static var giratinaDistortion2: EggDesign {
        let gray = rgb(0x84838F), black = rgb(0x1A1820), gold = rgb(0xF2C858), goldDark = rgb(0xA97F1E), red = rgb(0xD22F3C)
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let (a, y) = EggDesigns.front(p)
            for height in [0.34, -0.02] {
                let band = height + 0.05 * abs(sin(a * 7))
                let d = y - band
                if abs(d) < 0.075 { return d > 0.035 ? gold.mixed(with: .white, 0.35) : d > -0.03 ? gold : goldDark }
                if d < -0.075, d > -0.13 { return red }
            }
            return gray.mixed(with: black, EggLight.smoothstep(0.6, -0.7, p.y))
        }, gloss: 0.55)
        surface.keep = { p in
            let edge = -0.74 + 0.1 * sin(Double(p.px) * 0.8)
            if p.y < edge { return false }
            if p.y < -0.44 { return (p.px + p.py).isMultiple(of: 2) || p.y > -0.52 }
            return true
        }
        func rocks(_ canvas: inout EggCanvas, _ f: EggFrame, near: Bool) {
            for i in 0..<5 {
                let angle = f.phase * 0.5 + Double(i) * 1.26
                let point = around(f, angle, -0.6 + 0.3 * Double(i % 3) + 0.08 * sin(f.phase + Double(i)), out: 0.32)
                guard point.near == near else { continue }
                let s = 2.3 + Double(i % 2)
                let shape = [(point.x - s, point.y), (point.x - s * 0.3, point.y - s), (point.x + s, point.y - s * 0.4),
                             (point.x + s * 0.6, point.y + s * 0.8)]
                canvas.polygon(shape, i.isMultiple(of: 2) ? rgb(0x6E6B7C) : rgb(0x4A4758))
                canvas.line(shape[0].0, shape[0].1, shape[1].0, shape[1].1, width: 0.9, rgb(0xB4B0C4))
            }
        }
        return EggDesign(surface: surface, back: { canvas, f in
            let (cx, cy) = f.pixel(0, -0.95)
            let pulse = 0.5 + 0.5 * sin(f.phase * 2)
            canvas.ellipse(cx, cy + 1, 23, 5, black, flat: true)
            canvas.ellipse(cx, cy + 1, 17, 3.4, rgb(0x4A1636), flat: true)
            canvas.ellipse(cx, cy + 1, 10, 1.8, rgb(0x9A2448).mixed(with: rgb(0xE0506E), pulse * 0.6), flat: true)
            for i in 0..<4 {
                let t = (f.t + Double(i) / 4).truncatingRemainder(dividingBy: 1)
                canvas.flame(baseX: cx - 16 + Double(i) * 10.5, baseY: cy - t * 30, height: 8, width: 2.6, lean: 0.25 * sin(t * 6 + Double(i)),
                             outer: black, middle: rgb(0x3A2440), core: rgb(0x8A3A68))
            }
            rocks(&canvas, f, near: false)
        }, front: { canvas, f in rocks(&canvas, f, near: true) }, outline: rgb(0x0B0A0F))
    }

    static var dialgaRoar2: EggDesign {
        let skyC = rgb(0xD8E5F8), steel = rgb(0x4C6BB8), deepS = rgb(0x1F3570)
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            let ry: Double = 2 * p.normal.z * p.normal.y
            let sky = skyC.mixed(with: steel, max(0, 0.6 - ry * 0.55))
            let ground = steel.mixed(with: deepS, EggLight.smoothstep(0, -0.8, ry))
            return ry > 0.02 ? sky : ground.mixed(with: sky, EggLight.smoothstep(-0.2, 0.02, ry))
        }, gloss: 0.85, shininess: 85)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            if let diamond = chestDiamond(p, pulse: max(0, sin(p.phase * 2))) { return diamond }
            let (a, y) = EggDesigns.front(p)
            guard y < 0.72, y > -0.85 else { return nil }
            var vein = false
            for c in [-0.42, -0.2, 0.2, 0.42] where abs(a - c * (1 - 0.35 * y * y) - 0.04 * sin(y * 5 + c * 9)) < 0.03 { vein = true }
            if abs(y - (0.42 - abs(a) * 0.6)) < 0.028, abs(a) < 0.5 { vein = true }
            guard vein else { return nil }
            let wave = 0.5 + 0.5 * sin(y * 10 - p.phase * 3)
            return timeTeal.mixed(with: timeCyan, wave).mixed(with: .white, wave > 0.85 ? 0.5 : 0)
        }
        return EggDesign(surface: surface, back: { canvas, f in dialgaFins(&canvas, f) }, outline: rgb(0x12204A), glow: { canvas, f in
            let (cx, cy) = f.pixel(0, 0)
            for k in 0..<2 {
                let t = (f.t + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                let rx = 19 + t * 12, ry = 25 + t * 8
                for step in 0..<200 {
                    let a = Double(step) / 200 * 2 * .pi
                    if t > 0.6, (step / 4).isMultiple(of: 2) { continue }
                    let c = t < 0.3 ? timeCyan.mixed(with: .white, 0.3) : t < 0.6 ? timeCyan : timeTeal
                    EggDesigns.light(&canvas, cx + cos(a) * rx, cy + sin(a) * ry, c, behind: true)
                    EggDesigns.light(&canvas, cx + cos(a) * (rx + 1), cy + sin(a) * (ry + 1), timeTeal, behind: true)
                }
            }
        })
    }

    static var arceusDivine2: EggDesign {
        let white = rgb(0xFCFAF2), cream = rgb(0xEDE4C8), gray = rgb(0xA7A190), grayDark = rgb(0x77715F)
        var surface = EggSurface(albedo: { (p: EggSurfacePoint) -> C in
            if goldBand(p) { return goldMetal(p) }
            let edge = -0.5 + 0.035 * abs(sin(p.angle * 8))
            if p.y < edge { return gray.mixed(with: grayDark, EggLight.smoothstep(-0.55, -1, p.y) * 0.7) }
            let sheen = EggDesigns.hue(p.angle * 0.25 + p.y * 0.35 + p.yaw * 0.6).mixed(with: .white, 0.82)
            return white.mixed(with: sheen, 0.45).mixed(with: cream, EggLight.smoothstep(0.4, -0.5, p.y) * 0.6)
        }, gloss: 0.7, shininess: 70)
        surface.emission = { (p: EggSurfacePoint) -> C? in
            guard goldBand(p) else { return nil }
            let sweep = (p.angle - p.phase + 20 * .pi).truncatingRemainder(dividingBy: 2 * .pi)
            return sweep < 0.25 ? rgb(0xFFFBE6) : nil
        }
        let rainbow: (Int, Double) -> C = { k, t in EggDesigns.hue(Double(k) / 4 + t).mixed(with: .white, 0.2) }
        return EggDesign(surface: surface, back: { canvas, f in
            aura(&canvas, f, reach: 0.09, [rgb(0xFFF3C4), rgb(0xFFD866)], wobble: 0.15)
            goldenWheel(&canvas, f, near: false, jewels: rainbow)
        }, front: { canvas, f in
            goldenWheel(&canvas, f, near: true, jewels: rainbow)
            let (hx, hy) = f.pixel(0, 1.13)
            for step in 0..<90 {
                let a = Double(step) / 90 * 2 * .pi
                canvas.ball(hx + cos(a) * 10, hy + sin(a) * 2.8 + sin(f.phase) * 0.8, 1.3, sin(a) > 0 ? rgb(0xFFD24A) : rgb(0xC8901E), gloss: 0)
            }
            sparkles(&canvas, f, [(-0.85, 0.55), (0.9, 0.2), (-0.6, -0.95), (0.7, -0.75)], rgb(0xFFF3C4))
        }, outline: rgb(0x5E4410), glow: { canvas, f in
            let (cx, cy) = f.pixel(0, 0.05)
            for k in 0..<16 {
                let a = Double(k) / 16 * 2 * .pi + f.phase / 8
                let long: Double = k.isMultiple(of: 2) ? 32 : 27
                let c = k.isMultiple(of: 2) ? rgb(0xFFCF3A) : rgb(0xFFEFAE)
                EggDesigns.streak(&canvas, from: (cx + cos(a) * 21, cy + sin(a) * 26), to: (cx + cos(a) * long, cy + sin(a) * (long + 3)), c, behind: true)
                if k.isMultiple(of: 2) {
                    EggDesigns.streak(&canvas, from: (cx + cos(a + 0.03) * 22, cy + sin(a + 0.03) * 27),
                                      to: (cx + cos(a + 0.03) * (long - 2), cy + sin(a + 0.03) * (long + 1)), c, behind: true)
                }
            }
        })
    }

    static var refined: [(key: String, design: EggDesign)] { [
        ("artikodin-b", articunoTail), ("artikodin-r", articunoTail2), ("lugia-b", lugiaAeroblast), ("lugia-r", lugiaAeroblast2),
        ("suicune-c", suicuneCrystal), ("suicune-r", suicuneCrystal2), ("mewtwo-a", mewtwoAura), ("mewtwo-r", mewtwoAura2),
        ("dialga-e", dialgaRoar), ("dialga-r", dialgaRoar2), ("palkia-b", palkiaRend), ("palkia-r", palkiaRend2),
        ("giratina-b", giratinaDistortion), ("giratina-r", giratinaDistortion2), ("arceus-d", arceusDivine), ("arceus-r", arceusDivine2),
    ] }
}
