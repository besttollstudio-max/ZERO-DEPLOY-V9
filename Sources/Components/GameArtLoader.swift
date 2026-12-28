import SwiftUI
import UIKit

enum GameArt {
    private static let imageCache = NSCache<NSString, UIImage>()
    private static let frameCache = NSCache<NSString, UIImage>()

    static func uiImage(_ name: String) -> UIImage? {
        if let hit = imageCache.object(forKey: name as NSString) {
            return hit
        }

        let extensions = ["png", "jpg", "jpeg"]
        let subdirs: [String?] = [nil, "Art", "Resources/Art"]

        for sub in subdirs {
            for ext in extensions {
                if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub),
                   let img = UIImage(contentsOfFile: url.path) {
                    imageCache.setObject(img, forKey: name as NSString)
                    return img
                }
            }
        }

        if let named = UIImage(named: name) {
            imageCache.setObject(named, forKey: name as NSString)
            return named
        }
        return nil
    }

    /// Trích xuất nhanh 1 khung hình (0..5) từ Sprite Sheet ngang 6 khung và cache trong RAM
    static func spriteFrame(sheetName: String, frameIndex: Int, totalFrames: Int = 6) -> UIImage? {
        let clamped = max(0, min(totalFrames - 1, frameIndex))
        let key = "\(sheetName)#\(clamped)" as NSString
        if let hit = frameCache.object(forKey: key) {
            return hit
        }
        guard let sheet = uiImage(sheetName), let cg = sheet.cgImage else {
            return nil
        }
        let cellW = cg.width / totalFrames
        let rect = CGRect(x: clamped * cellW, y: 0, width: cellW, height: cg.height)
        guard let cropped = cg.cropping(to: rect) else {
            return nil
        }
        let frameImg = UIImage(cgImage: cropped, scale: sheet.scale, orientation: .up)
        frameCache.setObject(frameImg, forKey: key)
        return frameImg
    }
}

struct BundleImage: View {
    let name: String
    var contentMode: ContentMode = .fit

    var body: some View {
        if let uiImg = GameArt.uiImage(name) {
            Image(uiImage: uiImg)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: contentMode)
        } else {
            Color.clear
        }
    }
}
