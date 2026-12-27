import SwiftUI

struct ArmyStats: Equatable, Codable {
    var hp: Int
    var armor: Int
    var attack: Int
    var luck: Int
    var team: Int
    var speed: Int

    static func + (lhs: ArmyStats, rhs: ArmyStats) -> ArmyStats {
        ArmyStats(
            hp: lhs.hp + rhs.hp,
            armor: lhs.armor + rhs.armor,
            attack: lhs.attack + rhs.attack,
            luck: lhs.luck + rhs.luck,
            team: lhs.team + rhs.team,
            speed: lhs.speed + rhs.speed
        )
    }
}

enum HairColorOption: String, CaseIterable, Identifiable, Codable {
    case green = "Tóc lá cây"
    case gold = "Tóc vàng"
    case red = "Tóc đỏ"
    case blue = "Tóc xanh"
    case purple = "Tóc tím"
    case black = "Tóc đen"
    case white = "Tóc trắng"

    var id: String { rawValue }

    var assetName: String {
        switch self {
        case .green:  return "hair_green"
        case .gold:   return "hair_gold"
        case .red:    return "hair_red"
        case .blue:   return "hair_blue"
        case .purple: return "hair_purple"
        case .black:  return "hair_black"
        case .white:  return "hair_white"
        }
    }
}

/// Bộ đồ / Trang phục nhân vật chuẩn Mobi Army 3 (SEAL, SWAT, Đặc nhiệm, Cảnh sát, Phi công, Ninja)
enum OutfitOption: String, CaseIterable, Identifiable, Codable {
    case seal = "SEAL"
    case swat = "SWAT"
    case dacNhiem = "Đặc nhiệm"
    case canhSat = "Cảnh sát"
    case phiCong = "Phi công"
    case ninja = "Ninja"

    var id: String { rawValue }

    var assetName: String {
        switch self {
        case .seal:     return "outfit_seal"
        case .swat:     return "outfit_swat"
        case .dacNhiem: return "outfit_dacnhiem"
        case .canhSat:  return "outfit_canhsat"
        case .phiCong:  return "outfit_phicong"
        case .ninja:    return "outfit_ninja"
        }
    }

    var descriptionText: String {
        switch self {
        case .seal:     return "Bộ đồ đặc nhiệm Hải quân chuẩn khởi đầu Army 3"
        case .swat:     return "Giáp chống đạn SWAT - Tăng sinh lực và phòng thủ"
        case .dacNhiem: return "Trang phục rằn ri Đặc nhiệm - Cân bằng công thủ"
        case .canhSat:  return "Đồng phục Cảnh sát cơ động - Hỗ trợ đồng đội tốt"
        case .phiCong:  return "Đồ bay Phi công - Nhẹ nhàng, tăng tốc độ di chuyển"
        case .ninja:    return "Giáp đỏ Ninja - Tăng may mắn và né tránh linh hoạt"
        }
    }

    var bonusStats: ArmyStats {
        switch self {
        case .seal:
            return ArmyStats(hp: 0, armor: 0, attack: 0, luck: 0, team: 0, speed: 0)
        case .swat:
            return ArmyStats(hp: 60, armor: 30, attack: 0, luck: 0, team: 10, speed: 0)
        case .dacNhiem:
            return ArmyStats(hp: 30, armor: 15, attack: 20, luck: 10, team: 0, speed: 10)
        case .canhSat:
            return ArmyStats(hp: 40, armor: 20, attack: 0, luck: 15, team: 30, speed: 5)
        case .phiCong:
            return ArmyStats(hp: 10, armor: 5, attack: 10, luck: 15, team: 5, speed: 35)
        case .ninja:
            return ArmyStats(hp: 0, armor: 0, attack: 30, luck: 35, team: 0, speed: 30)
        }
    }
}

enum WeaponOption: String, CaseIterable, Identifiable, Codable {
    case lazer = "Lazer"
    case daiLien = "Đại liên"
    case bazooka = "Bazooka"
    case tenLua = "Tên lửa"
    case sungDien = "Súng điện"
    case sungLua = "Súng lửa"

    var id: String { rawValue }

    var assetName: String {
        switch self {
        case .lazer:    return "weapon_lazer"
        case .daiLien:  return "weapon_dailien"
        case .bazooka:  return "weapon_bazooka"
        case .tenLua:   return "weapon_tenlua"
        case .sungDien: return "weapon_sungdien"
        case .sungLua:  return "weapon_sunglua"
        }
    }

    var beamColor: Color {
        switch self {
        case .lazer:    return Color(hex: 0xB8FF3B)
        case .daiLien:  return Color(hex: 0xFFE066)
        case .bazooka:  return Color(hex: 0xFF6B35)
        case .tenLua:   return Color(hex: 0xFF4757)
        case .sungDien: return Color(hex: 0x5CEEFF)
        case .sungLua:  return Color(hex: 0xFF9F1C)
        }
    }

    var baseStats: ArmyStats {
        switch self {
        case .lazer:
            return ArmyStats(hp: 0, armor: 0, attack: 620, luck: 0, team: 0, speed: 0)
        case .daiLien:
            return ArmyStats(hp: 0, armor: 0, attack: 580, luck: 15, team: 0, speed: 10)
        case .bazooka:
            return ArmyStats(hp: 40, armor: 10, attack: 680, luck: 0, team: 0, speed: 0)
        case .tenLua:
            return ArmyStats(hp: 0, armor: 10, attack: 650, luck: 10, team: 10, speed: 0)
        case .sungDien:
            return ArmyStats(hp: 0, armor: 0, attack: 610, luck: 20, team: 20, speed: 5)
        case .sungLua:
            return ArmyStats(hp: 30, armor: 5, attack: 640, luck: 5, team: 0, speed: 0)
        }
    }
}

struct ArmyCharacterProfile: Codable, Equatable {
    var playerName: String
    var hairColor: HairColorOption
    var outfit: OutfitOption
    var weapon: WeaponOption
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
