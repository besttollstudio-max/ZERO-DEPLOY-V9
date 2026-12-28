import SwiftUI
import UIKit

enum GameArt {
    private static let cache = NSCache<NSString, UIImage>()

    static func uiImage(_ name: String) -> UIImage? {
        if let hit = cache.object(forKey: name as NSString) {
            return hit
        }

        let extensions = ["png", "jpg", "jpeg"]
        let subdirs: [String?] = [nil, "Art", "Resources/Art"]

        for sub in subdirs {
            for ext in extensions {
                if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub),
                   let img = UIImage(contentsOfFile: url.path) {
                    cache.setObject(img, forKey: name as NSString)
                    return img
                }
            }
        }

        if let named = UIImage(named: name) {
            cache.setObject(named, forKey: name as NSString)
            return named
        }
        return nil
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
