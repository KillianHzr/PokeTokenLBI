import AppKit

/// A sprite's opaque pixels, trimmed to them: the particles of Tokedex 3's fusion, which is made of the two Pokémon's
/// own pixels.
struct PixelSprite: Sendable, Equatable {
    struct Pixel: Sendable, Equatable {
        var x: Int
        var y: Int
        var color: SIMD4<Double>
    }

    let width: Int
    let height: Int
    let pixels: [Pixel]
    /// Where the trimmed box starts in the source image, and how many source pixels one of its pixels is.
    var originX = 0
    var originY = 0
    var step = 1.0

    init(width: Int, height: Int, pixels: [Pixel]) {
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    init?(png: Data, maxSide: Int) {
        guard let image = NSBitmapImageRep(data: png)?.cgImage else { return nil }
        self.init(image: image, maxSide: maxSide)
    }

    /// The image's opaque pixels, trimmed to their box and brought within `maxSide` pixels a side by nearest sampling.
    init?(image: CGImage, maxSide: Int) {
        let w = image.width, h = image.height
        guard w > 0, h > 0, maxSide > 0 else { return nil }
        var raw = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = raw.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                          bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        func alpha(_ x: Int, _ y: Int) -> UInt8 { raw[(y * w + x) * 4 + 3] }
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h { for x in 0..<w where alpha(x, y) > 96 {
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        } }
        guard maxX >= minX, maxY >= minY else { return nil }
        let boxW = maxX - minX + 1, boxH = maxY - minY + 1
        let step = max(1, Double(max(boxW, boxH)) / Double(maxSide))
        let outW = max(1, Int((Double(boxW) / step).rounded(.up))), outH = max(1, Int((Double(boxH) / step).rounded(.up)))
        var pixels: [Pixel] = []
        for oy in 0..<outH { for ox in 0..<outW {
            let sx = min(maxX, minX + Int(Double(ox) * step + step / 2)), sy = min(maxY, minY + Int(Double(oy) * step + step / 2))
            let i = (sy * w + sx) * 4
            let a = Double(raw[i + 3]) / 255
            guard a > 0.38 else { continue }
            pixels.append(Pixel(x: ox, y: oy, color: SIMD4(Double(raw[i]) / 255 / a, Double(raw[i + 1]) / 255 / a,
                                                           Double(raw[i + 2]) / 255 / a, 1)))
        } }
        self.init(width: outW, height: outH, pixels: pixels)
        originX = minX
        originY = minY
        self.step = step
    }

    /// Where a pixel's centre falls in `rect`, the sprite fitted in it, centred, bottom-aligned.
    func point(_ pixel: Pixel, in rect: CGRect) -> CGPoint {
        let size = pixelSize(in: rect)
        let left = rect.midX - Double(width) * size / 2, top = rect.maxY - Double(height) * size
        return CGPoint(x: left + (Double(pixel.x) + 0.5) * size, y: top + (Double(pixel.y) + 0.5) * size)
    }

    func pixelSize(in rect: CGRect) -> Double { min(rect.width / Double(width), rect.height / Double(height)) }

    /// The whole source image's square (a fusion sheet's cell, `side` pixels), where this sprite drawn in `rect` puts
    /// it: the wall's tile the fusion becomes.
    func sourceRect(side: Int, in rect: CGRect) -> CGRect {
        let size = pixelSize(in: rect), source = size / step
        let left = rect.midX - Double(width) * size / 2, top = rect.maxY - Double(height) * size
        return CGRect(x: left - Double(originX) * source, y: top - Double(originY) * source,
                      width: Double(side) * source, height: Double(side) * source)
    }
}

/// The fusion made of its two Pokémon's pixels: each pixel of the fusion comes from one of theirs, the head's side of
/// the fusion from the first, the other side from the second, top to top and bottom to bottom.
struct FusionMorph: Sendable {
    struct Particle: Sendable, Equatable {
        var from: CGPoint
        var to: CGPoint
        var fromColor: SIMD4<Double>
        var toColor: SIMD4<Double>
        var fromSize: Double
        var toSize: Double
        /// Its start within the flight, 0...1 of the stagger.
        var delay: Double
        /// How far its path bends off the straight line, -1...1.
        var bend: Double
        /// Its strand of the double helix the two Pokémon wind into before they fuse: 0 the first's, 1 the
        /// second's.
        var strand: Int
        /// Its height on that strand, 0 at the top: the top of its Pokémon goes up.
        var helix: Double
    }

    let particles: [Particle]

    init(first: PixelSprite, firstRect: CGRect, second: PixelSprite, secondRect: CGRect, fusion: PixelSprite,
         fusionRect: CGRect) {
        let half = Double(fusion.width) / 2
        let left = fusion.pixels.filter { Double($0.x) < half }, right = fusion.pixels.filter { Double($0.x) >= half }
        func order(_ a: PixelSprite.Pixel, _ b: PixelSprite.Pixel) -> Bool { (a.y, a.x) < (b.y, b.x) }
        func pair(_ targets: [PixelSprite.Pixel], _ source: PixelSprite, _ sourceRect: CGRect, strand: Int) -> [Particle] {
            let sources = source.pixels.sorted(by: order)
            guard !sources.isEmpty else { return [] }
            let sorted = targets.sorted(by: order)
            return sorted.enumerated().map { i, target in
                let from = sources[min(sources.count - 1, i * sources.count / max(1, sorted.count))]
                let seed = Double(target.x * 131 + target.y * 977)
                return Particle(from: source.point(from, in: sourceRect), to: fusion.point(target, in: fusionRect),
                                fromColor: from.color, toColor: target.color,
                                fromSize: source.pixelSize(in: sourceRect), toSize: fusion.pixelSize(in: fusionRect),
                                delay: min(1, Double(target.y) / Double(max(1, fusion.height)) * 0.7 + Self.noise(seed) * 0.3),
                                bend: Self.noise(seed * 1.7) * 2 - 1, strand: strand,
                                helix: min(1, max(0, Double(from.y) / Double(max(1, source.height)) + Self.noise(seed * 2.3) * 0.12 - 0.06)))
            }
        }
        particles = pair(left, first, firstRect, strand: 0) + pair(right, second, secondRect, strand: 1)
    }

    /// A fixed pseudo-random number in 0..<1.
    static func noise(_ seed: Double) -> Double {
        let x = sin(seed * 12.9898) * 43758.5453
        return x - x.rounded(.down)
    }
}
