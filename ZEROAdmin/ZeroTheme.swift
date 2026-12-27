import SwiftUI
import UIKit

/// Bảng màu Dark Mode tối giản đồng bộ ZERO ADMIN · CONTROL CORE (Cinematic HUD Edition)
enum ZeroTheme {
    // Nền & Thẻ
    static let bgOuter       = Color(red: 12/255, green: 14/255, blue: 18/255)   // #0C0E12
    static let bgInner       = Color(red: 18/255, green: 21/255, blue: 28/255)   // #12151C
    static let bgRow         = Color(red: 23/255, green: 27/255, blue: 36/255)   // #171B24
    static let bgInput       = Color(red: 26/255, green: 30/255, blue: 40/255)   // #1A1E28
    static let bgAvatar      = Color(red: 36/255, green: 42/255, blue: 56/255)   // #242A38

    // Nền Badge
    static let badgeRedBg    = Color(red: 46/255, green: 16/255, blue: 22/255)   // #2E1016
    static let badgeGreenBg  = Color(red: 14/255, green: 44/255, blue: 32/255)   // #0E2C20
    static let badgeCyanBg   = Color(red: 16/255, green: 42/255, blue: 54/255)   // #102A36
    static let badgeAmberBg  = Color(red: 48/255, green: 36/255, blue: 14/255)   // #30240E

    // Viền & Đường kẻ
    static let borderOuter   = Color(red: 46/255, green: 52/255, blue: 66/255)   // #2E3442
    static let borderCard    = Color(red: 50/255, green: 56/255, blue: 70/255)   // #323846
    static let borderRow     = Color(red: 44/255, green: 50/255, blue: 64/255)   // #2C3240
    static let borderActive  = Color(red: 62/255, green: 72/255, blue: 92/255)   // #3E485C
    static let borderRed     = Color(red: 168/255, green: 46/255, blue: 58/255)  // #A82E3A
    static let borderGreen   = Color(red: 48/255, green: 158/255, blue: 108/255) // #309E6C
    static let borderCyan    = Color(red: 52/255, green: 146/255, blue: 184/255) // #3492B8
    static let borderAmber   = Color(red: 168/255, green: 124/255, blue: 36/255) // #A87C24
    static let hairline      = Color(red: 36/255, green: 41/255, blue: 54/255)   // #242936

    // Chữ & Nhấn màu Neon sắc
    static let textMuted     = Color(red: 118/255, green: 128/255, blue: 148/255) // #768094
    static let textSecondary = Color(red: 162/255, green: 172/255, blue: 192/255) // #A2ACC0
    static let textPrimary   = Color(red: 222/255, green: 229/255, blue: 242/255) // #DEE5F2
    static let textWhite     = Color(red: 250/255, green: 252/255, blue: 255/255) // #FAFCFF

    static let green         = Color(red: 52/255, green: 242/255, blue: 152/255)  // #34F298
    static let neonGreen     = Color(red: 108/255, green: 255/255, blue: 186/255) // #6CFFBA
    static let cyan          = Color(red: 86/255, green: 214/255, blue: 248/255)  // #56D6F8
    static let amber         = Color(red: 255/255, green: 198/255, blue: 56/255)  // #FFC638
    static let hazardYellow  = Color(red: 250/255, green: 204/255, blue: 21/255)  // #FACC15
    static let slate         = Color(red: 138/255, green: 148/255, blue: 168/255) // #8A94A8
    static let red           = Color(red: 255/255, green: 68/255, blue: 82/255)   // #FF4452
    static let neonRed       = Color(red: 255/255, green: 120/255, blue: 130/255) // #FF7882

    // Logo LED ZERO
    static let logoBaseRGB: (r: Double, g: Double, b: Double) = (112.0 / 255.0, 120.0 / 255.0, 138.0 / 255.0)
    static let logoPeakRGB: (r: Double, g: Double, b: Double) = (250.0 / 255.0, 252.0 / 255.0, 255.0 / 255.0)

    // Logo LED chế độ ĐẾM NGƯỢC (vàng cam cháy)
    static let logoWarnDimRGB: (r: Double, g: Double, b: Double)  = (138.0 / 255.0, 88.0 / 255.0, 18.0 / 255.0)
    static let logoWarnPeakRGB: (r: Double, g: Double, b: Double) = (255.0 / 255.0, 218.0 / 255.0, 72.0 / 255.0)

    // Logo LED chế độ BLACKOUT SEV-1 (đỏ rực báo động — luôn sáng rõ không bị xỉn)
    static let logoRedDimRGB: (r: Double, g: Double, b: Double)   = (145.0 / 255.0, 26.0 / 255.0, 36.0 / 255.0)
    static let logoRedPeakRGB: (r: Double, g: Double, b: Double)  = (255.0 / 255.0, 82.0 / 255.0, 96.0 / 255.0)
}

enum ZeroHaptics {
    static func soft() {
        let gen = UIImpactFeedbackGenerator(style: .soft)
        gen.impactOccurred()
    }

    static func light() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }

    static func heavy() {
        let gen = UIImpactFeedbackGenerator(style: .heavy)
        gen.impactOccurred()
    }

    static func success() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }

    static func warning() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.warning)
    }

    static func error() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.error)
    }
}
