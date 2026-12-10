import SwiftUI

/// The fusion Pokédex, the Pokédex switched to Fusions: only the fusions had, never the missing ones (Killian,
/// 2026-12-09), with the count out of every fusion there is, the Pokédex's own tools (search, shiny and ♥ filters,
/// rarities, sort), its catch log of the fusions graduated, as the Pokémon's (Killian, 2026-12-10), and a page for each
/// fusion, where it is liked, opened from the grid, the log or Home (`PopoverNavigation.openedFusion`).
@MainActor
struct FusionDexList: View {
    let store: CompanionStore
    let nav: PopoverNavigation

    private static let cell: CGFloat = 56
    /// The catch log's orders that mean something for a fusion had: no "most caught", a fusion is had once.
    static let sorts: [CompanionStore.CatchLogSortOption] = [.recentFirst, .oldestFirst, .numberAsc, .numberDesc,
                                                             .nameAsc, .nameDesc, .rarityDesc]
    @State private var searchText = ""
    @State private var shinyOnly = false
    @State private var favoritesOnly = false
    @State private var rarity: Rarity?
    @State private var sort: CompanionStore.CatchLogSortOption = .recentFirst

    var body: some View {
        @Bindable var nav = nav
        if let key = nav.openedFusion {
            // Its page shows it as had: plain first, else shiny; one never had (Home's, a fusion's first stage) as is.
            let had = store.state.fusionDex.filter { $0.key == key }
            FusionDetailView(store: store, entry: had.first { !$0.isShiny } ?? had.first
                                 ?? FusionDexEntry(key: key, isShiny: false, firstAt: store.currentDate)) {
                nav.openedFusion = nil
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                PillPicker(selection: $nav.showingCollectionLog,
                           options: [(false, store.l.dexTitle), (true, store.l.catchLogTitle)])
                if nav.showingCollectionLog { log } else { list }
            }
        }
    }

    private var list: some View {
        let l = store.l
        let all = store.state.fusionDex
        // Every filter but the rarity's: the chips count what the others leave.
        let unrated = Self.visible(all, query: searchText, shinyOnly: shinyOnly,
                                   favorites: favoritesOnly ? store.state.favoriteFusions : nil, rarity: nil, sort: sort,
                                   searchText: names, title: title)
        let entries = rarity.map { r in unrated.filter { $0.key.rarity == r } } ?? unrated
        return VStack(alignment: .leading, spacing: 8) {
            toolbar
            HStack(spacing: 8) {
                Text(l.fusionDexCount(store.fusionDexCount, total: FusionCatalog.total))
                    .font(.caption).monospacedDigit()
                if store.shinyFusionCount > 0 {
                    Text(l.fusionDexShinyCount(store.shinyFusionCount)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            if !all.isEmpty { rarityChips(unrated) }
            if all.isEmpty {
                Text(l.fusionDexEmpty).font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 20)
            } else if entries.isEmpty {
                Text(l.fusionDexNoMatch).font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 20)
            } else {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.cell), spacing: 6), count: 5), spacing: 8) {
                        ForEach(entries, id: \.self) { entry in cell(entry) }
                    }
                    .reservesScrollerLane()
                }
            }
        }
    }

    private func cell(_ entry: FusionDexEntry) -> some View {
        Button { nav.openedFusion = entry.key } label: {
            VStack(spacing: 2) {
                FusionSpriteView(key: entry.key, size: Self.cell, shiny: entry.isShiny)
                    // A glyph says it, not the colours alone.
                    .overlay(alignment: .topLeading) {
                        if entry.isShiny {
                            Image(systemName: "sparkles").font(.system(size: 9, weight: .bold)).foregroundStyle(.yellow)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if store.isFavorite(fusion: entry.key) {
                            Image(systemName: "heart.fill").font(.system(size: 9)).foregroundStyle(.pink)
                        }
                    }
                Text(title(entry.key).isEmpty ? "…" : title(entry.key))
                    .font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverTip(names(entry.key))
        .task(id: entry.key) { await store.loadFusionNames(entry.key) }
    }

    // MARK: The catch log

    /// The fusions graduated, each an individual with its date, nature, level and IVs, under the same tools as the
    /// grid; one opens its fusion's page.
    private var log: some View {
        let l = store.l
        let all = store.state.graduatedFusions
        let unrated = Self.visibleLog(all, query: searchText, shinyOnly: shinyOnly,
                                      favorites: favoritesOnly ? store.state.favoriteFusions : nil, rarity: nil, sort: sort,
                                      searchText: names, title: title)
        let shown = rarity.map { r in unrated.filter { $0.rarity == r } } ?? unrated
        return VStack(alignment: .leading, spacing: 8) {
            toolbar
            Text(l.fusionLogCount(all.count)).font(.caption).monospacedDigit()
            if !all.isEmpty { logRarityChips(unrated) }
            if all.isEmpty {
                Text(l.fusionLogEmpty).font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 20)
            } else if shown.isEmpty {
                Text(l.fusionDexNoMatch).font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 20)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(shown) { fusion in
                            FusionLogRow(store: store, fusion: fusion) { nav.openedFusion = fusion.key }
                        }
                    }
                    .reservesScrollerLane()
                }
            }
        }
    }

    private func logRarityChips(_ fusions: [GraduatedFusion]) -> some View {
        WrappingHStack(spacing: 4, lineSpacing: 4) {
            ForEach(rarityDisplayOrder, id: \.self) { r in
                let count = fusions.filter { $0.rarity == r }.count
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { rarity = rarity == r ? nil : r }
                } label: {
                    RarityTally(label: store.l.rarityLabel(r), count: count, color: rarityColor(r), isSelected: rarity == r)
                }
                .buttonStyle(.plain)
                .disabled(count == 0 && rarity != r)
                .hoverTip(store.l.dexFilterHint)
            }
        }
    }

    /// The fusions graduated the log shows, under the grid's search, filters and orders (`visible`); a rarity, the
    /// individual's own.
    static func visibleLog(_ all: [GraduatedFusion], query: String, shinyOnly: Bool, favorites: Set<Int>?, rarity: Rarity?,
                           sort: CompanionStore.CatchLogSortOption, searchText: (FusionKey) -> String,
                           title: (FusionKey) -> String) -> [GraduatedFusion] {
        let rated = rarity.map { r in all.filter { $0.rarity == r } } ?? all
        let entries = rated.map { FusionDexEntry(key: $0.key, isShiny: $0.isShiny, firstAt: $0.caughtAt) }
        var left = Dictionary(grouping: rated.indices, by: { entries[$0] })
        return visible(entries, query: query, shinyOnly: shinyOnly, favorites: favorites, rarity: nil, sort: sort,
                       searchText: searchText, title: title)
            .compactMap { entry in left[entry]?.popLast().map { rated[$0] } }
    }

    // MARK: Tools, as the Pokédex's

    private var toolbar: some View {
        let l = store.l
        return HStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary).font(.system(size: 13))
                TextField(l.dexSearchPlaceholder, text: $searchText).textFieldStyle(.plain).font(.system(size: 13))
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).font(.system(size: 13))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(l.clearFilters)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.secondary.opacity(0.2), lineWidth: 0.5))
            filterButton(shinyOnly, off: "sparkle", on: "sparkles", color: .yellow, help: l.filterShinyOnly) {
                shinyOnly.toggle()
            }
            filterButton(favoritesOnly, off: "heart", on: "heart.fill", color: .pink, help: l.filterFavoritesOnly) {
                favoritesOnly.toggle()
            }
            sortMenu
        }
    }

    private func filterButton(_ isOn: Bool, off: String, on: String, color: Color, help: String,
                              action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { action() }
        } label: {
            // Filled or not says it, not the colour alone.
            Image(systemName: isOn ? on : off)
                .font(.system(size: 13, weight: isOn ? .bold : .regular))
                .foregroundStyle(isOn ? color : Color.secondary)
                .frame(width: 16, height: 16)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(isOn ? color.opacity(0.18) : Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(isOn ? color.opacity(0.6) : Color.secondary.opacity(0.2), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .hoverTip(help)
        .accessibilityLabel(help)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var sortMenu: some View {
        let custom = sort != .recentFirst
        return Menu {
            ForEach(Self.sorts) { option in
                Button {
                    sort = option
                } label: {
                    HStack {
                        Text(store.l.label(for: option))
                        if sort == option { Image(systemName: "checkmark") }
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 13))
                .foregroundStyle(custom ? Color.accentColor : Color.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(custom ? Color.accentColor.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(custom ? Color.accentColor.opacity(0.5) : Color.secondary.opacity(0.2), lineWidth: 0.5))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .hoverTip(store.l.sortTitle)
        .accessibilityLabel(store.l.sortTitle)
    }

    /// The rarities of the fusions shown, each a filter, as in the Pokédex.
    private func rarityChips(_ entries: [FusionDexEntry]) -> some View {
        WrappingHStack(spacing: 4, lineSpacing: 4) {
            ForEach(rarityDisplayOrder, id: \.self) { r in
                let count = entries.filter { $0.key.rarity == r }.count
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { rarity = rarity == r ? nil : r }
                } label: {
                    RarityTally(label: store.l.rarityLabel(r), count: count, color: rarityColor(r), isSelected: rarity == r)
                }
                .buttonStyle(.plain)
                .disabled(count == 0 && rarity != r)
                .hoverTip(store.l.dexFilterHint)
            }
        }
    }

    // MARK: What shows

    /// The fusions shown: those the search finds (by name, a half's name or Infinite Fusion's number "head.body"),
    /// shiny ones only, liked ones only (`favorites`, codes) and one rarity when asked, in the order asked. The same
    /// fusion had plain and shiny keeps the plain one first.
    static func visible(_ all: [FusionDexEntry], query: String, shinyOnly: Bool, favorites: Set<Int>?, rarity: Rarity?,
                        sort: CompanionStore.CatchLogSortOption, searchText: (FusionKey) -> String,
                        title: (FusionKey) -> String) -> [FusionDexEntry] {
        let query = query.trimmingCharacters(in: .whitespaces).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let kept = all.enumerated().filter { _, entry in
            let key = entry.key
            if shinyOnly, !entry.isShiny { return false }
            if let favorites, !(FusionCatalog.code(key).map(favorites.contains) ?? false) { return false }
            if let rarity, key.rarity != rarity { return false }
            guard !query.isEmpty else { return true }
            let number = "\(key.headNumber ?? 0).\(key.bodyNumber ?? 0)"
            return number.hasPrefix(query) || searchText(key).lowercased().contains(query)
        }
        func number(_ key: FusionKey) -> (Int, Int) { (key.headNumber ?? .max, key.bodyNumber ?? .max) }
        let sorted = kept.sorted { a, b in
            let (i, x) = a, (j, y) = b
            let shiny = (x.isShiny ? 1 : 0, i) < (y.isShiny ? 1 : 0, j)
            switch sort {
            case .oldestFirst:
                return (x.firstAt, i) < (y.firstAt, j)
            case .numberAsc, .numberDesc:
                let (p, q) = (number(x.key), number(y.key))
                if p != q { return sort == .numberAsc ? p < q : p > q }
                return shiny
            case .nameAsc, .nameDesc:
                let order = title(x.key).localizedStandardCompare(title(y.key))
                if order != .orderedSame { return sort == .nameAsc ? order == .orderedAscending : order == .orderedDescending }
                return shiny
            case .rarityDesc:
                let (p, q) = (x.key.rarity.sortRank, y.key.rarity.sortRank)
                if p != q { return p > q }
                return (x.firstAt, i) > (y.firstAt, j)
            case .recentFirst, .countDesc:
                return (x.firstAt, i) > (y.firstAt, j)
            }
        }
        return sorted.map(\.element)
    }

    private func title(_ key: FusionKey) -> String { store.fusionName(key, language: store.language) ?? "" }

    /// The fusion's name and its two halves', for the tooltip and the search.
    private func names(_ key: FusionKey) -> String {
        "\(title(key)) (\([key.head, key.body].map(speciesName).joined(separator: " + ")))"
    }

    private func speciesName(_ id: Int) -> String {
        PokemonNameDisplayStore.shared.names[PokemonNameResource(kind: .pokemonSpecies, name: "\(id)")]
            .flatMap(store.language.resolveName) ?? "#\(id)"
    }
}

/// A fusion's page in the fusion Pokédex, as a Pokémon's in the Pokédex: its sprites (the shiny one when had), types,
/// rarity, the two Pokémon fused, base stats by Infinite Fusion's rule, when first had and how many graduated, and
/// the ♥ that likes it (the ♥ filters of the fusion Pokédex and of the dungeon teams).
@MainActor
struct FusionDetailView: View {
    let store: CompanionStore
    let entry: FusionDexEntry
    let onBack: () -> Void
    @State private var tab: Tab
    @State private var selectedID = ""
    /// The slot of the dungeon loop being changed (`LoopEditor`).
    @State private var editingLoopSlot: Int?

    /// A Pokémon page's tabs (`PokemonDetailView.DetailTab`), costumes aside.
    enum Tab: Hashable { case individual, battle, species, moves }

    init(store: CompanionStore, entry: FusionDexEntry, onBack: @escaping () -> Void, initialTab: Tab = .individual) {
        self.store = store
        self.entry = entry
        self.onBack = onBack
        _tab = State(initialValue: initialTab)
    }

    private var key: FusionKey { entry.key }
    /// Its individuals graduated, the latest first.
    private var individuals: [GraduatedFusion] {
        store.state.graduatedFusions.filter { $0.key == key }.sorted { $0.caughtAt > $1.caughtAt }
    }
    private var individual: GraduatedFusion? { individuals.first { $0.id == selectedID } ?? individuals.first }
    /// The individual whose dungeon moves the Battle tab edits, when it can join a team.
    private var loopIndividual: DexEntry? {
        guard let individual, store.dungeonCandidates.contains(where: { $0.id == individual.id }) else { return nil }
        return individual.teamEntry
    }
    private var shownTabs: [Tab] { [.individual] + (loopIndividual == nil ? [] : [.battle]) + [.species, .moves] }

    private func tabTitle(_ tab: Tab) -> String {
        switch tab {
        case .individual: store.l.dexTabIndividual
        case .battle: store.l.dexTabBattle
        case .species: store.l.dexTabSpecies
        case .moves: store.l.dexTabMoves
        }
    }

    var body: some View {
        let l = store.l
        let had = store.state.fusionDex.filter { $0.key == key }
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Button { onBack() } label: { Label(l.back, systemImage: "chevron.left").labelStyle(.titleAndIcon) }
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.cancelAction)
                Spacer(minLength: 4)
                Text("#\(key.headNumber ?? 0).\(key.bodyNumber ?? 0)")
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                Text(store.fusionName(key, language: store.language) ?? "…").font(.headline).lineLimit(1)
                favoriteButton(key)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 18) {
                        Spacer()
                        if had.contains(where: { !$0.isShiny }) { FusionSpriteView(key: key, size: 112) }
                        if had.contains(where: \.isShiny) {
                            FusionSpriteView(key: key, size: 112, shiny: true)
                                .overlay(alignment: .topLeading) {
                                    Image(systemName: "sparkles").font(.system(size: 12, weight: .bold)).foregroundStyle(.yellow)
                                }
                        }
                        Spacer()
                    }
                    HStack(spacing: 8) {
                        TypeBadges(types: key.types.map(\.rawValue), language: store.language, size: 10)
                        Spacer()
                        Circle().fill(rarityColor(key.rarity)).frame(width: 8, height: 8)
                        Text(l.rarityLabel(key.rarity)).font(.caption.weight(.semibold))
                    }
                    let tabs = shownTabs
                    PillPicker(selection: Binding(get: { tabs.contains(tab) ? tab : tabs[0] }, set: { tab = $0 }),
                               options: tabs.map { ($0, tabTitle($0)) })
                    switch tabs.contains(tab) ? tab : tabs[0] {
                    case .individual: individualTab
                    case .battle:
                        if let member = loopIndividual {
                            LoopEditor(store: store, entry: member, dungeon: nil, editingSlot: $editingLoopSlot, asCard: true)
                                .onChange(of: member.id) { _, _ in editingLoopSlot = nil }
                        }
                    case .species:
                        halves(key)
                        speciesSection(key)
                        if let stats = FusionMoves.battleData(key)?.baseStats { baseStats(stats) }
                        facts(had: had, key: key)
                    case .moves: movesSection(key)
                    }
                }
                .padding(.bottom, 8)
                .reservesScrollerLane()
            }
        }
        .task(id: key) {
            await store.loadFusionNames(key)
            // Both halves' moves, for the Moves tab and the Battle tab's picker.
            await store.loadPokemonDetails(speciesID: key.head, form: key.headForm)
            await store.loadPokemonDetails(speciesID: key.body, form: key.bodyForm)
        }
    }

    // MARK: Individual

    @ViewBuilder private var individualTab: some View {
        if individuals.count > 1 {
            Picker(store.l.pokemonIndividual, selection: Binding(get: { individual?.id ?? "" }, set: { selectedID = $0 })) {
                ForEach(Array(individuals.enumerated()), id: \.element.id) { index, fusion in
                    Text(individualLabel(fusion, index: index)).tag(fusion.id)
                }
            }
            .pickerStyle(.menu)
        }
        if let individual, let profile = individual.profile {
            individualSection(individual, profile: profile)
            if let record = individual.raising {
                RaisingRecordCard(record: record, entry: individual.teamEntry, store: store)
            }
        } else {
            Text(individuals.isEmpty ? store.l.fusionNoIndividual : store.l.dexAppearancePreview)
                .font(.callout).foregroundStyle(.secondary)
            if let stats = FusionMoves.battleData(key)?.baseStats { baseStats(stats) }
        }
    }

    private func individualLabel(_ fusion: GraduatedFusion, index: Int) -> String {
        let l = store.l
        let appearance = fusion.isShiny ? "✨ \(l.dexShinyLabel)" : l.dexNormalLabel
        let date = fusion.caughtAt.formatted(Date.FormatStyle(date: .numeric, time: .omitted)
            .locale(Locale(identifier: store.language.rawValue)))
        return "#\(index + 1) · \(appearance) · Lv. \(fusion.profile?.level ?? 5) · \(date)"
    }

    /// Its level, gender, nature and ability, its stats with its IVs and the moves it knows, as a Pokémon's.
    private func individualSection(_ fusion: GraduatedFusion, profile: PokemonProfile) -> some View {
        let l = store.l
        let base = Dictionary(uniqueKeysWithValues: zip(PokemonStatCalculator.order,
                                                        FusionMoves.battleData(key)?.baseStats ?? []))
        let stats = PokemonStatCalculator.stats(baseStats: base, speciesID: key.body, profile: profile, nature: fusion.nature)
        return VStack(alignment: .leading, spacing: 8) {
            title(l.pokemonIndividual)
            HStack(spacing: 12) {
                fact(l.level, "\(profile.level)")
                // As it fights in the dungeons (`DungeonTeamBuilder.fusionSpec`): drawn on its body's rate if unset.
                fact(l.gender, l.genderLabel(profile.gender ?? SpeciesInfo.all[key.body]?.genderRate.map(profile.drawnGender)))
                fact(l.nature, fusion.nature?.name(store.language) ?? "-")
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(l.ability).font(.system(size: 11)).foregroundStyle(.secondary)
                if let name = profile.abilityName {
                    PokemonNameLabel(.ability, name, language: store.language,
                                     suffix: profile.abilityIsHidden ? " · " + l.hiddenAbility : "")
                        .font(.callout.weight(.semibold))
                } else {
                    Text("-").font(.callout.weight(.semibold))
                }
            }
            VStack(alignment: .leading, spacing: 5) {
                title(l.actualStats)
                let scale = PokemonStatCalculator.displayScaleMaximum(for: stats.map(\.value))
                ForEach(stats) { stat in
                    statRow(stat.name, value: stat.value, iv: stat.iv, scaleMaximum: scale)
                }
            }
            title(l.activeMoves)
            if profile.moves.isEmpty {
                Text(l.noLevelMoves).font(.callout).foregroundStyle(.secondary)
            } else {
                ForEach(profile.moves) { move in
                    HStack {
                        PokemonNameLabel(.move, move.name, language: store.language)
                        Spacer()
                        Text("Lv. \(move.learnedAtLevel)").foregroundStyle(.secondary)
                    }
                    .font(.callout)
                }
            }
        }
        .designCard()
    }

    // MARK: Species

    private func favoriteButton(_ key: FusionKey) -> some View {
        let liked = store.isFavorite(fusion: key)
        let label = liked ? store.l.favoriteRemove : store.l.favoriteAdd
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) { store.toggleFavorite(fusion: key) }
        } label: {
            // Filled or not says it, not the pink alone.
            Image(systemName: liked ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(liked ? Color.pink : Color.secondary)
                .frame(width: 28, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverTip(label)
        .accessibilityLabel(label)
    }

    /// The two Pokémon fused.
    private func halves(_ key: FusionKey) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            title(store.l.fusionMadeOf)
            HStack(spacing: 12) {
                half(key.head, key.headForm)
                Image(systemName: "plus").foregroundStyle(.secondary)
                half(key.body, key.bodyForm)
                Spacer()
            }
        }
        .designCard()
    }

    private func half(_ id: Int, _ form: PokemonForm?) -> some View {
        HStack(spacing: 6) {
            SpriteView(speciesID: id, size: 40, form: form, sameScale: true)
            Text(speciesName(id)).font(.callout.weight(.semibold)).lineLimit(1)
        }
    }

    private func speciesName(_ id: Int) -> String {
        PokemonNameDisplayStore.shared.names[PokemonNameResource(kind: .pokemonSpecies, name: "\(id)")]
            .flatMap(store.language.resolveName) ?? "#\(id)"
    }

    /// Its base stat total and the abilities it can have: both halves' (Infinite Fusion's), the head's first.
    private func speciesSection(_ key: FusionKey) -> some View {
        let data = FusionMoves.battleData(key)
        var seen = Set<String>()
        let abilities = (data?.abilities ?? []).filter { seen.insert($0.slug).inserted }
        return VStack(alignment: .leading, spacing: 7) {
            title(store.l.speciesData)
            HStack(spacing: 14) {
                fact(store.l.baseStatTotal, "\(data?.baseStats.reduce(0, +) ?? 0)")
            }
            title(store.l.possibleAbilities)
            PokemonNameLabel(items: abilities.map { option in
                PokemonNameItem(resource: .init(kind: .ability, name: option.slug),
                                suffix: option.hidden ? " (\(store.l.hidden))" : "")
            }, language: store.language)
            .font(.callout).foregroundStyle(.secondary)
        }
        .designCard()
    }

    private func baseStats(_ stats: [Int]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            title(store.l.baseStats)
            ForEach(Array(zip(PokemonStatCalculator.order, stats)), id: \.0) { name, value in
                statRow(name, value: value, iv: nil, scaleMaximum: 300)
            }
        }
        .designCard()
    }

    private func statRow(_ name: String, value: Int, iv: Int?, scaleMaximum: Int) -> some View {
        let color = PokemonDetailView.statColor(name)
        return HStack(spacing: 6) {
            Text(store.l.statLabel(name)).frame(width: 74, alignment: .leading)
            Capsule().fill(Color.primary.opacity(0.08))
                .overlay(alignment: .leading) {
                    GeometryReader { geo in
                        Capsule().fill(LinearGradient(colors: [color.opacity(0.75), color], startPoint: .leading,
                                                      endPoint: .trailing))
                            .frame(width: geo.size.width * min(1, Double(value) / Double(max(1, scaleMaximum))))
                    }
                }
                .frame(height: 7)
            Text("\(value)").font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit()
                .frame(width: 30, alignment: .trailing)
            if let iv { Text("IV \(iv)").foregroundStyle(.secondary).frame(width: 38, alignment: .trailing) }
        }
        .font(.system(size: 12))
    }

    private func facts(had: [FusionDexEntry], key: FusionKey) -> some View {
        let first = had.map(\.firstAt).min().map {
            $0.formatted(Date.FormatStyle(date: .numeric, time: .omitted).locale(Locale(identifier: store.language.rawValue)))
        } ?? "-"
        return HStack(spacing: 24) {
            fact(store.l.fusionFirstHad, first)
            fact(store.l.fusionGraduated, "\(individuals.count)")
            Spacer()
        }
        .designCard()
    }

    // MARK: Moves

    /// The moves a fusion can learn: both halves' (Infinite Fusion's), each with the half or halves it comes from.
    static func learnableMoves(head: PokemonDetails?, body: PokemonDetails?) -> [(name: String, fromHead: Bool, fromBody: Bool)] {
        let headMoves = Set(head?.moves.map(\.name) ?? []), bodyMoves = Set(body?.moves.map(\.name) ?? [])
        var seen = Set<String>()
        return ((body?.moves ?? []) + (head?.moves ?? [])).map(\.name).filter { seen.insert($0).inserted }
            .map { ($0, headMoves.contains($0), bodyMoves.contains($0)) }
    }

    @ViewBuilder private func movesSection(_ key: FusionKey) -> some View {
        let head = store.pokemonDetails(speciesID: key.head, form: key.headForm)
        let body = store.pokemonDetails(speciesID: key.body, form: key.bodyForm)
        if head == nil || body == nil {
            HStack { Spacer(); ProgressView(); Text(store.l.loadingPokemonDetails); Spacer() }
                .foregroundStyle(.secondary).padding(.vertical, 30)
        } else {
            let moves = Self.learnableMoves(head: head, body: body)
            let headName = speciesName(key.head), bodyName = speciesName(key.body)
            LazyVStack(alignment: .leading, spacing: 6) {
                title(store.l.completeMoveList(moves.count))
                ForEach(moves, id: \.name) { move in
                    HStack(alignment: .firstTextBaseline) {
                        PokemonNameLabel(.move, move.name, language: store.language)
                        Spacer()
                        Text([move.fromHead ? headName : nil, move.fromBody ? bodyName : nil].compactMap { $0 }
                                .joined(separator: " · "))
                            .foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                    }
                    .font(.callout)
                    Divider()
                }
            }
            .designCard()
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 11)).foregroundStyle(.secondary)
            Text(value).font(.callout.weight(.semibold)).monospacedDigit()
        }
    }

    private func title(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold, design: .rounded)).tracking(0.6)
            .foregroundStyle(.secondary)
    }
}

/// A fusion graduated in the fusions' catch log, as a Pokémon's row: its rarity, shiny and ♥, nature, the fusion and its
/// two Pokémon, when it graduated, its level and IVs. A click opens its fusion's page.
@MainActor
struct FusionLogRow: View {
    let store: CompanionStore
    let fusion: GraduatedFusion
    let onOpen: () -> Void

    var body: some View {
        let l = store.l
        let locale = store.language.displayLocale
        let total = fusion.profile.map { p in
            p.ivs.hp + p.ivs.attack + p.ivs.defense + p.ivs.specialAttack + p.ivs.specialDefense + p.ivs.speed
        }
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 6) {
                    WrappingHStack(spacing: 6, lineSpacing: 4) {
                        Badge(l.rarityLabel(fusion.rarity).uppercased(), tint: .rarity(fusion.rarity), size: 10)
                        if fusion.isShiny {
                            Text("✨").font(.system(size: 10)).accessibilityLabel(l.dexShinyLabel)
                        }
                        if store.isFavorite(fusion: fusion.key) {
                            Image(systemName: "heart.fill").font(.system(size: 10)).foregroundStyle(Color.pink)
                                .accessibilityLabel(l.favoriteLabel)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let nature = fusion.nature {
                        Text(nature.name(store.language)).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize()
                    }
                }
                HStack(spacing: 10) {
                    FusionSpriteView(key: fusion.key, size: 60, shiny: fusion.isShiny)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(store.fusionName(fusion.key, language: store.language) ?? "…")
                            .font(.system(size: 13, weight: .semibold)).lineLimit(1)
                        HStack(spacing: 4) {
                            SpriteView(speciesID: fusion.key.head, size: 24, form: fusion.key.headForm, sameScale: true)
                            Image(systemName: "plus").font(.system(size: 8, weight: .bold)).foregroundStyle(.secondary)
                            SpriteView(speciesID: fusion.key.body, size: 24, form: fusion.key.bodyForm, sameScale: true)
                        }
                        if let profile = fusion.profile, let total {
                            Text("Lv. \(profile.level) · IV \(total)/186").font(.system(size: 11)).monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                Text(l.logGraduatedOn(fusion.caughtAt.formatted(.dateTime.day().month().hour().minute().locale(locale)) + " · "
                                      + fusion.caughtAt.formatted(.relative(presentation: .named).locale(locale))))
                    .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2)
            }
            .padding(8)
            .background(Color.secondary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .task(id: fusion.key) { await store.loadFusionNames(fusion.key) }
    }
}
