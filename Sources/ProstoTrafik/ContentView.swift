import SwiftUI
import Network
#if canImport(UIKit)
import UIKit
#endif

struct ContentView: View {
    @AppStorage("prostotrafik.servers.v1") private var savedProfilesData = Data()
    @AppStorage("prostotrafik.selectedServerSource") private var selectedServerSource = ""
    @Environment(\.openURL) private var openURL
    @State private var selectedTab = 0
    @State private var expandedProfiles: Set<UUID> = []
    @State private var importedServers: [UUID: [ServerProfile]] = [:]
    @State private var loadingSubscriptions: Set<UUID> = []
    @State private var profiles: [ServerProfile] = []
    @State private var importText = ""
    @State private var showingImporter = false
    @State private var selectedProfile: ServerProfile?
    @State private var selectedServerID: UUID?
    @State private var pingingProfiles: Set<UUID> = []
    @State private var errorMessage: String?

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
        .alert("Ошибка", isPresented: Binding(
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
                    if selectedTab == 0 {
                        connectionControl
                        ForEach(profiles) { profile in vpnCard(profile) }
                    } else if selectedTab == 1 {
                        serversPage
                    } else {
                        settingsPage
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 120)
            }

            bottomBar
                .padding(.horizontal, 26)
                .padding(.bottom, 10)
        }
    }

    private var connectionControl: some View {
        VStack(spacing: 10) {
            Button {
                importSelectedServerIntoINCY()
            } label: {
                ZStack {
                    Circle().fill(.black.opacity(0.72))
                    Circle().stroke(.white.opacity(0.9), lineWidth: 6)
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 72, weight: .regular))
                        .foregroundStyle(.white)
                }
                .frame(width: 204, height: 204)
                .shadow(color: .black.opacity(0.25), radius: 22, y: 10)
            }
            .buttonStyle(.plain)
            .disabled(selectedServerSource.isEmpty)
            Text(connectionStatusTitle)
                .font(.system(size: 22, weight: .medium, design: .rounded))
                .tracking(4)
                .foregroundStyle(.white)

            Button {
                connectThroughINCY()
            } label: {
                Label("Подключить через INCY", systemImage: "power")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .modifier(LiquidGlassRow())
            }
            .buttonStyle(.plain)
            .disabled(selectedServerSource.isEmpty)
            Text("Сначала передай сервер в INCY и подтверди импорт. Затем выбери его в INCY и нажми подключение.")
                .font(.system(size: 11))
                .multilineTextAlignment(.center)
                .foregroundStyle(muted)
                .frame(maxWidth: 300)
        }
        .padding(.bottom, 2)
    }

    private func vpnCard(_ profile: ServerProfile) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Button {
                    toggleExpanded(profile)
                } label: {
                    Image(systemName: expandedProfiles.contains(profile.id) ? "chevron.down" : "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 28, height: 32)
                }
                .buttonStyle(.plain)
                Text(profile.name)
                    .font(.system(size: 21, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button {
                    Task { await pingServers(for: profile) }
                } label: {
                    if pingingProfiles.contains(profile.id) {
                        ProgressView().tint(.white).frame(width: 34, height: 34)
                    } else {
                        Image(systemName: "waveform.path").font(.system(size: 16, weight: .semibold)).frame(width: 34, height: 34)
                    }
                }
                .buttonStyle(.plain)
                .disabled(pingingProfiles.contains(profile.id))
                .accessibilityLabel("Проверить пинг серверов")
                Menu {
                    Button { selectedProfile = profile } label: {
                        Label("Подробности", systemImage: "info.circle")
                    }
                    if let site = websiteURL(for: profile) {
                        Button { openURL(site) } label: {
                            Label("Открыть сайт VPN", systemImage: "safari")
                        }
                    }
                    Button(role: .destructive) { deleteProfile(profile) } label: {
                        Label("Удалить подписку", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 34, height: 34)
                        .modifier(LiquidGlassCircle())
                }
                .accessibilityLabel("Действия с \\(profile.name)")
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
                if let site = websiteURL(for: profile) {
                    Button { openURL(site) } label: { miniTag("САЙТ", icon: "safari") }
                        .buttonStyle(.plain)
                }
                miniTag(profile.host ?? "Адрес", icon: "globe")
                Spacer()
                Text("СЕРВЕРА")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(muted)
            }

            if expandedProfiles.contains(profile.id) {
                if profile.protocolType == .subscription {
                    if loadingSubscriptions.contains(profile.id) {
                        ProgressView("Загрузка серверов…").tint(.white)
                    } else if let servers = importedServers[profile.id], !servers.isEmpty {
                        VStack(spacing: 8) { ForEach(servers) { server in serverRow(server) } }
                    } else {
                        Text("Список серверов пока пуст.").font(.caption).foregroundStyle(muted)
                    }
                } else {
                    serverRow(profile)
                }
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
                    Label("Удалить подписку", systemImage: "trash")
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

    private var bottomBar: some View {
        GlassTabBar(
            selection: $selectedTab,
            items: [
                .init(id: 0, title: "Главная", icon: "house.fill"),
                .init(id: 1, title: "Серверы", icon: "server.rack"),
                .init(id: 2, title: "Настройки", icon: "gearshape.fill")
            ]
        )
        .padding(.horizontal, 26)
        .padding(.bottom, 8)
    }

    private var serversPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Серверы").font(.title2.bold())
            ForEach(profiles) { profile in
                Button { selectedProfile = profile } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(profile.name)
                            Text(profile.protocolType.rawValue).font(.caption).foregroundStyle(muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundStyle(.white).padding(14).modifier(LiquidGlassRow())
                }.buttonStyle(.plain)
            }
        }
    }

    private var settingsPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Настройки").font(.title2.bold())
            Button { showingImporter = true } label: {
                Label("Добавить VPN", systemImage: "plus.circle")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).modifier(LiquidGlassRow())
            }.buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 8) {
                Text("VPN-ПОДКЛЮЧЕНИЕ")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(muted)
                Text("VPN-туннель и подключение выполняет стороннее приложение INCY. ProstoTrafik передаёт ему выбранный сервер через официально документированные ссылки интеграции.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.82))
                Link(destination: URL(string: "https://docs.incy.cc/deep-links/")!) {
                    Label("INCY — автор интеграции и документация", systemImage: "arrow.up.right.square")
                        .font(.footnote.weight(.semibold))
                }
                .tint(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .modifier(LiquidGlassRow())

            Button(role: .destructive) {
                profiles.removeAll(); importedServers.removeAll(); expandedProfiles.removeAll()
            } label: {
                Label("Удалить все VPN", systemImage: "trash")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).modifier(LiquidGlassRow())
            }.buttonStyle(.plain)
        }
    }

    private func serverRow(_ profile: ServerProfile) -> some View {
        Button {
            selectedServerID = profile.id
            selectedServerSource = profile.source
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name).font(.system(size: 16, weight: .medium))
                    Text("\(profile.protocolType.rawValue) · \(profile.host ?? "адрес не указан")").font(.caption).foregroundStyle(muted)
                }
                Spacer()
                Text(profile.latencyMilliseconds.map { "\($0) ms" } ?? "— ms").font(.caption.monospacedDigit())
                Image(systemName: selectedServerSource == profile.source ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19))
                    .foregroundStyle(selectedServerSource == profile.source ? .green : .white.opacity(0.45))
            }
            .foregroundStyle(.white).padding(13).modifier(LiquidGlassRow())
        }.buttonStyle(.plain)
    }

    private var connectionStatusTitle: String {
        selectedServerSource.isEmpty ? "ВЫБЕРИ СЕРВЕР" : "ПЕРЕДАТЬ В INCY"
    }

    private func importSelectedServerIntoINCY() {
        guard !selectedServerSource.isEmpty else {
            errorMessage = "Сначала выбери сервер в списке серверов."
            return
        }
        guard let url = INCYIntegration.importURL(for: selectedServerSource) else {
            errorMessage = "Не удалось сформировать ссылку для INCY."
            return
        }
        openURL(url) { accepted in
            if !accepted {
                errorMessage = "Не удалось открыть INCY. Установи INCY и повтори попытку."
            }
        }
    }

    private func connectThroughINCY() {
        guard !selectedServerSource.isEmpty else {
            errorMessage = "Сначала выбери сервер в списке серверов."
            return
        }
        guard let url = INCYIntegration.connectURL else {
            errorMessage = "Не удалось сформировать команду подключения INCY."
            return
        }
        openURL(url) { accepted in
            if !accepted {
                errorMessage = "Не удалось открыть INCY. Установи INCY и повтори попытку."
            }
        }
    }

    private func toggleExpanded(_ profile: ServerProfile) {
        if expandedProfiles.contains(profile.id) { expandedProfiles.remove(profile.id); return }
        expandedProfiles.insert(profile.id)
        guard profile.protocolType == .subscription, importedServers[profile.id] == nil else { return }
        Task { await loadSubscription(profile) }
    }

    @MainActor
    private func loadSubscription(_ profile: ServerProfile) async {
        guard let url = URL(string: profile.source) else { errorMessage = "Неверная ссылка подписки."; return }
        loadingSubscriptions.insert(profile.id)
        defer { loadingSubscriptions.remove(profile.id) }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) { throw URLError(.badServerResponse) }
            let raw = String(data: data, encoding: .utf8) ?? ""
            let text: String
            if raw.contains("://") { text = raw }
            else if let decoded = Data(base64Encoded: raw.trimmingCharacters(in: .whitespacesAndNewlines), options: .ignoreUnknownCharacters),
                    let decodedText = String(data: decoded, encoding: .utf8) { text = decodedText }
            else { throw URLError(.cannotDecodeContentData) }
            let links = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            let servers = links.compactMap { try? ShareLinkParser.parse($0) }.filter { $0.protocolType != .subscription }
            guard !servers.isEmpty else { errorMessage = "В подписке не найдены поддерживаемые серверы."; return }
            importedServers[profile.id] = servers
        } catch { errorMessage = "Не удалось загрузить подписку: \(error.localizedDescription)" }
    }

    @MainActor
    private func pingServers(for profile: ServerProfile) async {
        guard !pingingProfiles.contains(profile.id) else { return }
        pingingProfiles.insert(profile.id)
        defer { pingingProfiles.remove(profile.id) }

        if profile.protocolType != .subscription {
            let latency = await tcpLatency(host: profile.host, port: profile.port)
            if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
                profiles[index].latencyMilliseconds = latency
            }
            return
        }

        if importedServers[profile.id] == nil {
            await loadSubscription(profile)
        }
        guard var servers = importedServers[profile.id], !servers.isEmpty else { return }

        for index in servers.indices {
            servers[index].latencyMilliseconds = await tcpLatency(
                host: servers[index].host,
                port: servers[index].port
            )
            importedServers[profile.id] = servers
        }
    }

    private func tcpLatency(host: String?, port: Int?) async -> Int? {
        guard let host, !host.isEmpty,
              let rawPort = UInt16(exactly: port ?? 443),
              rawPort > 0,
              let endpointPort = NWEndpoint.Port(rawValue: rawPort) else { return nil }

        return await withCheckedContinuation { continuation in
            let connection = NWConnection(host: NWEndpoint.Host(host), port: endpointPort, using: .tcp)
            let startedAt = DispatchTime.now()
            var completed = false

            connection.stateUpdateHandler = { state in
                guard !completed else { return }
                switch state {
                case .ready:
                    completed = true
                    let elapsed = DispatchTime.now().uptimeNanoseconds - startedAt.uptimeNanoseconds
                    connection.cancel()
                    continuation.resume(returning: Int(elapsed / 1_000_000))
                case .failed, .cancelled:
                    completed = true
                    connection.cancel()
                    continuation.resume(returning: nil)
                default:
                    break
                }
            }

            connection.start(queue: .main)
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                guard !completed else { return }
                completed = true
                connection.cancel()
                continuation.resume(returning: nil)
            }
        }
    }

    private func websiteURL(for profile: ServerProfile) -> URL? {
        if profile.protocolType == .subscription { return URL(string: profile.source) }
        guard let host = profile.host else { return nil }
        return URL(string: "https://\(host)")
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
        if profile.source == selectedServerSource ||
            (importedServers[profile.id]?.contains(where: { $0.source == selectedServerSource }) == true) {
            selectedServerSource = ""
            selectedServerID = nil
        }
        profiles.removeAll { $0.id == profile.id }
        importedServers.removeValue(forKey: profile.id)
        expandedProfiles.remove(profile.id)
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

private struct LiquidGlassCard: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.24), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        }
        #else
        content.background(.ultraThinMaterial, in: shape)
            .overlay(shape.stroke(.white.opacity(0.24), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        #endif
    }
}

private struct LiquidGlassRow: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.28), lineWidth: 0.8))
        }
        #else
        content.background(.ultraThinMaterial, in: shape)
            .overlay(shape.stroke(.white.opacity(0.28), lineWidth: 0.8))
        #endif
    }
}

private struct LiquidGlassCircle: ViewModifier {
    func body(content: Content) -> some View {
        let shape = Circle()
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.3), lineWidth: 0.8))
        }
        #else
        content.background(.ultraThinMaterial, in: shape)
            .overlay(shape.stroke(.white.opacity(0.3), lineWidth: 0.8))
        #endif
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
