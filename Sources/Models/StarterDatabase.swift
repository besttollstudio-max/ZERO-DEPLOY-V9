import Foundation

enum StarterDatabase {
    static func skills(for planet: PlanetType) -> [SkillTemplate] {
        switch planet {
        case .earth:
            return [
                SkillTemplate(id: "td_kame", name: "Kamejoko", subtitle: "Chưởng năng lượng xanh", imageName: "skill_td_kame", kiCost: 15),
                SkillTemplate(id: "td_dragon", name: "Đấm Dragon", subtitle: "Cận chiến liên hoàn", imageName: "skill_td_dragon", kiCost: 0),
                SkillTemplate(id: "td_kaioken", name: "Kaioken", subtitle: "Bùng nổ tốc độ & lực", imageName: "skill_td_kaioken", kiCost: 25),
                SkillTemplate(id: "td_fly", name: "Khinh công", subtitle: "Bay lượn tự do", imageName: "skill_td_fly", kiCost: 5)
            ]
        case .namek:
            return [
                SkillTemplate(id: "nm_masenko", name: "Masenko", subtitle: "Tia chưởng xanh lục", imageName: "skill_nm_masenko", kiCost: 15),
                SkillTemplate(id: "nm_heal", name: "Trị thương", subtitle: "Hồi phục HP & KI", imageName: "skill_nm_heal", kiCost: 20),
                SkillTemplate(id: "nm_demon", name: "Đấm Demon", subtitle: "Đòn đánh ma tộc", imageName: "skill_nm_demon", kiCost: 0),
                SkillTemplate(id: "nm_meditate", name: "Tụ khí", subtitle: "Hồi KI cực nhanh", imageName: "skill_nm_meditate", kiCost: 0)
            ]
        case .saiyan:
            return [
                SkillTemplate(id: "xd_antomic", name: "Antomic", subtitle: "Sóng hủy diệt tím", imageName: "skill_xd_antomic", kiCost: 18),
                SkillTemplate(id: "xd_galick", name: "Đấm Galick", subtitle: "Sát thương chí mạng cao", imageName: "skill_xd_galick", kiCost: 0),
                SkillTemplate(id: "xd_rage", name: "Tái tạo NL", subtitle: "Tự hồi phục chiến đấu", imageName: "skill_xd_rage", kiCost: 20),
                SkillTemplate(id: "xd_fly", name: "Khinh công", subtitle: "Lao nhanh áp sát", imageName: "skill_xd_fly", kiCost: 5)
            ]
        }
    }

    static func starterInventory(for planet: PlanetType) -> [NROItem] {
        switch planet {
        case .earth:
            return [
                NROItem(id: 0, name: "Áo vải 3 lỗ", category: "Áo", partID: 14, statText: "Giáp +2", requiredPower: 1200, quantity: 1, isEquipped: true),
                NROItem(id: 6, name: "Quần vải đen", category: "Quần", partID: 15, statText: "HP +20", requiredPower: 1000, quantity: 1, isEquipped: true),
                NROItem(id: 13, name: "Đậu thần cấp 1", category: "Vật phẩm", partID: 0, statText: "Hồi đầy HP & KI", requiredPower: 0, quantity: 5, isEquipped: false)
            ]
        case .namek:
            return [
                NROItem(id: 1, name: "Áo sợi len", category: "Áo", partID: 10, statText: "Giáp +2", requiredPower: 1200, quantity: 1, isEquipped: true),
                NROItem(id: 7, name: "Quần sợi len", category: "Quần", partID: 11, statText: "HP +20", requiredPower: 1000, quantity: 1, isEquipped: true),
                NROItem(id: 13, name: "Đậu thần cấp 1", category: "Vật phẩm", partID: 0, statText: "Hồi đầy HP & KI", requiredPower: 0, quantity: 5, isEquipped: false)
            ]
        case .saiyan:
            return [
                NROItem(id: 2, name: "Áo vải thô", category: "Áo", partID: 16, statText: "Giáp +3", requiredPower: 1200, quantity: 1, isEquipped: true),
                NROItem(id: 8, name: "Quần vải thô", category: "Quần", partID: 17, statText: "HP +20", requiredPower: 1000, quantity: 1, isEquipped: true),
                NROItem(id: 13, name: "Đậu thần cấp 1", category: "Vật phẩm", partID: 0, statText: "Hồi đầy HP & KI", requiredPower: 0, quantity: 5, isEquipped: false)
            ]
        }
    }

    static func starterChest(for planet: PlanetType) -> [NROItem] {
        switch planet {
        case .earth:
            return [
                NROItem(id: 12, name: "Rada cấp 1", category: "Rada", partID: 0, statText: "Chí mạng +1%", requiredPower: 1300, quantity: 1, isEquipped: false),
                NROItem(id: 21, name: "Găng vải đen", category: "Găng", partID: 0, statText: "Sức đánh +4", requiredPower: 1500, quantity: 1, isEquipped: false),
                NROItem(id: 27, name: "Giầy nhựa", category: "Giày", partID: 0, statText: "KI +20", requiredPower: 800, quantity: 1, isEquipped: false)
            ]
        case .namek:
            return [
                NROItem(id: 12, name: "Rada cấp 1", category: "Rada", partID: 0, statText: "Chí mạng +1%", requiredPower: 1300, quantity: 1, isEquipped: false),
                NROItem(id: 22, name: "Găng sợi len", category: "Găng", partID: 0, statText: "Sức đánh +3", requiredPower: 1500, quantity: 1, isEquipped: false),
                NROItem(id: 28, name: "Giầy sợi len", category: "Giày", partID: 0, statText: "KI +25", requiredPower: 800, quantity: 1, isEquipped: false)
            ]
        case .saiyan:
            return [
                NROItem(id: 12, name: "Rada cấp 1", category: "Rada", partID: 0, statText: "Chí mạng +2%", requiredPower: 1300, quantity: 1, isEquipped: false),
                NROItem(id: 23, name: "Găng vải thô", category: "Găng", partID: 0, statText: "Sức đánh +6", requiredPower: 1500, quantity: 1, isEquipped: false),
                NROItem(id: 29, name: "Giầy vải thô", category: "Giày", partID: 0, statText: "KI +15", requiredPower: 800, quantity: 1, isEquipped: false)
            ]
        }
    }

    static func npcGreeting(for planet: PlanetType, playerName: String, questStep: Int) -> String {
        switch questStep {
        case 0:
            return "Chào mừng \(playerName) đến với Ngọc Rồng! Ta là \(planet.npcName). Con hãy nhận Đậu thần và kiểm tra Rương đồ trước khi ra \(planet.starterVillageName) nhé."
        case 1:
            return "Tốt lắm \(playerName)! Con đã nhận Đậu thần rồi. Hãy mở Rương đồ góc phải để lấy Rada cấp 1 và tập bấm Đấm / Chưởng cho quen tay nhé."
        default:
            return "Con đã sẵn sàng rồi đó \(playerName)! Cứ tập luyện thêm trong nhà hoặc chuẩn bị ra \(planet.starterVillageName) diệt Mộc Nhân ở bản cập nhật tới nhé!"
        }
    }
}
