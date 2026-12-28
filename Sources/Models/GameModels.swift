import SwiftUI

enum GrowthStage: String, CaseIterable, Codable, Identifiable {
    case newborn = "newborn"
    case mature = "mature"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .newborn: return "Sơ sinh (Tân thủ)"
        case .mature: return "Trưởng thành"
        }
    }

    /// Tỷ lệ chiều cao chuẩn so với NPC Ông Gohan / Moori / Paragus
    var heightRatioToNPC: CGFloat {
        switch self {
        case .newborn: return 0.64
        case .mature: return 1.02
        }
    }
}

enum ControlMode: String, CaseIterable, Codable {
    case dpad
    case joystick

    var displayName: String {
        self == .dpad ? "Phím mũi tên (D-Pad)" : "Cần gạt ảo (Joystick)"
    }
}

enum PlanetType: Int, CaseIterable, Codable, Identifiable {
    case earth = 0
    case namek = 1
    case saiyan = 2

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .earth: return "TRÁI ĐẤT"
        case .namek: return "NAMEK"
        case .saiyan: return "XAYDA"
        }
    }

    var shortName: String {
        switch self {
        case .earth: return "Trái Đất"
        case .namek: return "Namek"
        case .saiyan: return "Xayda"
        }
    }

    var starterHouseName: String {
        switch self {
        case .earth: return "Nhà ông Gohan"
        case .namek: return "Nhà Moori"
        case .saiyan: return "Nhà Paragus"
        }
    }

    var starterVillageName: String {
        switch self {
        case .earth: return "Làng Aru"
        case .namek: return "Làng Mori"
        case .saiyan: return "Làng Kakarot"
        }
    }

    var npcName: String {
        switch self {
        case .earth: return "Ông Gohan"
        case .namek: return "Ông Moori"
        case .saiyan: return "Ông Paragus"
        }
    }

    var npcImageName: String {
        switch self {
        case .earth: return "npc_gohan"
        case .namek: return "npc_moori"
        case .saiyan: return "npc_paragus"
        }
    }

    var badgeColor: Color {
        switch self {
        case .earth: return Color(red: 0.14, green: 0.56, blue: 0.94)
        case .namek: return Color(red: 0.20, green: 0.74, blue: 0.28)
        case .saiyan: return Color(red: 0.84, green: 0.20, blue: 0.22)
        }
    }

    var auraColor: Color {
        switch self {
        case .earth: return Color(red: 0.30, green: 0.82, blue: 1.0)
        case .namek: return Color(red: 0.34, green: 0.94, blue: 0.52)
        case .saiyan: return Color(red: 0.82, green: 0.38, blue: 1.0)
        }
    }

    var houseTint: Color {
        switch self {
        case .earth: return .clear
        case .namek: return Color(red: 0.06, green: 0.36, blue: 0.20).opacity(0.14)
        case .saiyan: return Color(red: 0.24, green: 0.08, blue: 0.22).opacity(0.16)
        }
    }

    var defaultPlaceholderName: String {
        switch self {
        case .earth: return "gohan123"
        case .namek: return "octieu123"
        case .saiyan: return "cadic123"
        }
    }

    var starterOutfitDescription: String {
        switch self {
        case .earth: return "Áo vải 3 lỗ · Quần vải đen"
        case .namek: return "Áo sợi len · Quần sợi len"
        case .saiyan: return "Áo vải thô · Quần vải thô"
        }
    }

    var statRatings: StatRating {
        switch self {
        case .earth:
            return StatRating(attack: 6, hp: 6, ki: 5, speed: 7, crit: 5)
        case .namek:
            return StatRating(attack: 4, hp: 7, ki: 7, speed: 4, crit: 5)
        case .saiyan:
            return StatRating(attack: 8, hp: 5, ki: 3, speed: 6, crit: 7)
        }
    }

    var baseHP: Int {
        switch self {
        case .earth: return 200
        case .namek: return 220
        case .saiyan: return 180
        }
    }

    var baseKI: Int {
        switch self {
        case .earth: return 100
        case .namek: return 200
        case .saiyan: return 100
        }
    }

    var baseDamage: Int {
        switch self {
        case .earth: return 15
        case .namek: return 12
        case .saiyan: return 20
        }
    }
}

struct StatRating: Codable, Equatable {
    let attack: Int
    let hp: Int
    let ki: Int
    let speed: Int
    let crit: Int
}

enum HairStyleID: String, CaseIterable, Codable, Identifiable {
    case gohan
    case krillin
    case yamcha
    case octieu
    case piccolo
    case kami
    case cadic
    case radic
    case kakalot

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gohan: return "Gohan"
        case .krillin: return "Krillin"
        case .yamcha: return "Yamcha"
        case .octieu: return "Ốc Tiêu"
        case .piccolo: return "Piccolo"
        case .kami: return "Kami"
        case .cadic: return "Cadic"
        case .radic: return "Radic"
        case .kakalot: return "Kakalot"
        }
    }

    var animSheetName: String { "anim_\(rawValue)" }
    var headImageName: String { "head_\(rawValue)" }

    var planet: PlanetType {
        switch self {
        case .gohan, .krillin, .yamcha: return .earth
        case .octieu, .piccolo, .kami: return .namek
        case .cadic, .radic, .kakalot: return .saiyan
        }
    }

    static func styles(for planet: PlanetType) -> [HairStyleID] {
        allCases.filter { $0.planet == planet }
    }
}

struct SkillTemplate: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let imageName: String
    let kiCost: Int
}

struct NROItem: Identifiable, Codable, Equatable {
    let id: Int
    let name: String
    let category: String
    let partID: Int
    let statText: String
    let requiredPower: Int
    var quantity: Int
    var isEquipped: Bool
}

struct PlayerCharacter: Codable, Equatable {
    var name: String
    var planet: PlanetType
    var hair: HairStyleID
    var growthStage: GrowthStage
    var unlockedAdvancedSkills: Bool
    var punchPracticeCount: Int
    var hp: Int
    var maxHP: Int
    var ki: Int
    var maxKI: Int
    var power: Int
    var potential: Int
    var gold: Int
    var gems: Int
    var questStep: Int
    var inventory: [NROItem]
    var chestItems: [NROItem]
}

enum ChibiAnimState: Equatable {
    case idle
    case run
    case punch
    case kick
    case fly
}

@MainActor
final class GameStore: ObservableObject {
    @Published var character: PlayerCharacter?
    @Published var systemLogs: [String] = []
    @Published var controlMode: ControlMode = .dpad

    private let saveKey = "nro_chibi_saved_character_v1_2"

    init() {
        loadSavedCharacter()
    }

    func createCharacter(name: String, planet: PlanetType, hair: HairStyleID) {
        let newChar = PlayerCharacter(
            name: name,
            planet: planet,
            hair: hair,
            growthStage: .newborn,
            unlockedAdvancedSkills: false,
            punchPracticeCount: 0,
            hp: planet.baseHP,
            maxHP: planet.baseHP,
            ki: planet.baseKI,
            maxKI: planet.baseKI,
            power: 2000,
            potential: 2000,
            gold: 500,
            gems: 20,
            questStep: 0,
            inventory: StarterDatabase.starterInventory(for: planet),
            chestItems: StarterDatabase.starterChest(for: planet)
        )
        character = newChar
        systemLogs = [
            "[Hệ thống]: Tạo nhân vật thành công! Chào mừng \(name) bước vào \(planet.starterHouseName).",
            "[Mẹo]: Nhấn phím [ĐẤM] để tung chuỗi Đấm / Đá cắt gió!"
        ]
        saveCharacter()
    }

    func appendLog(_ text: String) {
        systemLogs.append(text)
        if systemLogs.count > 20 {
            systemLogs.removeFirst(systemLogs.count - 20)
        }
    }

    func recordBasicAttack(isKick: Bool) {
        guard var char = character else { return }
        let moveName = isKick ? "đá cắt gió" : "đấm thường"
        if char.questStep == 0 || (char.questStep == 1 && char.punchPracticeCount < 3) {
            if char.questStep == 0 {
                char.questStep = 1
            }
            char.punchPracticeCount = min(3, char.punchPracticeCount + 1)
            char.power += 150
            char.potential += 150
            character = char
            if char.punchPracticeCount >= 3 {
                appendLog("[Nhiệm vụ]: Hoàn thành Tập đấm thường (3/3)! Hãy gặp \(char.planet.npcName) nhận thưởng.")
            } else {
                appendLog("[Tập luyện]: Tung đòn \(moveName) (\(char.punchPracticeCount)/3) • +150 SM.")
            }
            saveCharacter()
        } else {
            appendLog("[Chiến đấu]: \(char.name) tung đòn \(moveName) (Sức đánh \(char.planet.baseDamage))!")
        }
    }

    func advanceStarterQuest() {
        guard var char = character else { return }
        if char.questStep == 0 {
            char.questStep = 1
            character = char
            appendLog("[Nhiệm vụ]: Hãy bấm nút [Đấm] 3 lần để tập đấm thường cắt gió!")
            saveCharacter()
        } else if char.questStep == 1 && char.punchPracticeCount >= 3 {
            char.questStep = 2
            char.power += 1500
            char.potential += 1500
            char.unlockedAdvancedSkills = true
            if let idx = char.inventory.firstIndex(where: { $0.id == 13 }) {
                char.inventory[idx].quantity += 5
            }
            character = char
            appendLog("[Nhiệm vụ]: Xuất sắc! +1.500 SM, +5 Đậu thần & mở khóa Khinh công + Kỹ năng hành tinh!")
            saveCharacter()
        } else if char.questStep == 1 {
            appendLog("[Nhiệm vụ]: Con mới tập \(char.punchPracticeCount)/3 lần — hãy bấm [Đấm] thêm nhé!")
        }
    }

    func setGrowthStage(_ stage: GrowthStage) {
        guard var char = character else { return }
        char.growthStage = stage
        character = char
        appendLog("[Hình thái]: Đã chuyển sang hình thái \(stage.displayName).")
        saveCharacter()
    }

    func toggleAdvancedSkillsDemo() {
        guard var char = character else { return }
        char.unlockedAdvancedSkills.toggle()
        character = char
        appendLog(char.unlockedAdvancedSkills ? "[Kỹ năng]: Đã mở khóa toàn bộ kỹ năng cơ bản!" : "[Kỹ năng]: Đã đưa về chế độ Sơ sinh (chỉ Đấm thường).")
        saveCharacter()
    }

    func useSenzuBean() {
        guard var char = character else { return }
        if let idx = char.inventory.firstIndex(where: { $0.id == 13 && $0.quantity > 0 }) {
            char.inventory[idx].quantity -= 1
            char.hp = char.maxHP
            char.ki = char.maxKI
            character = char
            appendLog("[Đậu thần]: Đã ăn Đậu thần cấp 1, hồi đầy HP & KI!")
            saveCharacter()
        } else {
            appendLog("[Hệ thống]: Hết Đậu thần rồi! Hãy gặp \(char.planet.npcName).")
        }
    }

    func claimChestItem(at index: Int) {
        guard var char = character, char.chestItems.indices.contains(index) else { return }
        let item = char.chestItems.remove(at: index)
        if let existing = char.inventory.firstIndex(where: { $0.id == item.id && item.category == "Vật phẩm" }) {
            char.inventory[existing].quantity += item.quantity
        } else {
            char.inventory.append(item)
        }
        character = char
        appendLog("[Rương đồ]: Đã lấy \(item.name) vào hành trang.")
        saveCharacter()
    }

    func consumeKI(_ amount: Int) -> Bool {
        guard var char = character else { return false }
        guard char.ki >= amount else {
            appendLog("[Hệ thống]: Không đủ KI để thi triển chiêu thức!")
            return false
        }
        char.ki = max(0, char.ki - amount)
        character = char
        return true
    }

    func regenTick() {
        guard var char = character else { return }
        var changed = false
        if char.ki < char.maxKI {
            char.ki = min(char.maxKI, char.ki + 2)
            changed = true
        }
        if char.hp < char.maxHP {
            char.hp = min(char.maxHP, char.hp + 2)
            changed = true
        }
        if changed {
            character = char
        }
    }

    func deleteSavedCharacter() {
        character = nil
        UserDefaults.standard.removeObject(forKey: saveKey)
    }

    func saveCharacter() {
        guard let character else { return }
        if let encoded = try? JSONEncoder().encode(character) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }

    private func loadSavedCharacter() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode(PlayerCharacter.self, from: data) else {
            return
        }
        character = decoded
        systemLogs = ["[Hệ thống]: Chào mừng \(decoded.name) trở lại \(decoded.planet.starterHouseName)!"]
    }
}
