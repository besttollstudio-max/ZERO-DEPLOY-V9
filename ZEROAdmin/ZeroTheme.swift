import SwiftUI
import UIKit

/// 3 giao diện HUD động của ZERO ADMIN v1.4.0 — lưu bền vững trong UserDefaults
enum ZeroHUDTheme: String, CaseIterable, Identifiable {
    case classic  = "classic"
    case tactical = "tactical"
    case quantum  = "quantum"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .classic:  return "CLASSIC"
        case .tactical: return "TACTICAL"
        case .quantum:  return "QUANTUM"
        }
    }

    var hubSubtitle: String {
        switch self {
        case .classic:  return "CENTRAL COMMAND HUB"
        case .tactical: return "TAC-OPS // COMMAND CORE"
        case .quantum:  return "QUANTUM CORE COMMAND"
        }
    }

    var topMicroHeader: String {
        switch self {
        case .classic:  return "ZERO COMMAND BAY · LEVEL-01 · ENCRYPTED LINK"
        case .tactical: return "OPERATIONS CONTROL CENTER · LEVEL-01 · SECURITY DIRECTIVE"
        case .quantum:  return "QUANTUM NEURAL MATRIX · NODE-01 · HOLO-TELEMETRY"
        }
    }

    var hubBannerTitle: String {
        switch self {
        case .classic:  return "CENTRAL OPERATIONS HUB · ZERO COMMAND"
        case .tactical: return "TACTICAL DIRECTIVE: EXECUTIVE CONTROL"
        case .quantum:  return "QUANTUM OPERATIONAL MATRIX · CORE v1.4"
        }
    }

    var footerBannerTitle: String {
        switch self {
        case .classic:  return "LIVE TELEMETRY STREAMING · ZERO COMMAND v1.4.0"
        case .tactical: return "TACTICAL COMMAND CORE v1.4.0 · ENCRYPTED PROTOCOL"
        case .quantum:  return "ZERO QUANTUM CORE v1.4.0 // ENCRYPTED HOLO-LINK"
        }
    }

    var cornerBracketWidth: CGFloat {
        switch self {
        case .classic:  return 1.5
        case .tactical: return 2.2
        case .quantum:  return 1.6
        }
    }

    var cornerBracketLength: CGFloat {
        switch self {
        case .classic:  return 10
        case .tactical: return 13
        case .quantum:  return 11
        }
    }

    var chamferSize: CGFloat {
        switch self {
        case .classic:  return 9
        case .tactical: return 11
        case .quantum:  return 10
        }
    }

    var usesSegmentedBars: Bool {
        self == .tactical
    }

    var usesCircuitPattern: Bool {
        self == .quantum
    }
}

/// Bộ màu động tổng hợp theo (ZeroHUDTheme + ZeroPowerPhase).
/// Quy tắc ưu tiên an toàn: KILLSWITCH ARMED (.countdown) và SEV-1 BLACKOUT (.lockdown)
/// luôn ghi đè bảng màu toàn app sang tông Vàng/Đỏ báo động.
struct ZeroHUDPalette {
    let theme: ZeroHUDTheme
    let phase: ZeroPowerPhase

    var isHazardOverride: Bool {
        phase.isHazardVisible
    }

    var primaryAccent: Color {
        if phase == .lockdown { return ZeroTheme.red }
        if phase == .countdown { return ZeroTheme.hazardYellow }
        switch theme {
        case .classic:  return ZeroTheme.green
        case .tactical: return ZeroTheme.hazardYellow
        case .quantum:  return ZeroTheme.quantumCyan
        }
    }

    var secondaryAccent: Color {
        if phase == .lockdown { return ZeroTheme.neonRed }
        if phase == .countdown { return ZeroTheme.red }
        switch theme {
        case .classic:  return ZeroTheme.cyan
        case .tactical: return ZeroTheme.red
        case .quantum:  return ZeroTheme.quantumPurple
        }
    }

    var tertiaryAccent: Color {
        if phase == .lockdown { return ZeroTheme.hazardYellow }
        if phase == .countdown { return ZeroTheme.amber }
        switch theme {
        case .classic:  return ZeroTheme.hazardYellow
        case .tactical: return ZeroTheme.amber
        case .quantum:  return ZeroTheme.green
        }
    }

    var cardBorder: Color {
        if phase == .lockdown { return ZeroTheme.red.opacity(0.88) }
        if phase == .countdown { return ZeroTheme.hazardYellow.opacity(0.85) }
        switch theme {
        case .classic:  return ZeroTheme.green.opacity(0.58)
        case .tactical: return ZeroTheme.hazardYellow.opacity(0.72)
        case .quantum:  return ZeroTheme.quantumCyan.opacity(0.68)
        }
    }

    var activeBorder: Color {
        if phase == .lockdown { return ZeroTheme.red }
        if phase == .countdown { return ZeroTheme.hazardYellow }
        switch theme {
        case .classic:  return ZeroTheme.cyan
        case .tactical: return ZeroTheme.red
        case .quantum:  return ZeroTheme.quantumPurple
        }
    }

    var bracketColor: Color {
        if phase == .lockdown { return ZeroTheme.red }
        if phase == .countdown { return ZeroTheme.hazardYellow }
        switch theme {
        case .classic:  return ZeroTheme.green
        case .tactical: return ZeroTheme.hazardYellow
        case .quantum:  return ZeroTheme.quantumCyan
        }
    }

    var secondaryBracketColor: Color {
        if phase == .lockdown { return ZeroTheme.hazardYellow }
        if phase == .countdown { return ZeroTheme.red }
        switch theme {
        case .classic:  return ZeroTheme.hazardYellow
        case .tactical: return ZeroTheme.red
        case .quantum:  return ZeroTheme.quantumPurple
        }
    }

    var badgeBg: Color {
        if phase == .lockdown { return ZeroTheme.badgeRedBg }
        if phase == .countdown { return ZeroTheme.badgeAmberBg }
        switch theme {
        case .classic:  return ZeroTheme.badgeCyanBg
        case .tactical: return ZeroTheme.badgeAmberBg
        case .quantum:  return ZeroTheme.badgeQuantumBg
        }
    }

    var glassTint: Color {
        if phase == .lockdown { return ZeroTheme.red }
        if phase == .countdown { return ZeroTheme.amber }
        switch theme {
        case .classic:  return ZeroTheme.green
        case .tactical: return ZeroTheme.red
        case .quantum:  return ZeroTheme.quantumCyan
        }
    }

    var accentGradient: LinearGradient {
        LinearGradient(
            colors: [primaryAccent, secondaryAccent],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    var cardTintBackground: Color {
        if phase == .lockdown { return Color(red: 28/255, green: 10/255, blue: 14/255) }
        if phase == .countdown { return Color(red: 28/255, green: 19/255, blue: 10/255) }
        return ZeroTheme.bgInner
    }

    static func resolve(theme: ZeroHUDTheme, phase: ZeroPowerPhase) -> ZeroHUDPalette {
        ZeroHUDPalette(theme: theme, phase: phase)
    }
}

/// Bảng màu Dark Tactical HUD — Industrial Sci-Fi Cinema Armor
enum ZeroTheme {
    // Nền sâu kiểu thép tối màn ảnh rạp
    static let bgOuter        = Color(red: 7/255, green: 9/255, blue: 13/255)     // #07090D
    static let bgInner        = Color(red: 13/255, green: 16/255, blue: 22/255)   // #0D1016
    static let bgArmorDeep    = Color(red: 10/255, green: 12/255, blue: 17/255)   // #0A0C11
    static let bgRow          = Color(red: 18/255, green: 22/255, blue: 30/255)   // #12161E
    static let bgInput        = Color(red: 22/255, green: 26/255, blue: 35/255)   // #161A23
    static let bgAvatar       = Color(red: 30/255, green: 36/255, blue: 48/255)   // #1E2430

    // Nền Badge
    static let badgeRedBg     = Color(red: 52/255, green: 14/255, blue: 18/255)   // #340E12
    static let badgeGreenBg   = Color(red: 12/255, green: 48/255, blue: 34/255)   // #0C3022
    static let badgeCyanBg    = Color(red: 12/255, green: 44/255, blue: 56/255)   // #0C2C38
    static let badgeAmberBg   = Color(red: 54/255, green: 36/255, blue: 10/255)   // #36240A
    static let badgePurpleBg  = Color(red: 44/255, green: 14/255, blue: 62/255)   // #2C0E3E
    static let badgeQuantumBg = Color(red: 12/255, green: 38/255, blue: 58/255)   // #0C263A

    // Viền & Đường kẻ
    static let borderOuter    = Color(red: 46/255, green: 52/255, blue: 66/255)
    static let borderCard     = Color(red: 54/255, green: 62/255, blue: 78/255)
    static let borderRow      = Color(red: 44/255, green: 50/255, blue: 66/255)
    static let borderActive   = Color(red: 72/255, green: 84/255, blue: 108/255)
    static let borderRed      = Color(red: 210/255, green: 52/255, blue: 64/255)
    static let borderGreen    = Color(red: 52/255, green: 188/255, blue: 126/255)
    static let borderCyan     = Color(red: 56/255, green: 174/255, blue: 214/255)
    static let borderAmber    = Color(red: 218/255, green: 158/255, blue: 32/255)
    static let borderPurple   = Color(red: 168/255, green: 58/255, blue: 235/255)
    static let hairline       = Color(red: 36/255, green: 42/255, blue: 56/255)

    // Chữ & Nhấn màu Neon sắc rực
    static let textMuted      = Color(red: 124/255, green: 134/255, blue: 154/255)
    static let textSecondary  = Color(red: 176/255, green: 186/255, blue: 206/255)
    static let textPrimary    = Color(red: 228/255, green: 235/255, blue: 248/255)
    static let textWhite      = Color(red: 252/255, green: 253/255, blue: 255/255)

    // Classic & Tactical Palette
    static let green          = Color(red: 52/255, green: 242/255, blue: 152/255)  // #34F298
    static let neonGreen      = Color(red: 118/255, green: 255/255, blue: 192/255) // #76FFC0
    static let cyan           = Color(red: 78/255, green: 218/255, blue: 255/255)  // #4EDAFF
    static let amber          = Color(red: 255/255, green: 176/255, blue: 42/255)  // #FFB02A
    static let hazardYellow   = Color(red: 250/255, green: 204/255, blue: 21/255)  // #FACC15
    static let slate          = Color(red: 148/255, green: 162/255, blue: 186/255) // #94A2BA
    static let red            = Color(red: 255/255, green: 56/255, blue: 68/255)   // #FF3844
    static let neonRed        = Color(red: 255/255, green: 116/255, blue: 124/255) // #FF747C
    static let emberOrange    = Color(red: 255/255, green: 108/255, blue: 32/255)  // #FF6C20

    // Quantum Palette
    static let quantumCyan    = Color(red: 0/255, green: 240/255, blue: 255/255)   // #00F0FF
    static let quantumPurple  = Color(red: 189/255, green: 0/255, blue: 255/255)   // #BD00FF
    static let quantumLilac   = Color(red: 218/255, green: 132/255, blue: 255/255) // #DA84FF

    // Logo LED ZERO — CLASSIC (Vàng rực ấm pha Emerald ambient)
    static let logoBaseRGB: (r: Double, g: Double, b: Double)       = (232.0 / 255.0, 176.0 / 255.0, 44.0 / 255.0)
    static let logoPeakRGB: (r: Double, g: Double, b: Double)       = (255.0 / 255.0, 242.0 / 255.0, 160.0 / 255.0)

    // Logo LED ZERO — TACTICAL (Vàng Hazard chiến thuật cháy rực)
    static let logoTactDimRGB: (r: Double, g: Double, b: Double)    = (244.0 / 255.0, 166.0 / 255.0, 18.0 / 255.0)
    static let logoTactPeakRGB: (r: Double, g: Double, b: Double)   = (255.0 / 255.0, 232.0 / 255.0, 96.0 / 255.0)

    // Logo LED ZERO — QUANTUM (Chuyển sắc ngang Cyan #00F0FF -> Tím Neon #BD00FF)
    static let logoQuantLeftRGB: (r: Double, g: Double, b: Double)  = (0.0 / 255.0, 240.0 / 255.0, 255.0 / 255.0)
    static let logoQuantRightRGB: (r: Double, g: Double, b: Double) = (189.0 / 255.0, 40.0 / 255.0, 255.0 / 255.0)

    // Logo LED chế độ ĐẾM NGƯỢC
    static let logoWarnDimRGB: (r: Double, g: Double, b: Double)    = (185.0 / 255.0, 108.0 / 255.0, 16.0 / 255.0)
    static let logoWarnPeakRGB: (r: Double, g: Double, b: Double)   = (255.0 / 255.0, 224.0 / 255.0, 82.0 / 255.0)

    // Logo LED chế độ BLACKOUT SEV-1
    static let logoRedDimRGB: (r: Double, g: Double, b: Double)     = (165.0 / 255.0, 24.0 / 255.0, 34.0 / 255.0)
    static let logoRedPeakRGB: (r: Double, g: Double, b: Double)    = (255.0 / 255.0, 82.0 / 255.0, 96.0 / 255.0)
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
