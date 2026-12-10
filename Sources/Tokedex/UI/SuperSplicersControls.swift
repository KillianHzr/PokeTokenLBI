import SwiftUI

/// The Super Splicers' choice: 2 Pokémon among the species graduated that Infinite Fusion lists, the fusion
/// shown as it will hatch, then the egg in exchange for the Pokémon raised (`CompanionStore.useSuperSplicers`).
@MainActor
struct SuperSplicersControls: View {
    let store: CompanionStore
    let nav: PopoverNavigation
    @State private var head: Int?
    @State private var body_: Int?
    @State private var picking: Slot?
    @State private var search = ""

    private enum Slot { case head, body }
    private static let cell: CGFloat = 40

    var body: some View {
        let l = store.l
        VStack(alignment: .leading, spacing: 8) {
            if !store.fusionsOpen {
                Text(l.fusionsNotOpenYet).font(.caption2).foregroundStyle(.tertiary)
            } else {
                HStack(spacing: 10) {
                    slot(head, .head)
                    Image(systemName: "plus").foregroundStyle(.secondary)
                    slot(body_, .body)
                    Spacer()
                    if let head, let body_ {
                        FusionSpriteView(key: FusionKey(head: head, body: body_), size: 48)
                    }
                }
                if let picking { picker(picking) }
                if let head, let body_ {
                    ReleaseForEggControls(store: store, nav: nav,
                                          detail: store.fusionName(FusionKey(head: head, body: body_), language: store.language) ?? "",
                                          actionTitle: l.useItem,
                                          isAvailable: store.state.active == nil || store.canSendOffActive(onReturn: false),
                                          unavailableText: l.useNeedsPokemon,
                                          confirmText: l.stoneConfirm(store.displayName, l.itemName(.superSplicers))) {
                        store.useSuperSplicers(head: head, body: body_)
                    }
                } else {
                    Text(l.superSplicersPick).font(.caption2).foregroundStyle(.tertiary)
                }
            }
        }
    }

    /// A Pokémon to pick, named once picked.
    private func slot(_ id: Int?, _ which: Slot) -> some View {
        Button { picking = picking == which ? nil : which } label: {
            VStack(spacing: 2) {
                if let id {
                    SpriteView(speciesID: id, size: 32, sameScale: true)
                } else {
                    Image(systemName: "questionmark.circle").font(.system(size: 22)).foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                }
                if let id { Text(name(id)).font(.caption2.weight(.semibold)).lineLimit(1) }
            }
        }
        .buttonStyle(.borderless)
    }

    private func picker(_ which: Slot) -> some View {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        let ids = store.superSplicersChoices.filter { id in
            guard !query.isEmpty else { return true }
            return String(id) == query || name(id).lowercased().contains(query)
        }
        return VStack(alignment: .leading, spacing: 6) {
            TextField(store.l.dexSearchPlaceholder, text: $search).textFieldStyle(.roundedBorder).font(.system(size: 12))
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.cell), spacing: 4), count: 7), spacing: 4) {
                    ForEach(ids, id: \.self) { id in
                        Button {
                            if which == .head { head = id } else { body_ = id }
                            picking = nil
                            search = ""
                        } label: {
                            SpriteView(speciesID: id, size: Self.cell - 4, sameScale: true)
                                .frame(width: Self.cell, height: Self.cell)
                        }
                        .buttonStyle(.borderless)
                        .hoverTip(name(id))
                    }
                }
                .reservesScrollerLane()
            }
            .frame(height: 160)
        }
    }

    private func name(_ id: Int) -> String {
        PokemonNameDisplayStore.shared.names[PokemonNameResource(kind: .pokemonSpecies, name: "\(id)")]
            .flatMap(store.language.resolveName) ?? "#\(id)"
    }
}
