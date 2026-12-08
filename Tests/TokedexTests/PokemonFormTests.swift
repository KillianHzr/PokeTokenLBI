import XCTest
@testable import Tokedex

private enum FormTestError: Error { case offline }

private func node(_ id: Int, _ children: [EvoNode] = []) -> EvoNode { EvoNode(speciesID: id, children: children) }

/// Burmy (#412) branches into Wormadam (#413, cloaks) and Mothim (#414, single look).
private let burmyLine = EvoLine(baseID: 412, tree: node(412, [node(413), node(414)]), rarity: .common,
                                names: [412: ["en": "Burmy", "fr": "Cheniti"], 413: ["en": "Wormadam"],
                                        414: ["en": "Mothim"]])
private let shayminLine = EvoLine(baseID: 492, tree: node(492), rarity: .legendary,
                                  names: [492: ["en": "Shaymin", "fr": "Shaymin"]])
private let dittoLine = EvoLine(baseID: 132, tree: node(132), rarity: .rare, names: [132: ["en": "Ditto"]])
private let shellosLine = EvoLine(baseID: 422, tree: node(422, [node(423)]), rarity: .common,
                                  names: [422: ["en": "Shellos"], 423: ["en": "Gastrodon"]])

private struct FormTestProvider: PokeProviding {
    func line(baseSpeciesID: Int) async throws -> EvoLine {
        switch baseSpeciesID {
        case 412: return burmyLine
        case 492: return shayminLine
        case 422: return shellosLine
        case PokemonOdds.dittoSpeciesID: return dittoLine
        default: throw FormTestError.offline
        }
    }
    func baseSpeciesIndex() async throws -> [BaseSpecies] { throw FormTestError.offline }
    func baseSpecies(id: Int) async throws -> BaseSpecies? { throw FormTestError.offline }
}

private struct FixedNames: PokemonNameProviding {
    let names: [String: String]
    func names(for resource: PokemonNameResource) async throws -> [String: String] { names }
}

private actor FormNameServer {
    private(set) var urls: [URL] = []
    let response: Data
    init(_ response: Data) { self.response = response }
    func fetch(_ url: URL) async throws -> Data {
        urls.append(url)
        return response
    }
}

@MainActor
final class PokemonFormTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)
    private let sky = PokemonForm("sky"), land = PokemonForm("land")
    private let sandy = PokemonForm("sandy"), plant = PokemonForm("plant")

    private func store(_ state: CompanionState, seed: UInt64 = 7) throws -> CompanionStore {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("forms-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("companion-state.json")
        try JSONEncoder().encode(state).write(to: url)
        let suite = "form-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.set(1.0, forKey: "growthDifficulty")
        defaults.set(1.0, forKey: "shopDifficulty")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let date = now
        return CompanionStore(provider: FormTestProvider(), clock: { date }, fileURL: url,
                              rng: SeededRNG(seed: seed), dittoDisguiseRollingEnabled: false, defaults: defaults, difficulty: 1)
    }

    private func burmy(_ path: [Int], form: PokemonForm?, shiny: Bool = false) -> DexEntry {
        DexEntry(baseID: 412, finalID: path.last!, chainOrder: path, rarity: .common, caughtAt: now,
                 isShiny: shiny, nature: .brave, form: form)
    }

    // MARK: Catalog

    func testCatalogListsDefaultFirstWithinTheHatchableRange() {
        XCTAssertEqual(PokemonForm.catalog.count, 123)
        for (speciesID, entries) in PokemonForm.catalog {
            XCTAssertTrue(PokemonAssets.animatedSpeciesIDs.contains(speciesID))
            XCTAssertGreaterThanOrEqual(entries.count, 2, "#\(speciesID)")
            XCTAssertEqual(Set(entries.map(\.form)).count, entries.count, "#\(speciesID) repeats a form")
            XCTAssertEqual(entries.first?.formID, speciesID, "#\(speciesID) default is the species' own form")
            XCTAssertTrue(entries.dropFirst().allSatisfy { $0.formID > 10000 }, "#\(speciesID)")
        }
        XCTAssertEqual(PokemonForm.forms(speciesID: 493).count, 18)
        XCTAssertEqual(PokemonForm.forms(speciesID: 492), [land, sky])
        XCTAssertFalse(PokemonForm.hasForms(speciesID: 414), "Mothim's cloaks share one sprite")
        XCTAssertFalse(PokemonForm.hasForms(speciesID: 172), "Spiky-eared Pichu has no Gen V animation")
        XCTAssertFalse(PokemonForm.hasForms(speciesID: 592), "Gender differences are not forms")
    }

    func testLinesCarryFormsFromTheirBaseEvenWhenTheBaseLooksTheSame() {
        XCTAssertEqual(PokemonForm.formSpecies(baseID: 412), [412, 413])
        XCTAssertEqual(PokemonForm.lineForms(baseID: 412), [plant, sandy, PokemonForm("trash")])
        XCTAssertEqual(PokemonForm.formSpecies(baseID: 420), [421])
        XCTAssertEqual(PokemonForm.lineForms(baseID: 420), [PokemonForm("overcast"), PokemonForm("sunshine")])
        // Darumaka and Darmanitan name their forms differently: one line form sets both.
        XCTAssertEqual(PokemonForm.lineForms(baseID: 554), [
            PokemonForm("standard"), PokemonForm("zen"), PokemonForm("galar-standard"), PokemonForm("galar-zen")
        ])
        XCTAssertEqual(PokemonForm.lineForms(baseID: 1), [])
        XCTAssertEqual(PokemonForm.resolved(baseID: 420, form: nil), PokemonForm("overcast"))
        XCTAssertNil(PokemonForm.resolved(speciesID: 420, form: PokemonForm("sunshine")), "Cherubi has one look")
    }

    func testFormResolvesPerSpeciesOfTheLine() {
        XCTAssertEqual(PokemonForm.resolved(speciesID: 412, form: sandy), sandy)
        XCTAssertEqual(PokemonForm.resolved(speciesID: 413, form: sandy), sandy)
        XCTAssertNil(PokemonForm.resolved(speciesID: 414, form: sandy))
        XCTAssertEqual(PokemonForm.resolved(speciesID: 492, form: nil), land)
        XCTAssertEqual(PokemonForm.resolved(speciesID: 492, form: PokemonForm("future")), land)
        XCTAssertNil(PokemonForm.resolved(speciesID: 25, form: sky))
    }

    // MARK: Sprites

    func testVarietyFormsUseTheVarietyPNGAndTheFormGIF() {
        let base = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon"
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 492, animated: false, shiny: false, form: sky).absoluteString,
                       "\(base)/10006.png")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 492, animated: false, shiny: true, form: sky).absoluteString,
                       "\(base)/shiny/10006.png")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 492, animated: true, shiny: true, form: sky).absoluteString,
                       "\(base)/other/showdown/shiny/10006.gif")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 412, animated: false, shiny: false, form: sandy).absoluteString,
                       "\(base)/412-sandy.png")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 492, animated: false, shiny: false, form: land).absoluteString,
                       "\(base)/492.png")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 414, animated: true, shiny: false, form: sandy).absoluteString,
                       "\(base)/other/showdown/414.gif")
    }

    /// Gen 1-5 GIFs cached from Black and White are deleted once, so they download again from Showdown; static
    /// PNGs, Gen 6-9 GIFs and items stay, and a GIF cached after the purge is kept.
    func testCachedPixelAnimationsArePurgedOnce() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pixel-gifs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let files = ["6-a.gif", "6-sha.gif", "201-b-a.gif", "649-a.gif", "6-s.png", "650-a.gif", "1025-sha.gif",
                     "item-oval-charm.png", "egg.png"]
        for name in files { FileManager.default.createFile(atPath: dir.appendingPathComponent(name).path, contents: Data([1])) }
        SpriteStore.purgePixelAnimations(in: dir)
        let left = Set(try FileManager.default.contentsOfDirectory(atPath: dir.path)).subtracting([".showdown-animations-v1"])
        XCTAssertEqual(left, ["6-s.png", "650-a.gif", "1025-sha.gif", "item-oval-charm.png", "egg.png"])
        FileManager.default.createFile(atPath: dir.appendingPathComponent("6-a.gif").path, contents: Data([2]))
        SpriteStore.purgePixelAnimations(in: dir)
        XCTAssertTrue(FileManager.default.fileExists(atPath: dir.appendingPathComponent("6-a.gif").path),
                      "the Showdown GIF downloaded after the purge stays")
    }

    func testCacheKeysSeparateFormsAndKeepDefaultKeys() {
        XCTAssertEqual(SpriteStore.cacheKey(speciesID: 492, animated: false, shiny: false, form: sky), "492-sky-s")
        XCTAssertEqual(SpriteStore.cacheKey(speciesID: 492, animated: true, shiny: true, form: sky), "492-sky-sha")
        XCTAssertEqual(SpriteStore.cacheKey(speciesID: 492, animated: false, shiny: false, form: land),
                       SpriteStore.cacheKey(speciesID: 492, animated: false, shiny: false))
        XCTAssertEqual(SpriteStore.cacheKey(speciesID: 413, animated: false, shiny: false, form: sandy), "413-sandy-s")
    }

    /// The 40 Vivillon, Flabébé, Floette, Florges and Furfrou forms took their form id as a variety id, so
    /// their sprites were other Pokémon's: Icy Snow Vivillon was Hoopa Unbound (10086), Yellow Flabébé shared
    /// Alolan Vulpix's 10103. A variety id is never the form id, and no two forms share a sprite file.
    func testEveryFormHasItsOwnSpriteFile() {
        var names: [String: String] = [:]
        for (speciesID, entries) in PokemonForm.catalog {
            for entry in entries {
                if let pokemonID = entry.pokemonID {
                    XCTAssertNotEqual(pokemonID, entry.formID, "#\(speciesID) \(entry.form.rawValue)")
                }
                let name = PokemonForm.staticAssetName(speciesID: speciesID, form: entry.form)
                XCTAssertNil(names[name], "\(name): #\(speciesID) \(entry.form.rawValue) and \(names[name] ?? "")")
                names[name] = "#\(speciesID) \(entry.form.rawValue)"
            }
        }
        let base = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon"
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 666, animated: false, shiny: false,
                                             form: PokemonForm("icy-snow")).absoluteString, "\(base)/666-icy-snow.png")
        XCTAssertEqual(SpriteStore.spriteURL(speciesID: 669, animated: false, shiny: true,
                                             form: PokemonForm("yellow")).absoluteString, "\(base)/shiny/669-yellow.png")
    }

    /// Animations are Showdown's 3D renders for every generation, like Gen 6-9. Showdown drops some forms' hyphens,
    /// and lacks Burmy's cloaks: the loader tries each place, Black and White's pixel GIFs last.
    func testAnimatedSpritesTryEveryPlaceTheFormMayBe() {
        let base = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon"
        func urls(_ id: Int, _ form: String, shiny: Bool = false) -> [String] {
            SpriteStore.spriteURLs(speciesID: id, animated: true, shiny: shiny, form: PokemonForm(form)).map(\.absoluteString)
        }
        XCTAssertEqual(urls(550, "white-striped-female"),
                       ["\(base)/other/showdown/10247.gif",
                        "\(base)/versions/generation-v/black-white/animated/550-white-striped.gif"])
        XCTAssertEqual(urls(412, "sandy"),
                       ["\(base)/other/showdown/412-sandy.gif",
                        "\(base)/versions/generation-v/black-white/animated/412-sandy.gif"])
        XCTAssertEqual(urls(666, "high-plains", shiny: true),
                       ["\(base)/other/showdown/shiny/666-high-plains.gif", "\(base)/other/showdown/shiny/666-highplains.gif"])
        XCTAssertEqual(urls(676, "la-reine").last, "\(base)/other/showdown/676-lareine.gif")
        XCTAssertEqual(urls(669, "yellow"), ["\(base)/other/showdown/669-yellow.gif"])
        XCTAssertEqual(urls(37, "alola"), ["\(base)/other/showdown/10103.gif"])
        XCTAssertEqual(SpriteStore.spriteURLs(speciesID: 25, animated: true, shiny: false).map(\.absoluteString),
                       ["\(base)/other/showdown/25.gif", "\(base)/versions/generation-v/black-white/animated/25.gif"])
    }

    /// Sprites cached while those 40 forms pointed at other Pokémon are deleted once; later ones stay.
    func testMisattributedFormSpritesArePurgedOnce() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("form-purge-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let stale = ["666-icy-snow-s.png", "666-icy-snow-sha.gif", "669-yellow-a.gif", "676-la-reine-shs.png"]
        let kept = ["666-s.png", "666-a.gif", "37-alola-s.png", "10086-s.png", "item-gracidea.png"]
        for name in stale + kept { try Data("x".utf8).write(to: directory.appendingPathComponent(name)) }
        _ = SpriteStore(directory: directory)
        let left = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
        XCTAssertTrue(left.isDisjoint(with: stale), "\(left)")
        XCTAssertTrue(Set(kept).isSubset(of: left), "\(left)")

        try Data("x".utf8).write(to: directory.appendingPathComponent("666-icy-snow-s.png"))
        _ = SpriteStore(directory: directory)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent("666-icy-snow-s.png").path),
                      "a sprite cached after the purge stays")
    }

    /// Opt-in: every catalogued form is its own Pokémon on PokéAPI (`pokemon-form` → `pokemon`), and its sprites
    /// exist there: the PNG always, the GIF unless PokéAPI has none for the form (the loader shows the PNG).
    func testEveryCataloguedSpriteExistsOnPokeAPI() async throws {
        guard ProcessInfo.processInfo.environment["PTB_PARITY"] == "1" else {
            throw XCTSkip("set PTB_PARITY=1 to check PokéAPI sprites for every form")
        }
        // PokéAPI has no GIF for these: Ogerpon and Terapagos in any form, and three single forms.
        let withoutGIF: Set<String> = ["666-icy-snow", "1012-artisan", "1013-masterpiece", "1017", "1017-wellspring",
                                       "1017-hearthflame", "1017-cornerstone", "1024", "1024-terastal", "1024-stellar"]
        func exists(_ url: URL) async throws -> Bool {
            var request = URLRequest(url: url)
            request.httpMethod = "HEAD"
            let (_, response) = try await URLSession.shared.data(for: request)
            return (response as? HTTPURLResponse)?.statusCode == 200
        }
        for (speciesID, entries) in PokemonForm.catalog {
            for entry in entries {
                let label = "#\(speciesID) \(entry.form.rawValue)"
                let formURL = try XCTUnwrap(URL(string: "https://pokeapi.co/api/v2/pokemon-form/\(entry.formID)/"))
                let (data, _) = try await URLSession.shared.data(from: formURL)
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                let pokemon = ((json?["pokemon"] as? [String: Any])?["url"] as? String)?
                    .split(separator: "/").last.flatMap { Int($0) }
                XCTAssertEqual(pokemon, entry.pokemonID ?? speciesID, label)
                for animated in [false, true] {
                    for shiny in [false, true] {
                        var found = false
                        for url in SpriteStore.spriteURLs(speciesID: speciesID, animated: animated, shiny: shiny,
                                                          form: entry.form) where try await exists(url) {
                            found = true
                            break
                        }
                        let asset = PokemonForm.assetName(speciesID: speciesID, form: entry.form)
                        if animated, withoutGIF.contains(asset) { continue }
                        XCTAssertTrue(found, "\(label) animated: \(animated) shiny: \(shiny)")
                    }
                }
            }
        }
    }

    // MARK: Saves

    func testSavesWrittenBeforeGenericFormsKeepTheirUnownLetters() throws {
        let json = """
        {"pendingHatchID":201,"pendingUnownForm":"k","representativeSpeciesID":201,"representativeUnownForm":"q",
         "active":{"baseID":201,"pathIDs":[201],"stageIndex":0,"usedAtStage":0,"rarity":"common","totalForms":1,
                   "unownForm":"z"},
         "dex":[{"baseID":201,"finalID":201,"chainOrder":[201],"rarity":"common","unownForm":"q"}]}
        """
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(json.utf8))
        XCTAssertEqual(state.pendingForm, .k)
        XCTAssertEqual(state.active?.form, .z)
        XCTAssertEqual(state.dex.first?.form, .q)
        XCTAssertEqual(state.representativeForm, .q)

        let reencoded = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        XCTAssertEqual((reencoded["active"] as? [String: Any])?["form"] as? String, "z")
        XCTAssertEqual(reencoded["representativeForm"] as? String, "q")
    }

    func testStoredFormIsNormalizedAgainstTheLine() throws {
        let json = """
        {"active":{"baseID":412,"pathIDs":[412,413],"stageIndex":1,"usedAtStage":0,"rarity":"common",
                   "totalForms":2,"form":"sky"},
         "dex":[{"baseID":1,"finalID":1,"chainOrder":[1],"rarity":"common","form":"sandy"}]}
        """
        let state = try JSONDecoder().decode(CompanionState.self, from: Data(json.utf8))
        XCTAssertEqual(state.active?.form, plant, "A form from another line falls back to the line default")
        XCTAssertNil(state.dex.first?.form, "Lines without forms store none")
    }

    // MARK: Collection

    func testEvolutionKeepsTheCloakAndMothimKeepsItsSingleLook() {
        var state = CompanionState()
        state.active = MonState(baseID: 412, pathIDs: [412, 413], stageIndex: 1, usedAtStage: 0,
                                rarity: .common, totalForms: 2, form: sandy)
        state.dex = [burmy([412, 414], form: sandy)]
        XCTAssertTrue(state.ownsSpecies(413, form: sandy))
        XCTAssertFalse(state.ownsSpecies(413, form: plant))
        XCTAssertTrue(state.ownsSpecies(414))
        XCTAssertEqual(state.collectedForms(speciesID: 412), [sandy])
        XCTAssertEqual(state.collectedForms(speciesID: 413), [sandy])
        XCTAssertEqual(state.collectedForms(speciesID: 414), [])
    }

    func testLineFormCountsOnlyOnceEverySpeciesShowingItIsOwned() {
        var state = CompanionState()
        state.dex = [burmy([412, 414], form: sandy)]
        XCTAssertFalse(state.graduatedLineForms(baseID: 412).contains(sandy), "Sandy Wormadam is still missing")
        state.dex.append(burmy([412, 413], form: sandy))
        XCTAssertEqual(state.graduatedLineForms(baseID: 412), [sandy])
        XCTAssertEqual(state.graduatedLineForms(baseID: 201), [])
    }

    /// The game counts graduated forms only, as the goals do (#82): an Unown Q sent off, or the one being raised, leaves
    /// Q to the roll, the Oval Charm and a new form's bonuses.
    func testAFormSentOffOrBeingRaisedIsStillMissing() {
        let q = PokemonForm("q"), a = PokemonForm("a")
        var state = CompanionState()
        state.dex = [DexEntry(baseID: 201, finalID: 201, chainOrder: [201], rarity: .common, caughtAt: now, form: a),
                     DexEntry(baseID: 201, finalID: 201, chainOrder: [201], rarity: .common, caughtAt: now,
                              releasedAt: now, form: q)]
        state.active = MonState(baseID: 201, pathIDs: [201], stageIndex: 0, usedAtStage: 0, rarity: .common,
                                totalForms: 1, form: PokemonForm("b"))
        XCTAssertEqual(state.graduatedLineForms(baseID: 201), [a])
        XCTAssertTrue(state.lineMissesForms(baseID: 201))
        XCTAssertEqual(state.collectedForms(speciesID: 201), [a, q, PokemonForm("b")], "the Pokédex still shows them")
    }

    func testDetailListsOwnedFormsAndMainDexKeepsOneCell() throws {
        var state = CompanionState()
        state.dex = [burmy([412, 413], form: sandy), burmy([412, 413], form: plant, shiny: true),
                     burmy([412, 414], form: PokemonForm("trash"))]
        let s = try store(state)
        XCTAssertEqual(s.dexSpecies.map(\.id), [412, 413, 414])
        XCTAssertEqual(s.formSpecies(speciesID: 413).map(\.form), [plant, sandy])
        XCTAssertEqual(s.formSpecies(speciesID: 413).map(\.isShiny), [true, false])
        XCTAssertEqual(s.formSpecies(speciesID: 412).map(\.form), [plant, sandy, PokemonForm("trash")])
        XCTAssertTrue(s.formSpecies(speciesID: 414).isEmpty)

        XCTAssertTrue(s.setRepresentativeSpeciesID(413, form: sandy))
        XCTAssertEqual(s.representativeSubject.form, sandy)
        XCTAssertFalse(s.setRepresentativeSpeciesID(413, form: PokemonForm("trash")), "Trash Wormadam is not owned")
        XCTAssertEqual(s.representativeDexSpecies?.form, sandy)
    }

    // MARK: Hatch

    func testHatchUsesThePreparedFormOfAnyLine() async throws {
        var state = CompanionState()
        state.pendingHatchID = 492
        state.pendingForm = sky
        state.eggUsage = PokemonBalance.eggHatchThreshold
        let s = try store(state)
        await s.hatchIfNeeded()
        XCTAssertEqual(s.state.active?.baseID, 492)
        XCTAssertEqual(s.state.active?.form, sky)
        XCTAssertEqual(s.currentForm, sky)
        XCTAssertNil(s.state.pendingForm)
    }

    func testEvolutionNamesTheFormLikeHatchAndGraduation() async throws {
        let east = PokemonForm("east")
        var state = CompanionState()
        state.language = .en
        state.pendingHatchID = 422
        state.pendingForm = east
        state.eggUsage = PokemonBalance.eggHatchThreshold
        let s = try store(state)
        await s.hatchIfNeeded()
        s.applyUsage(PokemonBalance.phaseThreshold(rarity: .common, totalForms: 2, stageIndex: 0))
        XCTAssertEqual(s.state.active?.currentID, 423)
        XCTAssertEqual(s.justEvolvedTo,
                       PokemonForm.displayName("Gastrodon", speciesID: 423, form: east, language: .en))
        XCTAssertNotEqual(s.justEvolvedTo, "Gastrodon", "East Sea Gastrodon must not read as the default West Sea")
    }

    func testHatchWithoutPreparationRollsAmongTheLineForms() async throws {
        var seen = Set<PokemonForm>()
        for seed in UInt64(1)...24 {
            let s = try store(CompanionState(), seed: seed)
            await s.hatch(baseID: 412)
            let form = try XCTUnwrap(s.state.active?.form)
            XCTAssertTrue(PokemonForm.lineForms(baseID: 412).contains(form))
            seen.insert(form)
        }
        XCTAssertEqual(seen, Set(PokemonForm.lineForms(baseID: 412)))
    }

    func testRevealedDittoDropsTheDisguiseForm() async throws {
        let json = """
        {"installBaselineSet":true,"usedSinceInstall":1000000000,"lastDate":"d1","dex":[],"collectedFinals":[],
         "active":{"baseID":412,"pathIDs":[412],"stageIndex":0,"usedAtStage":900000000,"rarity":"common",
                   "totalForms":2,"form":"sandy","dittoDisguise":412,"dittoRevealed":false}}
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("form-ditto-\(UUID().uuidString).json")
        try Data(json.utf8).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let suite = "form-ditto-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.set(1.0, forKey: "growthDifficulty")
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let date = now
        let s = CompanionStore(provider: FormTestProvider(), clock: { date }, fileURL: url, rng: SeededRNG(seed: 7),
                               defaults: defaults, difficulty: 1)
        XCTAssertEqual(s.currentForm, sandy)
        s.update(todayTokensByProvider: ["test": 0], todayDate: "d1", monthTotal: 0, burnTier: .idle,
                 limitWarning: false, hasUsageData: true)
        for _ in 0..<200 where !(s.state.active?.dittoRevealed ?? false) { await Task.yield() }
        XCTAssertEqual(s.state.active?.baseID, PokemonOdds.dittoSpeciesID)
        XCTAssertNil(s.state.active?.form)
        XCTAssertNil(s.currentForm)
    }

    // MARK: Names

    func testFormNamesComeFromFormNamesOfPokemonForm() async throws {
        let body = try JSONSerialization.data(withJSONObject: [
            "names": [["name": "Shaymin Céleste", "language": ["name": "fr"]]],
            "form_names": [["name": "Forme Céleste", "language": ["name": "fr"]],
                           ["name": "Sky Forme", "language": ["name": "en"]]],
        ])
        let server = FormNameServer(body)
        let client = PokemonNameClient(directory: nil, fetch: { try await server.fetch($0) })
        let resource = try XCTUnwrap(PokemonForm.nameResource(speciesID: 492, form: sky))
        let names = try await client.names(for: resource)
        XCTAssertEqual(names, ["fr": "Forme Céleste", "en": "Sky Forme"])
        let urls = await server.urls
        XCTAssertEqual(urls.map(\.absoluteString), ["https://pokeapi.co/api/v2/pokemon-form/10064/"])
        XCTAssertNil(PokemonForm.nameResource(speciesID: 201, form: .b), "Unown shows its letter")
        XCTAssertNil(PokemonForm.nameResource(speciesID: 25, form: nil))
        XCTAssertEqual(PokemonForm.nameResources(speciesID: 492).map(\.name), ["492", "10064"])
        XCTAssertEqual(PokemonForm.nameResources(speciesID: 201), [])
        XCTAssertEqual(PokemonForm.nameResources(speciesID: 479).map(\.name),
                       ["10058", "10059", "10060", "10061", "10062"], "Rotom's usual look has no official name")
    }

    func testUnnamedUsualLooksUseLocalizedNormalForm() {
        let names = PokemonNameDisplayStore()
        for id in [351, 479, 646, 649] {
            XCTAssertEqual(PokemonForm.label(speciesID: id, form: nil, language: .fr, names: names), "Forme Normale")
        }
        XCTAssertEqual(PokemonForm.label(speciesID: 479, form: PokemonForm("normal"), language: .de, names: names),
                       "Normalform")
        XCTAssertEqual(PokemonForm.label(speciesID: 479, form: PokemonForm("heat"), language: .fr, names: names),
                       "Heat", "Named forms keep the PokéAPI name")
        XCTAssertEqual(PokemonForm.displayName("Motisma", speciesID: 479, form: nil, language: .fr), "Motisma")
    }

    func testDisplayNameShowsOnlyNonDefaultFormsExceptUnown() async {
        let names = PokemonNameDisplayStore()
        let skyName = PokemonForm.nameResource(speciesID: 492, form: sky)!
        XCTAssertEqual(PokemonForm.label(speciesID: 492, form: sky, language: .fr, names: names), "Sky",
                       "Identifier until PokéAPI answers")
        _ = await names.load(skyName, provider: FixedNames(names: ["fr": "Forme Céleste", "en": "Sky Forme"]))
        XCTAssertEqual(PokemonForm.label(speciesID: 492, form: sky, language: .fr, names: names), "Forme Céleste")
        XCTAssertEqual(PokemonForm.label(speciesID: 201, form: .question, language: .fr, names: names), "?")
        XCTAssertNil(PokemonForm.label(speciesID: 25, form: sky, language: .fr, names: names))

        XCTAssertEqual(PokemonForm.displayName("Shaymin", speciesID: 492, form: sky, label: "Forme Céleste"),
                       "Shaymin [Forme Céleste]")
        XCTAssertEqual(PokemonForm.displayName("Shaymin", speciesID: 492, form: land, label: "Forme Terrestre"),
                       "Shaymin")
        XCTAssertEqual(PokemonForm.displayName("Zarbi", speciesID: 201, form: .a, label: nil), "Zarbi [A]")
        XCTAssertEqual(PokemonForm.displayName("Pikachu", speciesID: 25, form: sky, label: "Sky"), "Pikachu")
    }

    /// Long names take four columns and two lines: "Motif Continental" was cut in six (Vivillon's 20 patterns).
    func testFormPickerKeepsSevenColumnsForUnownAndWidensNamedForms() {
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 28, longestLabel: 1), 7)
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 18, longestLabel: 8), 6)
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 20, longestLabel: 17), 4)
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 63, longestLabel: 24), 4)
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 6, longestLabel: 6), 4)
        XCTAssertEqual(PokemonDetailView.formPickerColumns(formCount: 2, longestLabel: 20), 2)
    }
}
