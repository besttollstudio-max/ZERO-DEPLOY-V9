import SwiftUI

enum ArmyRoute {
    case title
    case characterSelect
    case lobbyReady
}

final class CharacterSelectViewModel: ObservableObject {
    @Published var route: ArmyRoute = .characterSelect
    @Published var playerName: String = "Army3.Vn"
    @Published var hairColor: HairColorOption = .green
    @Published var outfit: OutfitOption = .seal
    @Published var weapon: WeaponOption = .lazer

    @Published var bounceTrigger: Int = 0
    @Published var isFiringPreview: Bool = false
    @Published var validationError: String? = nil
    @Published var isMuted: Bool = false {
        didSet {
            SoundFXManager.shared.isMuted = isMuted
        }
    }

    private let profileStorageKey = "mobi_army3_saved_profile_v3"

    init() {
        loadSavedProfile()
    }

    var totalStats: ArmyStats {
        let combined = weapon.baseStats + outfit.bonusStats
        return ArmyStats(
            hp: max(0, combined.hp),
            armor: max(0, combined.armor),
            attack: max(0, combined.attack),
            luck: max(0, combined.luck),
            team: max(0, combined.team),
            speed: max(0, combined.speed)
        )
    }

    func cycleHairColor(step: Int = 1) {
        let all = HairColorOption.allCases
        if let idx = all.firstIndex(of: hairColor) {
            hairColor = all[(idx + step + all.count) % all.count]
        }
        triggerCharacterPop()
        SoundFXManager.shared.playClick()
    }

    func cycleOutfit(step: Int = 1) {
        let all = OutfitOption.allCases
        if let idx = all.firstIndex(of: outfit) {
            outfit = all[(idx + step + all.count) % all.count]
        }
        triggerCharacterPop()
        SoundFXManager.shared.playClick()
    }

    func cycleWeapon(step: Int = 1) {
        let all = WeaponOption.allCases
        if let idx = all.firstIndex(of: weapon) {
            weapon = all[(idx + step + all.count) % all.count]
        }
        triggerCharacterPop()
        triggerFirePreview()
        SoundFXManager.shared.playClick()
    }

    func triggerCharacterPop() {
        bounceTrigger += 1
    }

    func triggerFirePreview() {
        isFiringPreview = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
            self?.isFiringPreview = false
        }
    }

    func confirmCharacter() {
        let trimmed = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            validationError = "Tên nhân vật tối thiểu 2 ký tự!"
            SoundFXManager.shared.playBack()
            return
        }
        guard trimmed.count <= 16 else {
            validationError = "Tên nhân vật tối đa 16 ký tự!"
            SoundFXManager.shared.playBack()
            return
        }
        playerName = trimmed
        validationError = nil
        saveProfile()
        SoundFXManager.shared.playConfirm()
        withAnimation(.easeInOut(duration: 0.24)) {
            route = .lobbyReady
        }
    }

    func goBackToTitle() {
        SoundFXManager.shared.playBack()
        withAnimation(.easeInOut(duration: 0.22)) {
            route = .title
        }
    }

    func openCharacterSelect() {
        SoundFXManager.shared.playClick()
        withAnimation(.easeInOut(duration: 0.22)) {
            route = .characterSelect
        }
    }

    private func saveProfile() {
        let profile = ArmyCharacterProfile(
            playerName: playerName,
            hairColor: hairColor,
            outfit: outfit,
            weapon: weapon
        )
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: profileStorageKey)
        }
    }

    private func loadSavedProfile() {
        guard let data = UserDefaults.standard.data(forKey: profileStorageKey),
              let saved = try? JSONDecoder().decode(ArmyCharacterProfile.self, from: data) else {
            return
        }
        playerName = saved.playerName
        hairColor = saved.hairColor
        outfit = saved.outfit
        weapon = saved.weapon
    }
}
