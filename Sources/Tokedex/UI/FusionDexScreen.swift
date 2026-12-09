import SwiftUI

/// The fusion Pokédex: only the fusions had, newest first, never the missing ones (Killian, 2026-12-09), with the
/// count out of every fusion there is.
@MainActor
struct FusionDexScreen: View {
    let store: CompanionStore
    let onBack: () -> Void

    private static let cell: CGFloat = 56
    @State private var searchText = ""

    var body: some View {
        let l = store.l
        let entries = visibleEntries
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button { onBack() } label: { Label(l.back, systemImage: "chevron.left").labelStyle(.titleAndIcon) }
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.cancelAction)
                Spacer(minLength: 4)
                Image(systemName: "arrow.triangle.merge").foregroundStyle(.secondary)
                Text(l.hatchModeFusion).font(.headline).lineLimit(1)
            }
            HStack(spacing: 8) {
                Text(l.fusionDexCount(store.fusionDexCount, total: FusionCatalog.total))
                    .font(.caption).monospacedDigit()
                if store.shinyFusionCount > 0 {
                    Text(l.fusionDexShinyCount(store.shinyFusionCount)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            TextField(l.dexSearchPlaceholder, text: $searchText).textFieldStyle(.roundedBorder).font(.system(size: 12))
            if store.state.fusionDex.isEmpty {
                Text(l.fusionDexEmpty).font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 20)
            } else {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.cell), spacing: 6), count: 5), spacing: 8) {
                        ForEach(entries, id: \.self) { entry in
                            VStack(spacing: 2) {
                                FusionSpriteView(key: entry.key, size: Self.cell, shiny: entry.isShiny)
                                Text(store.fusionName(entry.key, language: store.language) ?? "…")
                                    .font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .hoverTip(names(entry.key))
                            .task(id: entry.key) { await store.loadFusionNames(entry.key) }
                        }
                    }
                    .reservesScrollerLane()
                }
            }
        }
    }

    /// The fusions had, newest first, a shiny one beside its plain one; filtered by a half's name when searched.
    private var visibleEntries: [FusionDexEntry] {
        let all = store.state.fusionDex.reversed()
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return Array(all) }
        return all.filter { names($0.key).lowercased().contains(query) }
    }

    /// The fusion's name and its two halves', for the tooltip and the search.
    private func names(_ key: FusionKey) -> String {
        let name = store.fusionName(key, language: store.language) ?? ""
        let halves = [key.head, key.body].map { id in
            PokemonNameDisplayStore.shared.names[PokemonNameResource(kind: .pokemonSpecies, name: "\(id)")]
                .flatMap(store.language.resolveName) ?? "#\(id)"
        }
        return "\(name) (\(halves.joined(separator: " + ")))"
    }
}
