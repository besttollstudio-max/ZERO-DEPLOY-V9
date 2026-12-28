import Foundation
import SwiftUI

enum HairStyle: String, CaseIterable, Identifiable {
    case green
    case yellow
    case red
    case blue
    case black

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .green:  return "Tóc lá cây"
        case .yellow: return "Tóc vàng"
        case .red:    return "Tóc đỏ"
        case .blue:   return "Tóc xanh dương"
        case .black:  return "Tóc đen"
        }
    }

    var headAssetName: String {
        return "chibi_head_\(rawValue)"
    }
}

enum CharacterClass: String, CaseIterable, Identifiable {
    case delta = "DELTA"
    case cyber = "CYBER"
    case swat  = "SWAT"
    case sas   = "SAS"
    case seal  = "SEAL"

    var id: String { rawValue }

    var assetKey: String {
        return rawValue.lowercased()
    }

    var torsoAssetName: String    { "chibi_torso_\(assetKey)" }
    var legBackAssetName: String  { "chibi_leg_back_\(assetKey)" }
    var legFrontAssetName: String { "chibi_leg_front_\(assetKey)" }
    var frontArmAssetName: String { "chibi_front_arm_\(assetKey)" }
    var backArmAssetName: String  { "chibi_back_arm_\(assetKey)" }

    var bonusHP: Int     { self == .swat  ? 400 : 0 }
    var bonusArmor: Int  { self == .sas   ? 20  : 0 }
    var bonusDamage: Int { self == .seal  ? 20  : 0 }
    var bonusStar: Int   { self == .delta ? 40  : 0 }
    var bonusTeam: Int   { self == .cyber ? 40  : 0 }
}

enum WeaponType: String, CaseIterable, Identifiable {
    case k98  = "K98"
    case mg42 = "MG42"
    case at   = "AT"

    var id: String { rawValue }

    var assetName: String {
        return "gun_\(rawValue.lowercased())"
    }

    var bulletCount: Int {
        switch self {
        case .k98:  return 2
        case .mg42: return 3
        case .at:   return 1
        }
    }

    var baseDamage: Int {
        switch self {
        case .k98:  return 125
        case .mg42: return 70
        case .at:   return 280
        }
    }

    var explosionRange: Int {
        switch self {
        case .k98:  return 250
        case .mg42: return 350
        case .at:   return 280
        }
    }
}

struct CharacterStats {
    let hp: Int
    let armor: Int
    let damage: Int
    let star: Int
    let team: Int
    let range: Int
}

final class GameConfigStore: ObservableObject {
    @Published var characterName: String = ""
    @Published var hair: HairStyle = .green
    @Published var characterClass: CharacterClass = .seal
    @Published var weapon: WeaponType = .at
    @Published var isInLobby: Bool = false

    var resolvedName: String {
        let trimmed = characterName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Chiến Binh" : trimmed
    }

    var stats: CharacterStats {
        CharacterStats(
            hp: characterClass.bonusHP,
            armor: characterClass.bonusArmor,
            damage: weapon.baseDamage + characterClass.bonusDamage,
            star: characterClass.bonusStar,
            team: characterClass.bonusTeam,
            range: weapon.explosionRange
        )
    }

    func cycleHair() {
        let all = HairStyle.allCases
        if let idx = all.firstIndex(of: hair) {
            hair = all[(idx + 1) % all.count]
        }
    }

    func cycleClass() {
        let all = CharacterClass.allCases
        if let idx = all.firstIndex(of: characterClass) {
            characterClass = all[(idx + 1) % all.count]
        }
    }

    func cycleWeapon() {
        let all = WeaponType.allCases
        if let idx = all.firstIndex(of: weapon) {
            weapon = all[(idx + 1) % all.count]
        }
    }
}
