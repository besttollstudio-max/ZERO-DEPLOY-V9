import Foundation
import SwiftUI

enum AimMode: Int, CaseIterable, Identifiable {
    case rest = 0       // -16 deg (Standing idle & running carry)
    case straight = 1   //   0 deg (Aim & shoot straight ahead)
    case diagonal = 2   // +42 deg (Aim & shoot diagonally up)
    case straightUp = 3 // +84 deg (Aim & shoot vertically up)

    var id: Int { rawValue }

    var angleRadians: CGFloat {
        switch self {
        case .rest:       return -0.28 // ~ -16 deg
        case .straight:   return 0.0   //   0 deg
        case .diagonal:   return 0.73  // ~ +42 deg
        case .straightUp: return 1.46  // ~ +84 deg
        }
    }

    var headTiltRadians: CGFloat {
        switch self {
        case .rest:       return 0.0
        case .straight:   return 0.015
        case .diagonal:   return 0.11
        case .straightUp: return 0.22
        }
    }

    var label: String {
        switch self {
        case .rest:       return "Đứng"
        case .straight:   return "Thẳng 0°"
        case .diagonal:   return "Chéo 42°"
        case .straightUp: return "Lên 84°"
        }
    }

    func steppedUp() -> AimMode {
        let next = min(AimMode.straightUp.rawValue, rawValue + 1)
        return AimMode(rawValue: next) ?? .straightUp
    }

    func steppedDown() -> AimMode {
        let prev = max(AimMode.rest.rawValue, rawValue - 1)
        return AimMode(rawValue: prev) ?? .rest
    }
}

enum HairStyle: String, CaseIterable, Identifiable {
    case teal
    case black
    case orange
    case green
    case sky

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .teal:   return "Tóc xanh"
        case .black:  return "Tóc đen"
        case .orange: return "Tóc cam"
        case .green:  return "Tóc lá cây"
        case .sky:    return "Tóc xanh da"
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

    var assetKey: String { rawValue.lowercased() }

    var torsoAssetName: String    { "chibi_torso_\(assetKey)" }
    var legLeftAssetName: String  { "chibi_leg_left_\(assetKey)" }
    var legRightAssetName: String { "chibi_leg_right_\(assetKey)" }

    var bonusHP: Int     { self == .swat  ? 400 : 0 }
    var bonusArmor: Int  { self == .sas   ? 20  : 0 }
    var bonusDamage: Int { self == .seal  ? 20  : 0 }
    var bonusStar: Int   { self == .delta ? 40  : 0 }
    var bonusTeam: Int   { self == .cyber ? 40  : 0 }
}

enum WeaponType: String, CaseIterable, Identifiable {
    case at   = "AT"
    case k98  = "K98"
    case mg42 = "MG42"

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
    @Published var hair: HairStyle = .teal
    @Published var characterClass: CharacterClass = .delta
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
