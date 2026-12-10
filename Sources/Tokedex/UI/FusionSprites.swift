import AppKit
import CoreGraphics

/// Fusion sprites, from the sheets `scripts/prepare-fusion-sprites.py` builds out of Infinite Fusion's and the
/// release of `KillianHzr/tokedex-fusion-sprites` hosts: one sheet per head, 96 px cells in 20 columns, a body's cell
/// at its Infinite Fusion number. A sheet downloads the first time a fusion with that head is needed, then stays in
/// the sprite cache: the player downloads only the heads of the fusions they have.
actor FusionSpriteStore {
    static let shared = FusionSpriteStore()
    static let releaseBase = "https://github.com/KillianHzr/tokedex-fusion-sprites/releases/download/v1"
    static let cell = 96
    static let columns = 20

    nonisolated let directory: URL
    private let download: @Sendable (URL) async throws -> Data
    private var sheets: [Int: CGImage] = [:]
    private var sprites: [String: Data] = [:]
    private var loading: [Int: Task<CGImage?, Never>] = [:]

    init(directory: URL? = nil, download: (@Sendable (URL) async throws -> Data)? = nil) {
        let d = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Tokedex/sprites/fusion")
        self.directory = d
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        self.download = download ?? { url in
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            return data
        }
    }

    /// The fusion's sprite as PNG data, shiny or not; nil while its sheet cannot be had (offline) or for a species
    /// Infinite Fusion lacks.
    func data(_ key: FusionKey, shiny: Bool) async -> Data? {
        guard let head = key.headNumber, let body = key.bodyNumber else { return nil }
        let id = "\(head).\(body)\(shiny ? "s" : "")"
        if let cached = sprites[id] { return cached }
        guard let sheet = await sheet(head) else { return nil }
        let x = (body % Self.columns) * Self.cell, y = (body / Self.columns) * Self.cell
        guard var image = sheet.cropping(to: CGRect(x: x, y: y, width: Self.cell, height: Self.cell)) else { return nil }
        if shiny, let shifted = Self.hueShifted(image, degrees: Self.shinyHueOffset(head: head, body: body)) {
            image = shifted
        }
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return nil }
        sprites[id] = png
        return png
    }

    /// A head's whole sheet: every fusion with that head, a body per cell (`cell`, `columns`), as Tokedex 3's wall of
    /// fusions draws them.
    func sheetImage(head: Int) async -> CGImage? { await sheet(head) }

    private func sheet(_ head: Int) async -> CGImage? {
        if let sheet = sheets[head] { return sheet }
        if let running = loading[head] { return await running.value }
        let file = directory.appendingPathComponent("\(head).png")
        let task = Task<CGImage?, Never> { [download] in
            if let data = try? Data(contentsOf: file), let image = Self.image(data) { return image }
            guard let url = URL(string: "\(Self.releaseBase)/\(head).png"),
                  let data = try? await download(url), let image = Self.image(data) else { return nil }
            try? data.write(to: file, options: .atomic)
            return image
        }
        loading[head] = task
        let image = await task.value
        loading[head] = nil
        if let image { sheets[head] = image }
        return image
    }

    private static func image(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// Infinite Fusion's shiny colours (`052_AddOns/FusionSprites.rb`, both halves shiny): the hand-set offsets of the
    /// two halves added up, else the game's default from the fusion's number.
    static func shinyHueOffset(head: Int, body: Int) -> Int {
        if let h = FusionData.shinyHueOffsets[head], let b = FusionData.shinyHueOffsets[body] { return h + b }
        let count = FusionData.species.count
        var offset = (body * count + head) + 75
        if offset > count { offset /= 360 }
        if offset < 40 || abs(360 - offset) < 40 { offset = 40 }
        return offset
    }

    /// The image with every pixel's hue turned by `degrees`, as the game's `hue_change` does.
    static func hueShifted(_ image: CGImage, degrees: Int) -> CGImage? {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let turn = Double(((degrees % 360) + 360) % 360) / 360
        for i in stride(from: 0, to: pixels.count, by: 4) where pixels[i + 3] > 0 {
            let a = Double(pixels[i + 3]) / 255
            let r = Double(pixels[i]) / 255 / a, g = Double(pixels[i + 1]) / 255 / a, b = Double(pixels[i + 2]) / 255 / a
            let maxV = max(r, g, b), minV = min(r, g, b), delta = maxV - minV
            guard delta > 0 else { continue }
            var h: Double
            if maxV == r { h = (g - b) / delta / 6 } else if maxV == g { h = ((b - r) / delta + 2) / 6 } else { h = ((r - g) / delta + 4) / 6 }
            h = (h + turn).truncatingRemainder(dividingBy: 1)
            if h < 0 { h += 1 }
            let s = delta / maxV, v = maxV
            let sector = h * 6, f = sector - floor(sector)
            let p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f))
            let (nr, ng, nb): (Double, Double, Double)
            switch Int(sector) % 6 {
            case 0: (nr, ng, nb) = (v, t, p)
            case 1: (nr, ng, nb) = (q, v, p)
            case 2: (nr, ng, nb) = (p, v, t)
            case 3: (nr, ng, nb) = (p, q, v)
            case 4: (nr, ng, nb) = (t, p, v)
            default: (nr, ng, nb) = (v, p, q)
            }
            pixels[i] = UInt8(max(0, min(255, (nr * a * 255).rounded())))
            pixels[i + 1] = UInt8(max(0, min(255, (ng * a * 255).rounded())))
            pixels[i + 2] = UInt8(max(0, min(255, (nb * a * 255).rounded())))
        }
        return context.makeImage()
    }
}

import SwiftUI

/// The fusion sprites drawn lately, for a view to show its sprite at once instead of its egg for a frame (Tokedex 3's
/// showcase changes its fusions many times a second). The latest `limit` only.
@MainActor
enum FusionImageCache {
    static let limit = 300
    private static var images: [String: NSImage] = [:]
    private static var order: [String] = []

    private static func id(_ key: FusionKey, shiny: Bool) -> String {
        "\(key.head)\(key.headForm?.rawValue ?? "").\(key.body)\(key.bodyForm?.rawValue ?? "")\(shiny ? "s" : "")"
    }

    static func cached(_ key: FusionKey, shiny: Bool) -> NSImage? { images[id(key, shiny: shiny)] }

    static func load(_ key: FusionKey, shiny: Bool) async -> NSImage? {
        let id = id(key, shiny: shiny)
        if let image = images[id] { return image }
        guard let image = await FusionSpriteStore.shared.data(key, shiny: shiny).flatMap(NSImage.init(data:)) else { return nil }
        if images[id] == nil {
            images[id] = image
            order.append(id)
            if order.count > limit { images[order.removeFirst()] = nil }
        }
        return image
    }
}

/// A fusion's sprite, pixel for pixel like the Pokémon's, with the same light bob on Home.
@MainActor
struct FusionSpriteView: View {
    let key: FusionKey
    var size: CGFloat = 80
    var shiny = false
    var bob = false
    @State private var image: NSImage?
    @State private var up = false

    init(key: FusionKey, size: CGFloat = 80, shiny: Bool = false, bob: Bool = false) {
        self.key = key
        self.size = size
        self.shiny = shiny
        self.bob = bob
        _image = State(initialValue: FusionImageCache.cached(key, shiny: shiny))
    }

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).interpolation(.none).resizable().scaledToFit()
                    .offset(y: bob && up ? -2 : 0)
            } else {
                Image(nsImage: EggRenderer.still(.fusion)).interpolation(.none).resizable().scaledToFit()
                    .frame(width: size * 0.6, height: size * 0.6)
            }
        }
        .frame(width: size, height: size)
        .task(id: [key.head, key.body, shiny ? 1 : 0]) {
            image = await FusionImageCache.load(key, shiny: shiny)
        }
        .onAppear {
            guard bob else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { up = true }
        }
    }
}

/// A battler's or a team member's sprite: its fusion's when it is one, else its species'. A fusion has no back
/// sprite: seen from behind, it shows its front turned the other way.
@MainActor
struct BattlerSprite: View {
    let speciesID: Int?
    var form: PokemonForm?
    var fusion: FusionKey?
    var size: CGFloat
    var shiny = false
    var back = false
    var sameScale = true
    var bottomAligned = false

    var body: some View {
        if let fusion {
            FusionSpriteView(key: fusion, size: size, shiny: shiny)
                .scaleEffect(x: back ? -1 : 1, y: 1)
        } else if back, let speciesID {
            BackSpriteView(speciesID: speciesID, size: size, shiny: shiny, form: form)
        } else {
            SpriteView(speciesID: speciesID, size: size, shiny: shiny, form: form, sameScale: sameScale,
                       bottomAligned: bottomAligned)
        }
    }
}

/// A battler's or a team member's name: its fusion's when it is one, else its species'.
@MainActor
struct BattlerName: View {
    let store: CompanionStore
    let speciesID: Int
    var fusion: FusionKey?

    var body: some View {
        if let fusion {
            Text(store.fusionName(fusion, language: store.language) ?? "…")
                .task(id: fusion) { await store.loadFusionNames(fusion) }
        } else {
            PokemonNameLabel(.pokemonSpecies, String(speciesID), language: store.language)
        }
    }
}
