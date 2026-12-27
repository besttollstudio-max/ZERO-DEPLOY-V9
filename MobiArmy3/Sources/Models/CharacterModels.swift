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
    case brown = "Tóc nâu đỏ"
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
        case .brown:  return "hair_brown"
        case .red:    return "hair_red"
        case .blue:   return "hair_blue"
        case .purple: return "hair_purple"
        case .black:  return "hair_black"
        case .white:  return "hair_white"
        }
    }
}

/// 5 bộ trang bị đặc nhiệm chuẩn gốc Mobi Army 3 (cấp khởi đầu cộng 0, thiên hướng +5% khi nâng cấp)
enum OutfitOption: String, CaseIterable, Identifiable, Codable {
    case seal = "SEAL"
    case swat = "SWAT"
    case sas = "SAS"
    case delta = "DELTA"
    case cyber = "CYBER"

    var id: String { rawValue }

    var assetName: String {
        switch self {
        case .seal:  return "outfit_seal"
        case .swat:  return "outfit_swat"
        case .sas:   return "outfit_sas"
        case .delta: return "outfit_delta"
        case .cyber: return "outfit_cyber"
        }
    }

    var specialtyBadge: String {
        switch self {
        case .seal:  return "Hệ Giáp (+5% Chống đỡ khi nâng cấp)"
        case .swat:  return "Hệ Máu (+5% Sinh lực khi nâng cấp)"
        case .sas:   return "Hệ Công (+5% Sát thương khi nâng cấp)"
        case .delta: return "Hệ Chí mạng (+5% May mắn khi nâng cấp)"
        case .cyber: return "Hệ Hỗ trợ (+5% Đồng đội khi nâng cấp)"
        }
    }

    var descriptionText: String {
        switch self {
        case .seal:  return "Đặc nhiệm Hải quân khởi đầu chuẩn Mobi Army 3"
        case .swat:  return "Đội phản ứng nhanh giáp xanh đen chuyên chống chịu"
        case .sas:   return "Đặc nhiệm rừng rậm rằn ri thiên về hỏa lực"
        case .delta: return "Lực lượng sa mạc cơ động, chuẩn xác và may mắn"
        case .cyber: return "Trang bị công nghệ cao hỗ trợ tác chiến đồng đội"
        }
    }

    /// Ở màn tạo nhân vật cấp 1 gốc của Mobi Army 3, cả 5 bộ khởi đầu cộng 0 chỉ số
    var bonusStats: ArmyStats {
        ArmyStats(hp: 0, armor: 0, attack: 0, luck: 0, team: 0, speed: 0)
    }
}

/// 6 khẩu súng quân sự khởi đầu chuẩn Mobi Army 3 (mặc định Lazer 620)
enum WeaponOption: String, CaseIterable, Identifiable, Codable {
    case lazer = "Lazer"
    case vulcan = "M61 Vulcan"
    case gp30 = "GP-30 40 mm"
    case dragunov = "Dragunov SVU"
    case javelin = "Javelin"
    case mortar = "Súng cối 90mm"

    var id: String { rawValue }

    var assetName: String {
        switch self {
        case .lazer:    return "weapon_lazer"
        case .vulcan:   return "weapon_vulcan"
        case .gp30:     return "weapon_gp30"
        case .dragunov: return "weapon_dragunov"
        case .javelin:  return "weapon_javelin"
        case .mortar:   return "weapon_mortar"
        }
    }

    var roleSummary: String {
        switch self {
        case .lazer:    return "Súng năng lượng cân bằng chuẩn tân thủ"
        case .vulcan:   return "Súng máy 6 nòng liên thanh, nạp đạn nhanh"
        case .gp30:     return "Phóng lựu 40mm phá đất gọn, cơ động tốt"
        case .dragunov: return "Súng bắn tỉa tầm xa chính xác, xuyên tốt"
        case .javelin:  return "Ống phóng tên lửa hạng nặng, sát thương cao"
        case .mortar:   return "Pháo cối 90mm đào hố cực sâu, hỏa lực mạnh"
        }
    }

    var beamColor: Color {
        switch self {
        case .lazer:    return Color(hex: 0x42F2FF)
        case .vulcan:   return Color(hex: 0xFFE066)
        case .gp30:     return Color(hex: 0xFF9F1C)
        case .dragunov: return Color(hex: 0xA8F0FF)
        case .javelin:  return Color(hex: 0xFF5252)
        case .mortar:   return Color(hex: 0xFF7B29)
        }
    }

    var baseStats: ArmyStats {
        switch self {
        case .lazer:
            return ArmyStats(hp: 0, armor: 0, attack: 620, luck: 0, team: 0, speed: 0)
        case .vulcan:
            return ArmyStats(hp: 0, armor: 0, attack: 580, luck: 0, team: 0, speed: 25)
        case .gp30:
            return ArmyStats(hp: 0, armor: 0, attack: 600, luck: 0, team: 0, speed: 15)
        case .dragunov:
            return ArmyStats(hp: 0, armor: 0, attack: 640, luck: 0, team: 0, speed: 10)
        case .javelin:
            return ArmyStats(hp: 0, armor: 0, attack: 660, luck: 0, team: 0, speed: 0)
        case .mortar:
            return ArmyStats(hp: 0, armor: 0, attack: 680, luck: 0, team: 0, speed: 0)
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
