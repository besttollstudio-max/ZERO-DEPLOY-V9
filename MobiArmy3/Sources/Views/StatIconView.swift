import SwiftUI

enum ArmyStatKind {
    case hp
    case armor
    case attack
    case luck
    case team
    case speed

    var assetName: String {
        switch self {
        case .hp:     return "icon_hp"
        case .armor:  return "icon_armor"
        case .attack: return "icon_attack"
        case .luck:   return "icon_luck"
        case .team:   return "icon_team"
        case .speed:  return "icon_speed"
        }
    }

    var label: String {
        switch self {
        case .hp:     return "Sinh lực"
        case .armor:  return "Phòng thủ"
        case .attack: return "Sát thương"
        case .luck:   return "May mắn"
        case .team:   return "Đồng đội"
        case .speed:  return "Thể lực"
        }
    }
}

struct StatBadgeItem: View {
    let kind: ArmyStatKind
    let value: Int

    var body: some View {
        HStack(spacing: 7) {
            Image(kind.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: 31, height: 31)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .shadow(color: Color.black.opacity(0.20), radius: 1.5, x: 0, y: 1)

            Text("\(value)")
                .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                .foregroundColor(Color(hex: 0x062038))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(minWidth: 28, alignment: .leading)
        }
        .accessibilityLabel("\(kind.label): \(value)")
    }
}
