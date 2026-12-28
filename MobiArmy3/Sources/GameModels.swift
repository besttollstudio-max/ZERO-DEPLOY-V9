import SwiftUI

enum AppScreen {
    case login
    case arena
}

enum SpritePack: String, CaseIterable, Identifiable {
    case khaki = "khaki"
    case blue = "blue"
    case ninja = "ninja"
    case iron = "iron"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .khaki: return "Kaki lính (Mặc định)"
        case .blue: return "CYBER (Xanh dương)"
        case .ninja: return "Ninja (Naruto)"
        case .iron: return "Iron Man"
        }
    }

    func frameImageName(_ index: Int) -> String {
        let clamped = max(0, min(16, index))
        return String(format: "%@_%02d", rawValue, clamped)
    }
}

struct HairOption: Identifiable, Equatable {
    let id: Int
    let name: String
    let hueDegrees: Double
    let saturation: Double
    let badgeColor: Color
}

struct OutfitOption: Identifiable, Equatable {
    let id: Int
    let name: String
    let pack: SpritePack
    let hueDegrees: Double
    let saturation: Double
    let bonusHP: Int
    let bonusArmor: Int
}

struct WeaponOption: Identifiable, Equatable {
    let id: Int
    let name: String
    let bulletCount: Int
    let attack: Int
    let reloadTime: Int
    let blastRadius: CGFloat
    let projectileColor: Color
    let desc: String
}

enum CharacterAnimState: String {
    case idle = "Idle"
    case aim = "Aim"
    case holster = "Holster"
    case unholster = "Unholster"
    case run = "Run"
}

enum LoginPreviewMode: String, CaseIterable {
    case autoDemo = "Tự động 17F"
    case idle = "Đứng thở"
    case aimSweep = "Quét góc ngắm"
    case runLoop = "Chạy đeo lưng"
}

struct SnowFlake: Identifiable {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var speedY: CGFloat
    var driftX: CGFloat
    var opacity: Double
}

struct Projectile: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var color: Color
    var radius: CGFloat
    var trail: [CGPoint] = []
}

struct BlastFX: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let maxRadius: CGFloat
    var progress: CGFloat = 0
}

struct FloatingDamage: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let text: String
    let color: Color
    var alpha: Double = 1.0
}

struct TrainingTarget: Identifiable {
    let id: Int
    var x: CGFloat
    var hp: Int
    let maxHP: Int
    var hitFlash: Double = 0
}

struct ZeroTheme {
    static let bgOuter = Color(hex: 0x0C0E12)
    static let bgCard = Color(hex: 0x14171F)
    static let bgInput = Color(hex: 0x1A1E28)
    static let cyan = Color(hex: 0x56D6F8)
    static let green = Color(hex: 0x40E894)
    static let amber = Color(hex: 0xF8C040)
    static let red = Color(hex: 0xF8525E)

    static let goldTop = Color(hex: 0xFFE680)
    static let goldMid = Color(hex: 0xF5B942)
    static let goldBottom = Color(hex: 0xD98A22)
    static let goldBorder = Color(hex: 0x6E3C0C)
    static let goldText = Color(hex: 0x3D1E04)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
