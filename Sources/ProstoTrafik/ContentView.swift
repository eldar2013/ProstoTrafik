import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct ContentView: View {
    @State private var profiles: [ServerProfile] = []
    @State private var importText = ""
    @State private var showingImporter = false
    @State private var errorMessage: String?
    @State private var selectedProfileID: UUID?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                connectionPanel

                HStack {
                    Text("Мои серверы")
                        .font(.title3.bold())
                    Spacer()
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Импорт", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if profiles.isEmpty {
                    ContentUnavailableView(
                        "Пока нет серверов",
                        systemImage: "server.rack",
                        description: Text("Вставь ссылку VLESS, VMess, Trojan, Shadowsocks, Hysteria2, TUIC или WireGuard.")
                    )
                    Spacer()
                } else {
                    List {
                        ForEach(profiles) { profile in
                            Button {
                                selectedProfileID = profile.id
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(profile.name).font(.headline)
                                        Text(profile.protocolType.rawValue)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if selectedProfileID == profile.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.tint)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { profiles.remove(atOffsets: $0) }
                    }
                    .listStyle(.plain)
                }
            }
            .padding()
            .navigationTitle("ProstoTrafik")
            .sheet(isPresented: $showingImporter) {
                importSheet
                    .presentationDetents([.medium, .large])
            }
            .alert("Не удалось импортировать", isPresented: Binding(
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
        VStack(spacing: 12) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 42))
                .foregroundStyle(.tint)
            Text("VPN не подключён")
                .font(.title2.bold())
            Text("Подключение появится после интеграции sing-box и системного VPN-модуля iOS.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Подключить") {}
                .buttonStyle(.borderedProminent)
                .disabled(true)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22))
    }

    private var importSheet: some View {
        NavigationStack {
            Form {
                Section("Ссылка сервера или подписки") {
                    TextEditor(text: $importText)
                        .frame(minHeight: 110)
                    Button {
                        importFromClipboard()
                    } label: {
                        Label("Вставить из буфера обмена", systemImage: "doc.on.clipboard")
                    }
                    Button("Добавить сервер") {
                        addProfile()
                    }
                    .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section {
                    Text("На этом этапе добавляется одна ссылка за раз. Обработка содержимого подписок и QR-сканер будут добавлены отдельно.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Импорт")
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
            profiles.append(profile)
            selectedProfileID = profile.id
            importText = ""
            showingImporter = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
