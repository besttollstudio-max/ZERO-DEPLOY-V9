import Foundation
import SwiftUI

struct RGBColor {
    let r: Double
    let g: Double
    let b: Double
}

struct PaletteRamp {
    let shadow: RGBColor
    let mid: RGBColor
    let highlight: RGBColor
}

enum HairStyleOption: Int, CaseIterable, Identifiable {
    case leafGreen = 0
    case skyCyan = 1
    case cobaltBlue = 2
    case jetBlack = 3
    case warmOrange = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .leafGreen: return "Tóc lá cây"
        case .skyCyan: return "Tóc xanh da"
        case .cobaltBlue: return "Tóc xanh"
        case .jetBlack: return "Tóc đen"
        case .warmOrange: return "Tóc cam"
        }
    }

    var isDefaultOlive: Bool { self == .leafGreen }

    var palette: PaletteRamp {
        switch self {
        case .leafGreen:
            return PaletteRamp(
                shadow: RGBColor(r: 78, g: 86, b: 26),
                mid: RGBColor(r: 129, g: 135, b: 71),
                highlight: RGBColor(r: 168, g: 176, b: 108)
            )
        case .skyCyan:
            return PaletteRamp(
                shadow: RGBColor(r: 74, g: 132, b: 170),
                mid: RGBColor(r: 125, g: 188, b: 214),
                highlight: RGBColor(r: 172, g: 224, b: 242)
            )
        case .cobaltBlue:
            return PaletteRamp(
                shadow: RGBColor(r: 22, g: 48, b: 132),
                mid: RGBColor(r: 42, g: 78, b: 178),
                highlight: RGBColor(r: 76, g: 122, b: 222)
            )
        case .jetBlack:
            return PaletteRamp(
                shadow: RGBColor(r: 34, g: 36, b: 42),
                mid: RGBColor(r: 62, g: 64, b: 72),
                highlight: RGBColor(r: 98, g: 98, b: 108)
            )
        case .warmOrange:
            return PaletteRamp(
                shadow: RGBColor(r: 148, g: 82, b: 24),
                mid: RGBColor(r: 204, g: 134, b: 48),
                highlight: RGBColor(r: 240, g: 178, b: 68)
            )
        }
    }
}

enum OutfitOption: Int, CaseIterable, Identifiable {
    case swat = 0
    case sas = 1
    case seal = 2
    case delta = 3
    case cyber = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .swat: return "SWAT"
        case .sas: return "SAS"
        case .seal: return "SEAL"
        case .delta: return "DELTA"
        case .cyber: return "CYBER"
        }
    }

    var isDefaultSwat: Bool { self == .swat }

    var bonusHP: Int { self == .swat ? 400 : 0 }
    var bonusArmor: Int { self == .sas ? 20 : 0 }
    var bonusDamage: Int { self == .seal ? 20 : 0 }
    var bonusLuck: Int { self == .delta ? 40 : 0 }
    var bonusTeam: Int { self == .cyber ? 40 : 0 }

    var shirtPalette: PaletteRamp {
        switch self {
        case .swat:
            return PaletteRamp(
                shadow: RGBColor(r: 72, g: 83, b: 48),
                mid: RGBColor(r: 124, g: 138, b: 84),
                highlight: RGBColor(r: 162, g: 174, b: 120)
            )
        case .sas:
            return PaletteRamp(
                shadow: RGBColor(r: 52, g: 62, b: 42),
                mid: RGBColor(r: 86, g: 102, b: 68),
                highlight: RGBColor(r: 118, g: 134, b: 94)
            )
        case .seal:
            return PaletteRamp(
                shadow: RGBColor(r: 42, g: 54, b: 74),
                mid: RGBColor(r: 76, g: 98, b: 132),
                highlight: RGBColor(r: 114, g: 140, b: 176)
            )
        case .delta:
            return PaletteRamp(
                shadow: RGBColor(r: 36, g: 38, b: 42),
                mid: RGBColor(r: 68, g: 72, b: 78),
                highlight: RGBColor(r: 104, g: 108, b: 116)
            )
        case .cyber:
            return PaletteRamp(
                shadow: RGBColor(r: 78, g: 24, b: 28),
                mid: RGBColor(r: 128, g: 48, b: 54),
                highlight: RGBColor(r: 172, g: 76, b: 84)
            )
        }
    }

    var backpackPalette: PaletteRamp {
        switch self {
        case .swat:
            return PaletteRamp(
                shadow: RGBColor(r: 51, g: 62, b: 32),
                mid: RGBColor(r: 93, g: 109, b: 47),
                highlight: RGBColor(r: 128, g: 142, b: 68)
            )
        case .sas:
            return PaletteRamp(
                shadow: RGBColor(r: 52, g: 62, b: 40),
                mid: RGBColor(r: 78, g: 90, b: 56),
                highlight: RGBColor(r: 102, g: 114, b: 78)
            )
        case .seal:
            return PaletteRamp(
                shadow: RGBColor(r: 50, g: 60, b: 72),
                mid: RGBColor(r: 76, g: 92, b: 108),
                highlight: RGBColor(r: 104, g: 120, b: 138)
            )
        case .delta:
            return PaletteRamp(
                shadow: RGBColor(r: 46, g: 48, b: 52),
                mid: RGBColor(r: 78, g: 82, b: 86),
                highlight: RGBColor(r: 112, g: 116, b: 122)
            )
        case .cyber:
            return PaletteRamp(
                shadow: RGBColor(r: 66, g: 54, b: 38),
                mid: RGBColor(r: 98, g: 80, b: 54),
                highlight: RGBColor(r: 128, g: 104, b: 72)
            )
        }
    }
}

enum WeaponOption: Int, CaseIterable, Identifiable {
    case mg42 = 0
    case at = 1
    case k98 = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .mg42: return "MG42"
        case .at: return "AT"
        case .k98: return "K98"
        }
    }

    var bulletCount: Int {
        switch self {
        case .mg42: return 3
        case .at: return 1
        case .k98: return 1
        }
    }

    var baseDamage: Int {
        switch self {
        case .mg42: return 70
        case .at: return 160
        case .k98: return 130
        }
    }

    var baseSpeed: Int {
        switch self {
        case .mg42: return 350
        case .at: return 320
        case .k98: return 370
        }
    }

    var summary: String {
        switch self {
        case .mg42: return "Súng máy bắn liên thanh 3 viên mỗi lượt"
        case .at: return "Pháo chống tăng sát thương nổ rộng 1 viên"
        case .k98: return "Súng trường bắn tỉa chính xác cao, chạy nhanh"
        }
    }
}

enum LobbyNPC: Int, CaseIterable, Identifiable {
    case quanNhu = 0
    case tinhBao = 1
    case doiTruong = 2
    case chiHuy = 3

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .quanNhu: return "Quân nhu"
        case .tinhBao: return "Tình báo"
        case .doiTruong: return "Đội trưởng"
        case .chiHuy: return "Chỉ huy"
        }
    }

    var subtitle: String {
        switch self {
        case .quanNhu: return "Cửa hàng trang bị & Đổi ngoại hình"
        case .tinhBao: return "Thông tin đặc nhiệm & Chỉ số chiến đấu"
        case .doiTruong: return "Quản lý Biệt đội & Bảng xếp hạng"
        case .chiHuy: return "Phòng chiến đấu & Bản đồ huấn luyện"
        }
    }

    var mapX: CGFloat {
        switch self {
        case .quanNhu: return 191
        case .tinhBao: return 445
        case .doiTruong: return 694
        case .chiHuy: return 949
        }
    }
}

final class GameSession: ObservableObject {
    @Published var playerName: String = ""
    @Published var hair: HairStyleOption = .leafGreen
    @Published var outfit: OutfitOption = .swat
    @Published var weapon: WeaponOption = .mg42
    @Published var coins: Int = 50_000
    @Published var gems: Int = 100
    @Published var isInLobby: Bool = false

    private let defaults = UserDefaults.standard

    init() {
        if let savedName = defaults.string(forKey: "ma3_name") {
            self.playerName = savedName
        }
        if let rawHair = defaults.object(forKey: "ma3_hair") as? Int,
           let h = HairStyleOption(rawValue: rawHair) {
            self.hair = h
        }
        if let rawOutfit = defaults.object(forKey: "ma3_outfit") as? Int,
           let o = OutfitOption(rawValue: rawOutfit) {
            self.outfit = o
        }
        if let rawWeapon = defaults.object(forKey: "ma3_weapon") as? Int,
           let w = WeaponOption(rawValue: rawWeapon) {
            self.weapon = w
        }
    }

    var displayName: String {
        let trimmed = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Army3.Vn" : trimmed
    }

    var totalHP: Int { outfit.bonusHP }
    var totalArmor: Int { outfit.bonusArmor }
    var totalDamage: Int { weapon.baseDamage + outfit.bonusDamage }
    var totalLuck: Int { outfit.bonusLuck }
    var totalTeam: Int { outfit.bonusTeam }
    var totalSpeed: Int { weapon.baseSpeed }

    func cycleHair() {
        let all = HairStyleOption.allCases
        hair = all[(hair.rawValue + 1) % all.count]
        saveProfile()
    }

    func cycleOutfit() {
        let all = OutfitOption.allCases
        outfit = all[(outfit.rawValue + 1) % all.count]
        saveProfile()
    }

    func cycleWeapon() {
        let all = WeaponOption.allCases
        weapon = all[(weapon.rawValue + 1) % all.count]
        saveProfile()
    }

    func saveProfile() {
        defaults.set(playerName, forKey: "ma3_name")
        defaults.set(hair.rawValue, forKey: "ma3_hair")
        defaults.set(outfit.rawValue, forKey: "ma3_outfit")
        defaults.set(weapon.rawValue, forKey: "ma3_weapon")
    }
}
