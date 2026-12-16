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

    private let ink = Color(red: 0.12, green: 0.13, blue: 0.16)
    private let muted = Color.white.opacity(0.62)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.27, green: 0.29, blue: 0.34),
                    Color(red: 0.12, green: 0.13, blue: 0.17),
                    Color(red: 0.19, green: 0.20, blue: 0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if profiles.isEmpty {
                emptyState
            } else {
                populatedState
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: loadProfiles)
        .onChange(of: profiles) { _ in saveProfiles() }
        .sheet(isPresented: $showingImporter) {
            importSheet
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $selectedProfile) { profile in
            ServerDetailView(profile: profile)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Подключение пока недоступно", isPresented: $showingConnectionNotice) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Интерфейс готов, но системное VPN-подключение через Network Extension ещё не завершено. Кнопка не будет имитировать подключение.")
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

    // До добавления профиля экран намеренно пустой: только действие добавления.
    private var emptyState: some View {
        VStack {
            Spacer()
            Button {
                showingImporter = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(.white)
                    .frame(width: 92, height: 92)
                    .modifier(LiquidGlassCircle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Добавить VPN-сервер")
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var populatedState: some View {
        VStack(spacing: 0) {
            HStack {
                Text("ProstoTrafik")
                    .font(.system(size: 28, weight: .medium, design: .rounded))
                    .tracking(0.8)
                Spacer()
                Button {
                    showingImporter = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .modifier(LiquidGlassCircle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Добавить VPN")
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 14)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    connectionControl

                    ForEach(profiles) { profile in
                        vpnCard(profile)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }

            HStack(spacing: 0) {
                bottomItem("house.fill", title: "Главная", selected: true)
                bottomItem("server.rack", title: "Серверы", selected: false)
                bottomItem("gearshape", title: "Настройки", selected: false)
            }
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
            .overlay(alignment: .top) {
                Rectangle().fill(.white.opacity(0.15)).frame(height: 0.5)
            }
        }
    }

    private var connectionControl: some View {
        VStack(spacing: 10) {
            Button {
                showingConnectionNotice = true
            } label: {
                ZStack {
                    Circle().fill(.black.opacity(0.72))
                    Circle().stroke(.white.opacity(0.9), lineWidth: 6)
                    Image(systemName: "power")
                        .font(.system(size: 88, weight: .regular))
                        .foregroundStyle(.white)
                }
                .frame(width: 204, height: 204)
                .shadow(color: .black.opacity(0.25), radius: 22, y: 10)
            }
            .buttonStyle(.plain)
            Text("ОТКЛ")
                .font(.system(size: 22, weight: .medium, design: .rounded))
                .tracking(4)
                .foregroundStyle(.white)
        }
        .padding(.bottom, 2)
    }

    private func vpnCard(_ profile: ServerProfile) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .bold))
                Text(profile.name)
                    .font(.system(size: 21, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button {
                    selectedProfile = profile
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 34, height: 34)
                        .modifier(LiquidGlassCircle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Действия с \(profile.name)")
            }

            HStack(alignment: .center) {
                metric(title: "ТРАФИК", value: "— / —")
                Spacer()
                Rectangle().fill(.white.opacity(0.22)).frame(width: 1, height: 34)
                Spacer()
                metric(title: "ПРОТОКОЛ", value: profile.protocolType.rawValue)
                Spacer()
                Button {
                    selectedProfile = profile
                } label: {
                    Image(systemName: "info")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .modifier(LiquidGlassCircle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Информация о сервере")
            }

            HStack(spacing: 8) {
                miniTag("СЕРВЕР", icon: "server.rack")
                miniTag(profile.host ?? "Адрес", icon: "globe")
                Spacer()
                Text("СЕРВЕРА")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(muted)
            }

            Button {
                selectedProfile = profile
            } label: {
                HStack(spacing: 10) {
                    Text(profile.name)
                        .font(.system(size: 16, weight: .medium))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Image(systemName: "wifi")
                        .font(.system(size: 17, weight: .medium))
                    Text(profile.latencyMilliseconds.map { "\($0) ms" } ?? "— ms")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 17)
                .modifier(LiquidGlassRow())
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button {
                    selectedProfile = profile
                } label: {
                    Label("Подробности", systemImage: "info.circle")
                }
                Button(role: .destructive) {
                    deleteProfile(profile)
                } label: {
                    Label("Удалить", systemImage: "trash")
                }
            }
        }
        .padding(16)
        .modifier(LiquidGlassCard())
    }

    private func metric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(muted)
            Text(value)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .lineLimit(1)
        }
    }

    private func miniTag(_ title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(title)
                .lineLimit(1)
        }
        .font(.system(size: 9, weight: .semibold))
        .foregroundStyle(.white.opacity(0.9))
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.22), lineWidth: 0.7))
    }

    private func bottomItem(_ icon: String, title: String, selected: Bool) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 21, weight: selected ? .semibold : .regular))
            Text(title).font(.system(size: 10, weight: selected ? .semibold : .regular))
        }
        .foregroundStyle(.white.opacity(selected ? 1 : 0.55))
        .frame(maxWidth: .infinity)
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
                        #if canImport(UIKit)
                        importText = UIPasteboard.general.string ?? importText
                        #endif
                    } label: {
                        Label("Вставить из буфера обмена", systemImage: "doc.on.clipboard")
                    }
                    Button(action: addProfile) {
                        Label("Добавить VPN", systemImage: "plus.circle.fill")
                    }
                    .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section {
                    Text("Поддерживаются ссылки VLESS, VMess, Trojan, Shadowsocks, Hysteria2, TUIC и WireGuard. HTTP(S)-подписки пока сохраняются как ссылка, без загрузки серверов.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Добавить VPN")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { showingImporter = false }
                }
            }
        }
    }

    private func addProfile() {
        do {
            let profile = try ShareLinkParser.parse(importText)
            guard !profiles.contains(where: { $0.source == profile.source }) else {
                errorMessage = "Такая ссылка уже добавлена."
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
              let decoded = try? JSONDecoder().decode([ServerProfile].self, from: savedProfilesData) else { return }
        profiles = decoded
    }

    private func saveProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        savedProfilesData = data
    }
}

// iOS 26 uses native Liquid Glass; older iOS versions get a material fallback.
private struct LiquidGlassCard: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.22), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        }
    }
}

private struct LiquidGlassRow: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.white.opacity(0.07), in: shape)
                .overlay(shape.stroke(.white.opacity(0.28), lineWidth: 0.8))
        }
    }
}

private struct LiquidGlassCircle: ViewModifier {
    func body(content: Content) -> some View {
        let shape = Circle()
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.3), lineWidth: 0.8))
        }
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
                    if let host = profile.host { LabeledContent("Сервер", value: host) }
                    if let port = profile.port { LabeledContent("Порт", value: String(port)) }
                    LabeledContent("Задержка", value: profile.latencyMilliseconds.map { "\($0) мс" } ?? "Не проверена")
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
            .navigationTitle(profile.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
