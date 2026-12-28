import SwiftUI

struct CharacterCreateView: View {
    @ObservedObject var store: GameStore

    @State private var selectedPlanet: PlanetType = .earth
    @State private var selectedHair: HairStyleID = .gohan
    @State private var characterName: String = "gohan123"
    @State private var validationMessage: String? = nil
    @State private var bobPhase: Bool = false

    private let panelDark = Color(red: 0.10, green: 0.12, blue: 0.15).opacity(0.84)
    private let goldBorder = Color(red: 0.90, green: 0.70, blue: 0.28)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let leftWidth = min(max(w * 0.27, 212), 260)
            let rightWidth = min(max(w * 0.285, 224), 278)
            let avatarHeight = min(max(h * 0.30, 96), 124)

            ZStack {
                // Nền Võ Đài 2D Anime HD full màn hình
                BundleImage(name: "bg_arena", contentMode: .fill)
                    .frame(width: w, height: h)
                    .clipped()
                    .ignoresSafeArea()

                HStack(alignment: .center, spacing: 10) {
                    // Cột trái: Bảng CHỌN NHÂN VẬT (3 hành tinh × 3 kiểu đầu)
                    leftSelectionPanel(maxHeight: h - 18)
                        .frame(width: leftWidth)

                    // Khu vực giữa: Nhân vật chibi cỡ nhỏ gọn đúng chuẩn đứng giữa sân Võ Đài
                    centerStage(avatarHeight: avatarHeight)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Cột phải: THÔNG SỐ CƠ BẢN + KỸ NĂNG CƠ BẢN
                    rightStatsPanel(maxHeight: h - 42)
                        .frame(width: rightWidth)
                }
                .padding(.horizontal, max(geo.safeAreaInsets.leading, 14))
                .padding(.vertical, 8)
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.95).repeatForever(autoreverses: true)) {
                bobPhase = true
            }
        }
    }

    // MARK: - Left Panel
    private func leftSelectionPanel(maxHeight: CGFloat) -> some View {
        VStack(spacing: 6) {
            Text("CHỌN NHÂN VẬT")
                .font(.system(size: 13.5, weight: .black))
                .foregroundColor(Color(red: 0.34, green: 0.15, blue: 0.04))
                .padding(.horizontal, 16)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.94, blue: 0.75), Color(red: 0.94, green: 0.76, blue: 0.38)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(Capsule().stroke(Color(red: 0.75, green: 0.48, blue: 0.12), lineWidth: 2))
                )
                .shadow(color: .black.opacity(0.3), radius: 3, y: 1)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(PlanetType.allCases) { planet in
                        planetRow(for: planet)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
            }
        }
        .padding(.vertical, 9)
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(panelDark)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(
                            LinearGradient(colors: [goldBorder, Color(red: 0.56, green: 0.40, blue: 0.16)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2
                        )
                )
                .shadow(color: .black.opacity(0.42), radius: 8, y: 4)
        )
    }

    private func planetRow(for planet: PlanetType) -> some View {
        let isSelectedPlanet = selectedPlanet == planet
        let styles = HairStyleID.styles(for: planet)

        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Circle()
                    .fill(planet.badgeColor)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
                Text(planet.displayName)
                    .font(.system(size: 10.5, weight: .black))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(planet.badgeColor.opacity(isSelectedPlanet ? 0.62 : 0.28))
                    .overlay(Capsule().stroke(isSelectedPlanet ? Color.yellow : Color.white.opacity(0.14), lineWidth: 1.2))
            )

            HStack(spacing: 6) {
                ForEach(styles) { hair in
                    let isSelected = (selectedHair == hair)
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.78)) {
                            selectCharacter(planet: planet, hair: hair)
                        }
                    } label: {
                        VStack(spacing: 2.5) {
                            ChibiHeadPortraitView(hair: hair, size: 50, isSelected: isSelected)
                            Text(hair.displayName)
                                .font(.system(size: 10, weight: isSelected ? .black : .semibold))
                                .foregroundColor(isSelected ? Color(red: 1.0, green: 0.90, blue: 0.42) : .white.opacity(0.9))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Center Stage
    private func centerStage(avatarHeight: CGFloat) -> some View {
        VStack(spacing: 7) {
            Spacer()

            // Nhân vật chibi nhỏ gọn đúng chuẩn đứng giữa sân đá + mũi tên đổi tóc
            HStack(alignment: .center, spacing: 18) {
                arrowButton(direction: -1)

                ChibiAvatarView(
                    planet: selectedPlanet,
                    hair: selectedHair,
                    height: avatarHeight,
                    facingRight: true,
                    action: .idle,
                    bobOffset: bobPhase ? -2.5 : 0
                )

                arrowButton(direction: 1)
            }
            .padding(.bottom, 2)

            // Nhãn trang bị sơ sinh chuẩn NRO
            Text(selectedPlanet.starterOutfitDescription)
                .font(.system(size: 9.8, weight: .bold))
                .foregroundColor(Color(red: 1.0, green: 0.95, blue: 0.78))
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.62))
                        .overlay(Capsule().stroke(goldBorder.opacity(0.65), lineWidth: 1))
                )

            // Ô nhập tên nhân vật
            VStack(spacing: 3) {
                TextField("Nhập tên nhân vật...", text: $characterName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                    .onChange(of: characterName) { _ in
                        validationMessage = nil
                    }
                    .padding(.horizontal, 12)
                    .frame(width: 196, height: 33)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(red: 0.14, green: 0.15, blue: 0.17).opacity(0.88))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(goldBorder, lineWidth: 1.6))
                    )

                if let msg = validationMessage {
                    Text(msg)
                        .font(.system(size: 9.8, weight: .bold))
                        .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.45))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.78)))
                }
            }

            // Nút TẠO NHÂN VẬT
            Button {
                submitCharacterCreation()
            } label: {
                Text("TẠO NHÂN VẬT")
                    .font(.system(size: 13.5, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                    .frame(width: 168, height: 37)
                    .background(
                        RoundedRectangle(cornerRadius: 9)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.80, blue: 0.24), Color(red: 0.88, green: 0.44, blue: 0.06)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .stroke(Color(red: 1.0, green: 0.93, blue: 0.65), lineWidth: 2)
                            )
                    )
                    .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 4)
        }
    }

    private func arrowButton(direction: Int) -> some View {
        Button {
            cycleHair(by: direction)
        } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: 15, weight: .black))
                .foregroundColor(Color(red: 0.36, green: 0.16, blue: 0.04))
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.86, blue: 0.38), Color(red: 0.90, green: 0.54, blue: 0.10)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(red: 0.45, green: 0.22, blue: 0.05), lineWidth: 1.6))
                )
                .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Right Panel
    private func rightStatsPanel(maxHeight: CGFloat) -> some View {
        let stats = selectedPlanet.statRatings
        let skills = StarterDatabase.skills(for: selectedPlanet)

        return VStack(spacing: 10) {
            Text("THÔNG SỐ CƠ BẢN")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.56))

            VStack(spacing: 7) {
                statRow(label: "Tấn công", filled: stats.attack)
                statRow(label: "Sinh lực", filled: stats.hp)
                statRow(label: "KI", filled: stats.ki)
                statRow(label: "Nhanh nhẹn", filled: stats.speed)
                statRow(label: "Chí mạng", filled: stats.crit)
            }

            Rectangle()
                .fill(goldBorder.opacity(0.35))
                .frame(height: 1)

            Text("KỸ NĂNG CƠ BẢN")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.56))

            HStack(spacing: 6) {
                ForEach(skills) { skill in
                    VStack(spacing: 4) {
                        BundleImage(name: skill.imageName, contentMode: .fit)
                            .frame(width: 46, height: 46)
                            .shadow(color: .black.opacity(0.45), radius: 3, y: 1)

                        Text(skill.name)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(panelDark)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(
                            LinearGradient(colors: [goldBorder, Color(red: 0.56, green: 0.40, blue: 0.16)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2
                        )
                )
                .shadow(color: .black.opacity(0.42), radius: 8, y: 4)
        )
    }

    private func statRow(label: String, filled: Int) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 68, alignment: .leading)

            HStack(spacing: 3) {
                ForEach(0..<8, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(
                            index < filled
                                ? LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.88, blue: 0.30), Color(red: 0.92, green: 0.60, blue: 0.10)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                : LinearGradient(
                                    colors: [Color.white.opacity(0.10), Color.white.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                        )
                        .overlay(RoundedRectangle(cornerRadius: 2.5).stroke(goldBorder.opacity(0.48), lineWidth: 0.8))
                        .frame(height: 11)
                        .animation(.easeOut(duration: 0.22), value: filled)
                }
            }
        }
    }

    // MARK: - Actions
    private func selectCharacter(planet: PlanetType, hair: HairStyleID) {
        let oldPlaceholder = selectedPlanet.defaultPlaceholderName
        selectedPlanet = planet
        selectedHair = hair
        if characterName.isEmpty || characterName == oldPlaceholder {
            characterName = planet.defaultPlaceholderName
        }
    }

    private func cycleHair(by delta: Int) {
        let list = HairStyleID.styles(for: selectedPlanet)
        guard let idx = list.firstIndex(of: selectedHair) else { return }
        let nextIdx = (idx + delta + list.count) % list.count
        withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
            selectedHair = list[nextIdx]
        }
    }

    private func submitCharacterCreation() {
        let trimmed = characterName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let allowed = CharacterSet.alphanumerics
        guard trimmed.count >= 5 && trimmed.count <= 15 else {
            validationMessage = "Tên từ 5 đến 15 ký tự (chữ thường & số)"
            return
        }
        guard trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            validationMessage = "Tên không chứa dấu hoặc ký tự đặc biệt"
            return
        }
        store.createCharacter(name: trimmed, planet: selectedPlanet, hair: selectedHair)
    }
}
