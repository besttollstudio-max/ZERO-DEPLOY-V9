import UIKit
import SpriteKit

final class SpriteLibrary {
    static let shared = SpriteLibrary()

    private let cellSize: Int = 240
    private let iconSize: Int = 64

    private var basePosesCG: CGImage?
    private var maskPosesCG: CGImage?
    private var iconsCG: CGImage?

    private var basePixels: [UInt8] = []
    private var maskPixels: [UInt8] = []
    private var sheetWidth: Int = 0
    private var sheetHeight: Int = 0

    private var frameCache: [String: [UIImage]] = [:]
    private var iconCache: [Int: UIImage] = [:]

    private init() {
        loadSheets()
    }

    static func loadBundledImage(named name: String) -> UIImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let img = UIImage(contentsOfFile: url.path) {
            return img
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Art"),
           let img = UIImage(contentsOfFile: url.path) {
            return img
        }
        return UIImage(named: name)
    }

    private func loadSheets() {
        if let posesImg = Self.loadBundledImage(named: "sheet_poses"),
           let cg = posesImg.cgImage {
            self.basePosesCG = cg
            self.sheetWidth = cg.width
            self.sheetHeight = cg.height
            self.basePixels = extractRGBA(from: cg)
        }
        if let maskImg = Self.loadBundledImage(named: "sheet_poses_mask"),
           let cg = maskImg.cgImage {
            self.maskPosesCG = cg
            self.maskPixels = extractRGBA(from: cg)
        }
        if let icImg = Self.loadBundledImage(named: "sheet_icons"),
           let cg = icImg.cgImage {
            self.iconsCG = cg
        }
    }

    func icon(at index: Int) -> UIImage? {
        if let cached = iconCache[index] { return cached }
        guard let cg = iconsCG else { return nil }
        let rect = CGRect(x: index * iconSize, y: 0, width: iconSize, height: iconSize)
        guard let cropped = cg.cropping(to: rect) else { return nil }
        let img = UIImage(cgImage: cropped, scale: 2.0, orientation: .up)
        iconCache[index] = img
        return img
    }

    /// Returns all 6 poses [0: AimStraight, 1: AimUp45, 2: StandGunUp, 3: Run1, 4: Run2, 5: Run3]
    /// dynamically tinted using pixel-exact hair & outfit masks so every combination works seamlessly.
    func characterFrames(hair: HairStyleOption, outfit: OutfitOption) -> [UIImage] {
        let key = "\(hair.rawValue)_\(outfit.rawValue)"
        if let cached = frameCache[key] {
            return cached
        }
        guard !basePixels.isEmpty, sheetWidth >= cellSize * 6, sheetHeight >= cellSize else {
            return []
        }

        let needsTint = !hair.isDefaultOlive || !outfit.isDefaultSwat
        let finalSheetCG: CGImage?
        if !needsTint {
            finalSheetCG = basePosesCG
        } else {
            var outPixels = basePixels
            let hasMask = maskPixels.count == basePixels.count
            let hairRamp = hair.palette
            let shirtRamp = outfit.shirtPalette
            let bpRamp = outfit.backpackPalette
            let tintHair = !hair.isDefaultOlive
            let tintOutfit = !outfit.isDefaultSwat

            if hasMask {
                let pixelCount = sheetWidth * sheetHeight
                for i in 0..<pixelCount {
                    let o = i * 4
                    let alpha = outPixels[o + 3]
                    if alpha < 16 { continue }

                    let mHair = maskPixels[o]
                    let mShirt = maskPixels[o + 1]
                    let mBP = maskPixels[o + 2]

                    if tintHair && mHair > 128 {
                        let r = Double(outPixels[o])
                        let g = Double(outPixels[o + 1])
                        let b = Double(outPixels[o + 2])
                        let lum = (0.299 * r + 0.587 * g + 0.114 * b)
                        // Base olive hair luminance spans roughly 55..175
                        let t = max(0.0, min(1.0, (lum - 52.0) / 122.0))
                        let mapped = sampleRamp(hairRamp, t: t)
                        outPixels[o] = clampByte(mapped.r)
                        outPixels[o + 1] = clampByte(mapped.g)
                        outPixels[o + 2] = clampByte(mapped.b)
                    } else if tintOutfit && mShirt > 128 {
                        let r = Double(outPixels[o])
                        let g = Double(outPixels[o + 1])
                        let b = Double(outPixels[o + 2])
                        let lum = (0.299 * r + 0.587 * g + 0.114 * b)
                        let t = max(0.0, min(1.0, (lum - 46.0) / 126.0))
                        let mapped = sampleRamp(shirtRamp, t: t)
                        outPixels[o] = clampByte(mapped.r)
                        outPixels[o + 1] = clampByte(mapped.g)
                        outPixels[o + 2] = clampByte(mapped.b)
                    } else if tintOutfit && mBP > 128 {
                        let r = Double(outPixels[o])
                        let g = Double(outPixels[o + 1])
                        let b = Double(outPixels[o + 2])
                        let lum = (0.299 * r + 0.587 * g + 0.114 * b)
                        let t = max(0.0, min(1.0, (lum - 42.0) / 108.0))
                        let mapped = sampleRamp(bpRamp, t: t)
                        outPixels[o] = clampByte(mapped.r)
                        outPixels[o + 1] = clampByte(mapped.g)
                        outPixels[o + 2] = clampByte(mapped.b)
                    }
                }
            }
            finalSheetCG = makeCGImage(from: outPixels, width: sheetWidth, height: sheetHeight)
        }

        guard let sheet = finalSheetCG else { return [] }
        var frames: [UIImage] = []
        for idx in 0..<6 {
            let rect = CGRect(x: idx * cellSize, y: 0, width: cellSize, height: cellSize)
            if let cropped = sheet.cropping(to: rect) {
                frames.append(UIImage(cgImage: cropped, scale: 2.0, orientation: .up))
            }
        }
        frameCache[key] = frames
        return frames
    }

    func skTextures(hair: HairStyleOption, outfit: OutfitOption) -> [SKTexture] {
        return characterFrames(hair: hair, outfit: outfit).map { img in
            let tex = SKTexture(image: img)
            tex.filteringMode = .linear
            return tex
        }
    }

    private func sampleRamp(_ ramp: PaletteRamp, t: Double) -> RGBColor {
        if t < 0.5 {
            let u = t * 2.0
            return RGBColor(
                r: ramp.shadow.r + (ramp.mid.r - ramp.shadow.r) * u,
                g: ramp.shadow.g + (ramp.mid.g - ramp.shadow.g) * u,
                b: ramp.shadow.b + (ramp.mid.b - ramp.shadow.b) * u
            )
        } else {
            let u = (t - 0.5) * 2.0
            return RGBColor(
                r: ramp.mid.r + (ramp.highlight.r - ramp.mid.r) * u,
                g: ramp.mid.g + (ramp.highlight.g - ramp.mid.g) * u,
                b: ramp.mid.b + (ramp.highlight.b - ramp.mid.b) * u
            )
        }
    }

    private func clampByte(_ val: Double) -> UInt8 {
        return UInt8(max(0, min(255, Int(val.rounded()))))
    }

    private func extractRGBA(from cgImage: CGImage) -> [UInt8] {
        let w = cgImage.width
        let h = cgImage.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        data.withUnsafeMutableBytes { ptr in
            if let base = ptr.baseAddress,
               let ctx = CGContext(
                   data: base,
                   width: w,
                   height: h,
                   bitsPerComponent: 8,
                   bytesPerRow: w * 4,
                   space: colorSpace,
                   bitmapInfo: bitmapInfo
               ) {
                ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))
            }
        }
        return data
    }

    private func makeCGImage(from pixels: [UInt8], width: Int, height: Int) -> CGImage? {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue)
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
