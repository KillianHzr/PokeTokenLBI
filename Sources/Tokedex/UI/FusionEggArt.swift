import Foundation

/// The fusion egg: two eggs made one. Its left half is a Pokémon Egg's cream with green spots, its right half violet
/// with pale spots, and the seam between them turns as a double helix of DNA, its rungs gold.
enum FusionEggArt {
    static let violet = EggColor(0.55, 0.36, 0.86)
    static let paleSpot = EggColor(0.86, 0.8, 0.98)
    static let strandA = EggColor(0.32, 0.86, 0.9)
    static let strandB = EggColor(1, 0.55, 0.78)
    static let rung = EggColor(0.98, 0.8, 0.32)

    static var design: EggDesign {
        let creamSpots: [(Double, Double, Double)] = [(-0.9, 0.45, 0.17), (-0.55, -0.25, 0.2), (-1.7, -0.5, 0.18),
                                                     (-1.2, 0.05, 0.12), (-0.4, 0.75, 0.11)]
        let violetSpots: [(Double, Double, Double)] = [(0.9, 0.4, 0.16), (0.6, -0.3, 0.19), (1.7, -0.45, 0.17),
                                                      (1.25, 0.1, 0.12), (0.45, 0.72, 0.1)]
        let surface = EggSurface(albedo: { p in
            let (across, up) = EggDesigns.front(p)
            // The seam: two strands winding round each other up the middle of the front.
            let wave = 0.11 * sin(up * 7.5)
            let a = abs(across - wave), b = abs(across + wave)
            if abs(p.angle) < 0.9 {
                if a < 0.045 { return strandA }
                if b < 0.045 { return strandB }
                if abs(across) < abs(wave), (up * 7.5 / .pi * 2).truncatingRemainder(dividingBy: 1).magnitude < 0.28 {
                    return rung
                }
            }
            let left = abs(p.angle) < 0.9 ? across < 0 : p.angle < 0
            return left ? EggColor.cream.mixed(with: .eggGreen, EggDesigns.spots(p, creamSpots))
                : violet.mixed(with: paleSpot, EggDesigns.spots(p, violetSpots))
        })
        return EggDesign(surface: surface, front: { canvas, f in
            EggDesigns.sparkles(&canvas, f, [(-0.7, 0.55), (0.68, 0.2), (0.05, 0.98)], EggColor(0.95, 0.9, 1))
        }, outline: EggColor(0.2, 0.12, 0.32))
    }
}
