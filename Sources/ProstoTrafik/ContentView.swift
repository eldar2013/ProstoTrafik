import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct ContentView: View {
    @AppStorage("prostotrafik.servers.v1") private var savedProfilesData = Data()
    @State private var profiles: [ServerProfile] = []
    @State private var importText = ""
    @State private var showingImporter = false
    @State private var selectedProfile: ServerProfile?
    @State private var errorMessage: String?
    @State private var showingConnectionNotice = false
    @State private var selectedTab = 0

    private let background = Color(red: 0.27, green: 0.27, blue: 0.27)
    private let panel = Color(red: 0.22, green: 0.22, blue: 0.22)
    private let muted = Color.white.opacity(0.62)

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        header

                        if selectedTab == 2 {
                            settingsContent
                        } else {
                            connectionControl
                            subscriptionCard

                            if selectedTab == 1 {
                                serverSection
                            } else {
                                serverSection
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 22)
                }

                bottomBar
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: loadProfiles)
        .onChange(of: profiles) { _ in saveProfiles() }
        .sheet(isPresented: $showingImporter) {
            importSheet
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $selectedProfile) { profile in
            ServerDetailView(profile: profile)
                .presentationDetents([.medium, .large])
        }
        .alert("Подключение пока недоступно", isPresented: $showingConnectionNotice) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Экран управления готов, но системное VPN-подключение через Network Extension ещё не подключено. Кнопка не будет показывать фиктивное подключение.")
        }
        .alert("Не удалось добавить сервер", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            Text("ProstoTrafik")
                .font(.system(size: 30, weight: .medium, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.white)
            Spacer()
            Button {
                selectedTab = 2
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.09), in: Circle())
            }
            .accessibilityLabel("Настройки")
        }
    }

    private var connectionControl: some View {
        VStack(spacing: 12) {
            Button {
                showingConnectionNotice = true
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.black)
                    Circle()
                        .stroke(Color.white, lineWidth: 7)
                    Image(systemName: "power")
                        .font(.system(size: 112, weight: .regular))
                        .foregroundStyle(.white)
                }
                .frame(width: 236, height: 236)
                .shadow(color: .black.opacity(0.24), radius: 12, y: 7)
                .frame(maxWidth: .infinity)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Состояние VPN: отключено")

            Text("ОТКЛ")
                .font(.system(size: 30, weight: .medium, design: .rounded))
                .tracking(5)
                .foregroundStyle(.white)
        }
        .padding(.top, 4)
    }

    private var subscriptionCard: some View {
        VStack(spacing: 13) {
            HStack(spacing: 10) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 16, weight: .bold))
                Text("MyVPN")
                    .font(.system(size: 23, weight: .semibold))
                Spacer()
                HStack(spacing: 8) {
                    smallIcon("arrow.triangle.2.circlepath")
                    smallIcon("wifi")
                    smallIcon("ellipsis")
                }
            }

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ТРАФИК")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(muted)
                    Text("— / —")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                }
                Spacer()
                Rectangle()
                    .fill(.white.opacity(0.25))
                    .frame(width: 1, height: 34)
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("СРОК")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(muted)
                    Text("— дней")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                }
                Spacer()
                Button {
                    showingImporter = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(background)
                        .frame(width: 38, height: 38)
                        .background(.white, in: Circle())
                }
                .accessibilityLabel("Добавить подписку")
            }

            HStack(spacing: 10) {
                tagButton("САЙТ", icon: "safari")
                tagButton("ПОДДЕРЖКА", icon: "bubble.left")
                Spacer()
                Text("СЕРВЕРА")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(muted)
            }
        }
        .padding(16)
        .background(panel, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(.white.opacity(0.42), lineWidth: 1)
        }
    }

    private var serverSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Серверы")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(profiles.count) шт.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(muted)
                Button {
                    showingImporter = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(background)
                        .frame(width: 30, height: 30)
                        .background(.white, in: Circle())
                }
                .accessibilityLabel("Добавить сервер")
            }

            if profiles.isEmpty {
                Button {
                    showingImporter = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus.circle")
                            .font(.system(size: 26))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Добавить первый сервер")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Вставь VLESS, VMess, Trojan и другие ссылки")
                                .font(.system(size: 12))
                                .foregroundStyle(muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                    .background(panel, in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: 10) {
                    ForEach(profiles) { profile in
                        Button {
                            selectedProfile = profile
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(profile.name)
                                        .font(.system(size: 18, weight: .medium))
                                        .lineLimit(1)
                                    Text("\(profile.protocolType.rawValue)  ·  \(profile.host ?? "адрес не указан")")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(muted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "wifi")
                                    .font(.system(size: 18, weight: .medium))
                                Text(profile.latencyMilliseconds.map { "\($0) ms" } ?? "— ms")
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 19)
                            .background(panel, in: RoundedRectangle(cornerRadius: 19))
                            .overlay {
                                RoundedRectangle(cornerRadius: 19)
                                    .stroke(.white.opacity(0.55), lineWidth: 1)
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 19))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                deleteProfile(profile)
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Настройки")
                .font(.system(size: 26, weight: .semibold))
            settingsRow("Импорт из буфера обмена", icon: "doc.on.clipboard") {
                importFromClipboard()
                showingImporter = true
            }
            settingsRow("Добавить сервер или подписку", icon: "plus.circle") {
                showingImporter = true
            }
            settingsRow("О приложении", icon: "info.circle") {}
            Text("ProstoTrafik · версия разработки")
                .font(.caption)
                .foregroundStyle(muted)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(panel, in: RoundedRectangle(cornerRadius: 22))
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            tabButton(index: 0, title: "Главная", icon: "house")
            tabButton(index: 1, title: "Серверы", icon: "server.rack")
            tabButton(index: 2, title: "Настройки", icon: "gearshape")
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(background.opacity(0.98))
        .overlay(alignment: .top) {
            Rectangle().fill(.white.opacity(0.35)).frame(height: 1)
        }
    }

    private var importSheet: some View {
        NavigationStack {
            Form {
                Section("Ссылка сервера или подписки") {
                    TextEditor(text: $importText)
                        .frame(minHeight: 105)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        importFromClipboard()
                    } label: {
                        Label("Вставить из буфера обмена", systemImage: "doc.on.clipboard")
                    }
                    Button {
                        addProfile()
                    } label: {
                        Label("Сохранить сервер", systemImage: "plus.circle.fill")
                    }
                    .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section {
                    Text("Поддерживаются одиночные ссылки VLESS, VMess, Trojan, Shadowsocks, Hysteria2, TUIC и WireGuard, а также HTTP(S)-ссылки подписок. Загрузка серверов из подписки пока не реализована.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Добавить сервер")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { showingImporter = false }
                }
            }
        }
    }

    private func smallIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(.white.opacity(0.13), in: Circle())
    }

    private func tagButton(_ title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 9, weight: .bold))
        .tracking(0.5)
        .foregroundStyle(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .overlay(Capsule().stroke(.white.opacity(0.55), lineWidth: 1))
    }

    private func tabButton(index: Int, title: String, icon: String) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: selectedTab == index ? .semibold : .regular))
                Text(title)
                    .font(.system(size: 10, weight: selectedTab == index ? .semibold : .regular))
            }
            .foregroundStyle(selectedTab == index ? .white : .white.opacity(0.55))
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func settingsRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon).frame(width: 24)
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(muted)
            }
            .foregroundStyle(.white)
            .padding(14)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func importFromClipboard() {
        #if canImport(UIKit)
        importText = UIPasteboard.general.string ?? importText
        #endif
    }

    private func addProfile() {
        do {
            let profile = try ShareLinkParser.parse(importText)
            guard !profiles.contains(where: { $0.source == profile.source }) else {
                errorMessage = "Такая ссылка уже есть в списке."
                return
            }
            profiles.append(profile)
            importText = ""
            showingImporter = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deleteProfile(_ profile: ServerProfile) {
        profiles.removeAll { $0.id == profile.id }
    }

    private func loadProfiles() {
        guard !savedProfilesData.isEmpty,
              let decoded = try? JSONDecoder().decode([ServerProfile].self, from: savedProfilesData) else {
            return
        }
        profiles = decoded
    }

    private func saveProfiles() {
        guard let encoded = try? JSONEncoder().encode(profiles) else { return }
        savedProfilesData = encoded
    }
}

private struct ServerDetailView: View {
    let profile: ServerProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Информация") {
                    LabeledContent("Название", value: profile.name)
                    LabeledContent("Протокол", value: profile.protocolType.rawValue)
                    if let host = profile.host {
                        LabeledContent("Сервер", value: host)
                    }
                    if let port = profile.port {
                        LabeledContent("Порт", value: String(port))
                    }
                    if let latency = profile.latencyMilliseconds {
                        LabeledContent("Задержка", value: "\(latency) мс")
                    } else {
                        LabeledContent("Задержка", value: "Не проверена")
                    }
                }
                Section("Исходная ссылка") {
                    Text(profile.source)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                    #if canImport(UIKit)
                    Button {
                        UIPasteboard.general.string = profile.source
                    } label: {
                        Label("Скопировать ссылку", systemImage: "doc.on.doc")
                    }
                    #endif
                }
            }
            .navigationTitle("Сервер")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
