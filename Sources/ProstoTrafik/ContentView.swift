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

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                connectionPanel

                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Мои серверы").font(.title3.bold())
                        Text("\(profiles.count) сохранено")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Добавить", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if profiles.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "server.rack")
                            .font(.system(size: 34))
                            .foregroundStyle(.secondary)
                        Text("Пока нет серверов")
                            .font(.headline)
                        Text("Нажми «Добавить» и вставь ссылку VLESS, VMess, Trojan, Shadowsocks, Hysteria2, TUIC или WireGuard.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                    Spacer()
                } else {
                    List {
                        ForEach(profiles) { profile in
                            Button {
                                selectedProfile = profile
                            } label: {
                                ServerRow(profile: profile)
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 9, leading: 12, bottom: 9, trailing: 12))
                        }
                        .onDelete(perform: deleteProfiles)
                    }
                    .listStyle(.plain)
                }
            }
            .padding()
            .navigationTitle("ProstoTrafik")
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
            .alert("Не удалось добавить сервер", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var connectionPanel: some View {
        VStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 38))
                .foregroundStyle(.tint)
            Text("Список серверов")
                .font(.title2.bold())
            Text("Добавляй ссылки и открывай карточку сервера, чтобы посмотреть его данные.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private var importSheet: some View {
        NavigationStack {
            Form {
                Section("Ссылка сервера") {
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
                    Text("Поддерживаются одиночные ссылки VLESS, VMess, Trojan, Shadowsocks, Hysteria2, TUIC и WireGuard, а также HTTP(S)-ссылки подписок. Загрузка серверов из подписки будет отдельной функцией.")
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

    private func deleteProfiles(at offsets: IndexSet) {
        profiles.remove(atOffsets: offsets)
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

private struct ServerRow: View {
    let profile: ServerProfile

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "server.rack")
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 38, height: 38)
                .background(.tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name)
                    .font(.headline)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(profile.protocolType.rawValue)
                    if let host = profile.host {
                        Text("·")
                        Text(host).lineLimit(1)
                    }
                    if let port = profile.port {
                        Text(":\(port)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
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
