<p align="center">
  <img src="assets/readme/banner.webp" width="100%" alt="Tokedex. Your AI coding tokens, hatched into Pokémon. A precise token tracker underneath. A terminal fixes a test while its token counter climbs; the tokens fly into a red pixel egg, which fills its ring, cracks and hatches into a black silhouette with a question mark.">
</p>

<p align="center">
  A menu bar app for macOS 14 and later. It reads the logs your coding tools already write,<br>
  counts and prices every token, and spends them on a Pokémon that grows while you work.
</p>

<p align="center">
  <a href="https://github.com/KillianHzr/Tokedex/releases/latest/download/Tokedex.zip"><img src="assets/readme/download.png" width="268" alt="Download Tokedex for macOS"></a><br>
  <sub>macOS 14 or later, Apple silicon and Intel. <a href="#download">Opening it the first time</a> · <a href="#homebrew">Homebrew</a></sub>
</p>

<p align="center">
  <a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-14%2B-0969da" alt="macOS 14+"></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-6-f05138" alt="Swift 6"></a>
  <a href="#homebrew"><img src="https://img.shields.io/badge/Homebrew-cask-8957e5" alt="Homebrew cask"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-3fb950" alt="MIT license"></a>
</p>

<p align="center"><b>English</b> · <a href="README.ko.md">한국어</a> · <a href="README.ja.md">日本語</a></p>

<h2><img src="assets/readme/h-how.png" height="40" alt="How it works"></h2>

<p><img src="assets/readme/how.webp" width="100%" alt="1, you code: a terminal fixes a login test. 2, Tokedex counts: its Home page, today's tokens climbing while the Dragonair raised evolves into Dragonite. 3, your Pokémon grows: an egg fills with tokens and hatches."></p>

There is nothing to set up. Tokedex reads the local logs of Claude Code, Codex, Gemini CLI, Antigravity, OpenCode,
Hermes Agent, Cursor, Grok CLI, Copilot CLI, Kiro CLI, Pi Agent, omp, omo, Aside, Kimi Code and Devin CLI, and your
tokens do the rest.

<details>
<summary><b>A Pokémon's life</b>, in numbers</summary>
<br>

1. **Hatch.** Any Gen 1 to 9 line from [PokéAPI](https://pokeapi.co/) (541 possible starts), weighted by its capture
   rate: commons hatch often, a legendary is about a 1-in-220 event. Each hatch rolls one of 25 natures and its form,
   and once in a rare while comes out **shiny**.
2. **Evolve.** It grows through its real evolution tree, branches included. Home shows the time to the next stage at
   your pace.
3. **Graduate.** Its final form goes to your Pokédex for good (about 7 hours for a common at 250M tokens a day, 2.4 days
   for a legendary), and a new egg arrives.

</details>

<h2><img src="assets/readme/h-tracker.png" height="40" alt="Every token, counted"></h2>

<p align="center"><img src="assets/readme/tracker.webp" width="60%" alt="Home scrolled to the official limits: the 5-hour session of the main Claude account fills, then the second account's tab opens and fills too. Beside it, the Stats page breaking the month down by kind of token and by tool."></p>

- **Today, this week, this month**, priced, the moment you open it. A tab per tool, tokens by kind and by model.
- **Official limits** of Claude Code, Codex, Antigravity, Cursor, OpenCode Go and Grok: each window, its reset, a pace
  marker. Several Claude accounts each get their tab, and a claude.ai session key each keeps them fresh without the
  Keychain.
- **Stats**: the recap of a week, a month or a year, where the tokens went, what the cache saved, your records.

<details>
<summary><b>Supported tools</b>: what each one gives</summary>
<br>

| Tool | Tracked | Official limits |
|---|---|---|
| **Claude Code** | today · 5h block · week · month | ✅ 5h / weekly, per account |
| **Codex** | today · week · month | ✅ 5h / weekly |
| **Gemini CLI** | today · week · month | no |
| **Antigravity** | today · 5h block · week · month | ✅ 5h / weekly, per model group |
| **OpenCode** | today · 5h block · week · month | ✅ 5h / weekly / monthly (OpenCode Go) |
| **Hermes Agent** | today · 5h block · week · month | no |
| **Cursor** | today · 5h block · week · month | ✅ monthly included usage |
| **Grok Build CLI** | today · 5h block · week · month | ✅ credit allowance (weekly) |
| **Copilot CLI** | today · 5h block · week · month | no |
| **Kiro CLI** | today · 5h block · week · month | no (estimated tokens) |
| **Pi Agent** | today · 5h block · week · month | no |
| **omp** (oh-my-pi) | today · 5h block · week · month | no |
| **omo** (senpi) | today · 5h block · week · month | no |
| **Aside** | today · 5h block · week · month | no |
| **Kimi Code** | today · 5h block · week · month | no |
| **Devin CLI** | today · 5h block · week · month | no |

Grok support reads Grok Build CLI's local session logs; Grok Bot cloud usage and subscription limits are not
integrated. Logs kept outside the built-in paths can be added per tool in **Settings → Advanced → Additional scan
folders**. Adding a tool is one provider to implement and register (see [CONTRIBUTING.md](CONTRIBUTING.md)).

</details>

<h2><img src="assets/readme/h-pokedex.png" height="40" alt="A Pokédex to fill"></h2>

<p align="center"><img src="assets/readme/pokedex.webp" width="69%" alt="The Pokédex region by region: Kanto's first rows go from black silhouettes to color as each line graduates. Beside it, the card of the Pokémon raised as Dragonair evolves into Dragonite."></p>

All 1,025 species, region by region; the ones you lack stay black silhouettes until one of yours graduates. Every
Pokémon has its page (nature, IVs, stats, moves, a raising record with its tokens by tool and model), and there is more
than one look to collect: regional forms, Pikachu's fifteen costumes, the 217 costumed Pokémon of Pokémon GO (a lot
each month, a Costume Egg every 300M tokens), and the Mega, Primal and Gigantamax forms won in the dungeons.

<h2><img src="assets/readme/h-shop.png" height="40" alt="Your tokens are currency"></h2>

<p align="center"><img src="assets/readme/shop.webp" width="87%" alt="The Shop with 2.55B spendable tokens and Prof. Oak's advice, the Bag with Rare Candy and eggs, and the Achievements with the evolution stones."></p>

Your plan pays **Rare Candy** as your 5-hour and weekly limits fill, at the same pace on every plan; tools without
limits pay one every 65M tokens. Every token you used buys eggs (with their odds shown), candies, Mints, the Shiny Charm
or balls for the dungeons. A travelling merchant buys back one kind of item each day, and Prof. Oak says what to do
next. **Achievements** turn the Pokédex into rewards: ten evolution stones, eighteen gym badges with a region per
generation, nearly forty legendary artifacts, form sets, fifteen Fossil Eggs to dig up, a Legendary Egg for each region
completed, and medals.

<details>
<summary><b>Every collector item</b>: stones, artifacts, forms and badges</summary>
<br>

Each collector item stays **locked** until you register the Pokémon it asks for in your Pokédex: graduated or released Pokémon count, and so do the stages your current Pokémon has reached. Every collector item is then claimed for free from the **Achievements** in the **Trainer** tab, which counts the rewards ready to claim. There, a locked card shows the Pokémon it needs, greyed out until registered; once claimed, the card keeps the goal as a small reminder.

### Evolution Stones

Claiming a stone's achievement puts **5** of that stone in the Bag, under the eggs: the Bag is sorted like the Shop (eggs, the Legendary Egg under the Rare one, then the stones; what the Pokémon raised uses; the dungeons' items). Using one sends off your current companion right away (it stays in the Pokédex as released) for a fresh egg guaranteed to hatch a Pokémon of the stone's type, so a stone waits until there is a companion to send off. A line you already completed, as far as that type goes, comes a quarter as often from a stone's egg (half as often from a plain egg), and no egg hatches the line you just hatched again. Each stone achievement is claimed once, and stones are not sold in the Shop.

| Stone | Sprite | Egg type | Unlocks with |
| :--- | :---: | :---: | :--- |
| **Leaf Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/leaf-stone.png" width="28" height="28" alt="Leaf Stone"> | Grass | Venusaur, Charizard, Blastoise |
| **Fire Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fire-stone.png" width="28" height="28" alt="Fire Stone"> | Fire | Meganium, Typhlosion, Feraligatr |
| **Water Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/water-stone.png" width="28" height="28" alt="Water Stone"> | Water | Sceptile, Blaziken, Swampert |
| **Thunder Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/thunder-stone.png" width="28" height="28" alt="Thunder Stone"> | Electric | Torterra, Infernape, Empoleon |
| **Sun Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-stone.png" width="28" height="28" alt="Sun Stone"> | Psychic | Serperior, Emboar, Samurott |
| **Moon Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/moon-stone.png" width="28" height="28" alt="Moon Stone"> | Fairy | Chesnaught, Delphox, Greninja |
| **Dusk Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dusk-stone.png" width="28" height="28" alt="Dusk Stone"> | Dark | Decidueye, Incineroar, Primarina |
| **Ice Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/ice-stone.png" width="28" height="28" alt="Ice Stone"> | Ice | Rillaboom, Cinderace, Inteleon |
| **Dawn Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dawn-stone.png" width="28" height="28" alt="Dawn Stone"> | Fighting | Meowscarada, Skeledirge, Quaquaval |
| **Shiny Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shiny-stone.png" width="28" height="28" alt="Shiny Stone"> | Dragon | Dragonite, Salamence, Rayquaza |

The first nine stones follow the generations in order: each one asks for a region's final starter trio, from Kanto to Paldea.

### Legendary Artifacts

Claimed once from the **Achievements** (in the **Trainer** tab), active for as long as they sit in the Bag.

| Artifact | Sprite | Unlocks with | Effect |
| :--- | :---: | :--- | :--- |
| **Azure Flute** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/azure-flute.png" width="28" height="28" alt="Azure Flute"> | The same legendary Pokémon graduated twice | Legendary Pokémon hatch 2× as often |
| **Silver Wing** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/silver-wing.png" width="28" height="28" alt="Silver Wing"> | Articuno, Zapdos, Moltres | Halves the tokens an egg needs to hatch |
| **Old Sea Map** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-sea-map.png" width="28" height="28" alt="Old Sea Map"> | Mewtwo, Mew | +20% growth from token usage |
| **Clear Bell** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/clear-bell.png" width="28" height="28" alt="Clear Bell"> | Raikou, Entei, Suicune | Rare-tier Pokémon grow 25% faster |
| **Rainbow Wing** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rainbow-wing.png" width="28" height="28" alt="Rainbow Wing"> | Lugia, Ho-Oh | 25% off every shop purchase |
| **Magma Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/magma-stone.png" width="28" height="28" alt="Magma Stone"> | Regirock, Regice, Registeel **or** Regieleki, Regidrago **or** any 4 fossil Pokémon¹ **or** Heatran and Groudon | Lines you already graduated need 25% less growth |
| **Soul Dew** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/soul-dew.png" width="28" height="28" alt="Soul Dew"> | Latias, Latios | Rare Candy gives 50% more EXP |
| **Jade Orb** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/jade-orb.png" width="28" height="28" alt="Jade Orb"> | Kyogre, Groudon, Rayquaza | An extra 20% off eggs |
| **Gracidea** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/gracidea.png" width="28" height="28" alt="Gracidea"> | Uxie, Mesprit, Azelf | A Pokémon that will evolve grows 25% faster at its first stage |
| **Griseous Orb** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/griseous-orb.png" width="28" height="28" alt="Griseous Orb"> | Dialga, Palkia, Giratina | Ghost- and Dragon-type Pokémon grow 30% faster |
| **Liberty Pass** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/liberty-pass.png" width="28" height="28" alt="Liberty Pass"> | Any 3 of Cobalion, Terrakion, Virizion, Keldeo | Lines you never graduated need 25% less growth |
| **Reveal Glass** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reveal-glass.png" width="28" height="28" alt="Reveal Glass"> | Any 3 of Tornadus, Thundurus, Landorus, Enamorus | Doubles the shiny odds (stacks with the Shiny Charm) |
| **DNA Splicers** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dna-splicers.png" width="28" height="28" alt="DNA Splicers"> | Reshiram, Zekrom, Kyurem | +50% growth from token usage |
| **Zygarde Cube** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/zygarde-cube.png" width="28" height="28" alt="Zygarde Cube"> | Xerneas, Yveltal, Zygarde | +1% growth from token usage per 25 species in your Pokédex (up to +40%) |
| **Prison Bottle** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/prison-bottle.png" width="28" height="28" alt="Prison Bottle"> | Diancie, Hoopa, Volcanion | A Pokémon that hatched in a form new to your Pokédex grows 50% faster |
| **Sparkling Stone** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sparkling-stone.png" width="28" height="28" alt="Sparkling Stone"> | Tapu Koko, Tapu Lele, Tapu Bulu, Tapu Fini | Fairy-type Pokémon grow 30% faster |
| **Sun Flute** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-flute.png" width="28" height="28" alt="Sun Flute"> | Solgaleo, Lunala, Necrozma | A Pokémon at its final stage grows 25% faster |
| **Beast Ball** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/beast-ball.png" width="28" height="28" alt="Beast Ball"> | Any 4 Ultra Beasts² | Ultra Beasts grow 50% faster |
| **Rusted Sword** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rusted-sword.png" width="28" height="28" alt="Rusted Sword"> | Zacian, Zamazenta, Eternatus | Legendary Pokémon grow 25% faster |
| **Reins of Unity** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reins-of-unity.png" width="28" height="28" alt="Reins of Unity"> | Glastrier, Spectrier, Calyrex | +1 Rare Candy for every Pokémon that graduates |
| **Booster Energy** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/booster-energy.png" width="28" height="28" alt="Booster Energy"> | Any 4 Paradox Pokémon³ | Paradox Pokémon grow 50% faster |
| **Teal Mask** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/teal-mask.png" width="28" height="28" alt="Teal Mask"> | Any 4 of Ogerpon, Okidogi, Munkidori, Fezandipiti, Pecharunt | Grass-, Water-, Fire- and Rock-type Pokémon grow 20% faster |
| **Tera Orb** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/tera-orb.png" width="28" height="28" alt="Tera Orb"> | Koraidon, Miraidon, Terapagos | Eggs from an evolution stone hatch twice as fast |
| **Relic Statue** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-statue.png" width="28" height="28" alt="Relic Statue"> | Regirock, Regice, Registeel, Regigigas, Regieleki, Regidrago | A Pokémon that does not evolve grows 25% faster |
| **Lunar Wing** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/lunar-wing.png" width="28" height="28" alt="Lunar Wing"> | Cresselia, Darkrai | Psychic- and Dark-type Pokémon grow 30% faster |
| **Meteorite** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/meteorite.png" width="28" height="28" alt="Meteorite"> | Jirachi, Deoxys | Each token limit you max out gives one more Rare Candy |
| **Oak's Letter** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oaks-letter.png" width="28" height="28" alt="Oak's Letter"> | Celebi, Shaymin | The starters of every region grow 25% faster, at every stage |
| **Sea Incense** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sea-incense.png" width="28" height="28" alt="Sea Incense"> | Manaphy (Phione evolves into it) and Kyogre | Eggs of a guaranteed rarity, from the Shop or the Legend Plate, hatch twice as fast |
| **Shock Drive** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shock-drive.png" width="28" height="28" alt="Shock Drive"> | Victini, Meloetta, Genesect | Each Rare Candy you use has 1 chance in 4 to stay in your Bag |
| **Z-Ring** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/z-ring.png" width="28" height="28" alt="Z-Ring"> | Any 4 of Silvally, Magearna, Marshadow, Zeraora, Melmetal | Steel- and Electric-type Pokémon grow 30% faster |
| **Scroll of Darkness** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/scroll-of-darkness.png" width="28" height="28" alt="Scroll of Darkness"> | Urshifu, Zarude | Fighting-type Pokémon grow 30% faster |
| **Relic Vase** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-vase.png" width="28" height="28" alt="Relic Vase"> | Wo-Chien, Chien-Pao, Ting-Lu, Chi-Yu | A Pokémon at its middle stage grows 25% faster |
| **Explorer Kit** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/explorer-kit.png" width="28" height="28" alt="Explorer Kit"> | Steelix, Tyranitar, Garchomp, Sableye, Orthworm, Heatran | Every 5 Pokémon you graduate dig up a treasure, shown first in the news: a Rare Candy (85%), an Uncommon Egg (12%), a Rare Egg (3%) or, very rarely, a Legendary Egg |
| **Old Amber** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-amber.png" width="28" height="28" alt="Old Amber"> | All 15 fossil Pokémon¹ | A Pokémon you send off for an egg passes half the EXP of its stage to the one that hatches, short of its first evolution |
| **Legend Plate** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/legend-plate.png" width="28" height="28" alt="Legend Plate"> | Arceus | A Rare Egg and an Uncommon Egg in your Bag: send off your Pokémon for an egg of that rarity or better, as in the Shop |
| **Type: Null Egg** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/mystery-egg.png" width="28" height="28" alt="Type: Null Egg"> | All 17 of Silvally's Memories⁴ | Send off your Pokémon for an egg that hatches a Type: Null |
| **Light Ball** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/light-ball.png" width="28" height="28" alt="Light Ball"> | All 15 of Pikachu's costumes | 2 Rare Eggs and 5 Rare Candies in your Bag |
| **Oval Charm** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oval-charm.png" width="28" height="28" alt="Oval Charm"> | Every species (1,025) | Eggs only hatch Pokémon with a form you are missing, in a form you don't have, while some are left |
| **Glimmering Charm** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/glimmering-charm.png" width="28" height="28" alt="Glimmering Charm"> | Every form (1,350) | Every Pokémon that hatches is shiny |

Only the Azure Flute and the Oval Charm change which Pokémon hatch, and the Oval Charm only once every species is in your Pokédex; Tauros's and Necrozma's rewards only lower the lines you already have whole. Every other artifact is a pure bonus that never lowers another Pokémon's chances.

¹ Omastar, Kabutops, Aerodactyl, Cradily, Armaldo, Rampardos, Bastiodon, Carracosta, Archeops, Tyrantrum, Aurorus, Dracozolt, Arctozolt, Dracovish, Arctovish.
² Nihilego, Buzzwole, Pheromosa, Xurkitree, Celesteela, Kartana, Guzzlord, Poipole, Naganadel, Stakataka, Blacephalon.
³ Great Tusk, Scream Tail, Brute Bonnet, Flutter Mane, Slither Wing, Sandy Shocks, Iron Treads, Iron Bundle, Iron Hands, Iron Jugulis, Iron Moth, Iron Thorns, Roaring Moon, Iron Valiant, Walking Wake, Iron Leaves, Gouging Fire, Raging Bolt, Iron Boulder, Iron Crown.
⁴ Silvally hatches as Type: Null and evolves in its Normal form. Each legendary or mythical Pokémon in your Pokédex, released ones included, gives the Memory of its form's types (Moltres: Fire and Flying; Galarian Moltres: Dark and Flying); the only Bug one is Genesect. Once Silvally is in your Pokédex, each Memory unlocks its form, shown under each form in its Pokédex page, and all 17 earn the Type: Null Egg.

**Excavation** (Stones tab): every 4 Rock-type species graduated (74 are Rock in their usual form, a few more through a form) dig up a Fossil Egg, 15 in all, one per fossil line. A Fossil Egg hatches a fossil line you haven't graduated yet, at random; a fossil line you had graduated before the digs counts as dug and opened, out of the 15. A Pokémon from a Fossil Egg sent off before it graduates gives its egg back. A fossil line hatches from Fossil Eggs only until you graduate it (your first Pokémon's line also comes back from the Friendship Egg); then it joins every egg like any species, so you can get it again, shiny or with another nature.

**Forms** (a tab of its own in Achievements): every form of one species graduated.

| Achievement | Item | Goal | Reward |
|---|---|---|---|
| **Rotom Catalog** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rotom-catalog.png" width="28" height="28" alt="Rotom Catalog"> | Rotom's 6 forms | While owned, each Pokémon hatched in a form its line never had gives a Rare Candy |
| **Comet Shard** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/comet-shard.png" width="28" height="28" alt="Comet Shard"> | Minior's 7 cores | 5 Rare Candies |
| **Red Nectar** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/red-nectar.png" width="28" height="28" alt="Red Nectar"> | Oricorio's 4 styles | 3 Rare Candies |
| **Smooth Rock** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/smooth-rock.png" width="28" height="28" alt="Smooth Rock"> | Castform's 4 forms | 3 Rare Candies |
| **Sawsbuck's Four Seasons** |  | Sawsbuck's 4 seasons | An Uncommon Egg |
| **Fairy Feather** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fairy-feather.png" width="28" height="28" alt="Fairy Feather"> | Florges's 5 colors | An Uncommon Egg |
| **Furfrou's Ten Trims** |  | Furfrou's 10 trims | A Rare Egg |
| **Vivillon's Twenty Patterns** |  | Vivillon's 20 patterns | 2 Rare Eggs |
| **Whipped Dream** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/whipped-dream.png" width="28" height="28" alt="Whipped Dream"> | Alcremie's 63 forms | 2 Rare Eggs and 5 Rare Candies |
| **Unown's Alphabet** |  | Unown's 28 letters | 2 Rare Eggs |
| **Tauros's Four Breeds** |  | Tauros's 4 breeds (Kanto's and Paldea's three) | While owned, a line you have whole hatches a third as often instead of half (a fifth with Necrozma's) |
| **Necrozma's Four Forms** |  | Necrozma's 4 forms | While owned, a line you have whole hatches a quarter as often instead of half (a fifth with Tauros's) |
| **Kyurem's Three Forms** |  | Kyurem's 3 forms | A Rare Egg and 5 Rare Candies |
| **Deoxys's Four Forms** |  | Deoxys's 4 forms | A Rare Egg and 5 Rare Candies |
| **Genesect's Five Forms** |  | Genesect's 5 drives | A Rare Egg and 5 Rare Candies |
| **Ogerpon's Four Forms** |  | Ogerpon's 4 masks | A Rare Egg and 5 Rare Candies |
| **Calyrex's Three Forms** |  | Calyrex alone and on its 2 steeds | A Rare Egg and 5 Rare Candies |
| **Zygarde's Three Forms** |  | Zygarde's 3 forms | A Rare Egg and 5 Rare Candies |
| **Terapagos's Three Forms** |  | Terapagos's 3 forms | A Rare Egg and 5 Rare Candies |
| **Darmanitan's Four Forms** |  | Darmanitan's 4 forms | An Uncommon Egg |
| **Gourgeist's Four Forms** |  | Gourgeist's 4 sizes | An Uncommon Egg |
| **Squawkabilly's Four Forms** |  | Squawkabilly's 4 plumages | An Uncommon Egg |
| **Wormadam's Three Forms** |  | Wormadam's 3 cloaks | 3 Rare Candies |
| **Lycanroc's Three Forms** |  | Lycanroc's 3 forms | 3 Rare Candies |
| **Cramorant's Three Forms** |  | Cramorant's 3 forms | 3 Rare Candies |
| **Tatsugiri's Three Forms** |  | Tatsugiri's 3 forms | 3 Rare Candies |

### Gym Badges

Every badge has a **region per generation**: register every Pokémon of its type from that region to complete it, then claim it from the **Achievements** in the **Trainer** tab (each badge card shows its nine regions: claimed, ready or in progress). Each claimed region makes the Pokémon weak to the badge's type grow 2.5% faster, so a badge with all nine regions gives 22.5%; Dark has no Kanto Pokémon, so its badge has eight regions (20%). Bonuses stack when a Pokémon is weak to several badges. Badges claimed before regions existed count as their Kanto region (Johto for Dark). Each badge also gives Arceus the Plate of its type: Arceus hatches in its Normal form, and once it is in your Pokédex every badge with a claimed region unlocks the matching form (Fire Arceus with the Volcano Badge), shown under each form in its Pokédex page.

| Badge | Sprite | Type | Pokémon per region | Boosts Pokémon weak to it |
| :--- | :---: | :---: | :--- | :--- |
| **Boulder Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/1.png" width="28" height="28" alt="Boulder Badge"> | Rock | Kanto 11 · Johto 7 · Hoenn 12 · Sinnoh 7 · Unova 10 · Kalos 8 · Alola 5 · Galar 6 · Paldea 8 | Fire, Ice, Flying, Bug |
| **Cascade Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/2.png" width="28" height="28" alt="Cascade Badge"> | Water | Kanto 32 · Johto 18 · Hoenn 28 · Sinnoh 14 · Unova 17 · Kalos 9 · Alola 13 · Galar 11 · Paldea 12 | Fire, Ground, Rock |
| **Thunder Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/3.png" width="28" height="28" alt="Thunder Badge"> | Electric | Kanto 9 · Johto 8 · Hoenn 4 · Sinnoh 7 · Unova 11 · Kalos 3 · Alola 6 · Galar 9 · Paldea 12 | Water, Flying |
| **Rainbow Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/4.png" width="28" height="28" alt="Rainbow Badge"> | Grass | Kanto 14 · Johto 10 · Hoenn 17 · Sinnoh 14 · Unova 20 · Kalos 9 · Alola 13 · Galar 10 · Paldea 20 | Water, Ground, Rock |
| **Soul Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/5.png" width="28" height="28" alt="Soul Badge"> | Poison | Kanto 33 · Johto 4 · Hoenn 5 · Sinnoh 8 · Unova 7 · Kalos 2 · Alola 7 · Galar 5 · Paldea 12 | Grass, Fairy |
| **Marsh Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/6.png" width="28" height="28" alt="Marsh Badge"> | Psychic | Kanto 14 · Johto 10 · Hoenn 20 · Sinnoh 9 · Unova 15 · Kalos 6 · Alola 8 · Galar 9 · Paldea 11 | Fighting, Poison |
| **Volcano Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/7.png" width="28" height="28" alt="Volcano Badge"> | Fire | Kanto 12 · Johto 10 · Hoenn 6 · Sinnoh 5 · Unova 15 · Kalos 8 · Alola 8 · Galar 7 · Paldea 10 | Grass, Ice, Bug, Steel |
| **Earth Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/8.png" width="28" height="28" alt="Earth Badge"> | Ground | Kanto 14 · Johto 10 · Hoenn 13 · Sinnoh 10 · Unova 11 · Kalos 2 · Alola 4 · Galar 4 · Paldea 7 | Fire, Electric, Poison, Rock, Steel |
| **Zephyr Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/9.png" width="28" height="28" alt="Zephyr Badge"> | Flying | Kanto 19 · Johto 19 · Hoenn 12 · Sinnoh 14 · Unova 18 · Kalos 8 · Alola 8 · Galar 5 · Paldea 6 | Grass, Fighting, Bug |
| **Hive Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/10.png" width="28" height="28" alt="Hive Badge"> | Bug | Kanto 12 · Johto 10 · Hoenn 14 · Sinnoh 9 · Unova 18 · Kalos 3 · Alola 11 · Galar 8 · Paldea 7 | Grass, Psychic, Dark |
| **Plain Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/11.png" width="28" height="28" alt="Plain Badge"> | Normal | Kanto 22 · Johto 15 · Hoenn 18 · Sinnoh 17 · Unova 17 · Kalos 8 · Alola 12 · Galar 8 · Paldea 14 | Normal (no type is weak to Normal) |
| **Fog Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/12.png" width="28" height="28" alt="Fog Badge"> | Ghost | Kanto 3 · Johto 1 · Hoenn 6 · Sinnoh 8 · Unova 9 · Kalos 8 · Alola 8 · Galar 9 · Paldea 13 | Psychic, Ghost |
| **Storm Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/13.png" width="28" height="28" alt="Storm Badge"> | Fighting | Kanto 8 · Johto 3 · Hoenn 7 · Sinnoh 7 · Unova 15 · Kalos 4 · Alola 10 · Galar 8 · Paldea 11 | Normal, Ice, Rock, Dark, Steel |
| **Mineral Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/14.png" width="28" height="28" alt="Mineral Badge"> | Steel | Kanto 2 · Johto 4 · Hoenn 9 · Sinnoh 10 · Unova 12 · Kalos 4 · Alola 8 · Galar 5 · Paldea 11 | Ice, Rock, Fairy |
| **Glacier Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/15.png" width="28" height="28" alt="Glacier Badge"> | Ice | Kanto 5 · Johto 5 · Hoenn 6 · Sinnoh 6 · Unova 7 · Kalos 4 · Alola 1 · Galar 7 · Paldea 7 | Grass, Ground, Flying, Dragon |
| **Rising Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/16.png" width="28" height="28" alt="Rising Badge"> | Dragon | Kanto 3 · Johto 1 · Hoenn 9 · Sinnoh 6 · Unova 10 · Kalos 9 · Alola 7 · Galar 11 · Paldea 14 | Dragon |
| **Dark Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/59.png" width="28" height="28" alt="Dark Badge"> | Dark | Johto 6 · Hoenn 10 · Sinnoh 7 · Unova 16 · Kalos 5 · Alola 2 · Galar 10 · Paldea 13 | Psychic, Ghost |
| **Fairy Badge** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/48.png" width="28" height="28" alt="Fairy Badge"> | Fairy | Kanto 5 · Johto 8 · Hoenn 5 · Sinnoh 2 · Unova 2 · Kalos 13 · Alola 12 · Galar 8 · Paldea 9 | Fighting, Dragon, Dark |

</details>

<h2><img src="assets/readme/h-dungeons.png" height="40" alt="Dungeons"></h2>

<p align="center"><img src="assets/readme/dungeons.webp" width="62%" alt="A battle replayed in the arena, one against one, with its journal of moves. Beside it, Home during an expedition into Mt. Moon, its floors and its team."></p>

Your graduates make a team. Send it into one of thirteen dungeons in five tiers, each with its own rules, and the tokens
you spend walk it down floor by floor. Battles play out on their own with the games' types and damage rules, and every
one can be watched again. A daily and a weekly dungeon bring Mega, Primal and Gigantamax forms to win, each dungeon hides
a secret legendary, and Arceus waits at the very end.

<details>
<summary><b>How dungeons work</b>, in full</summary>
<br>

Graduated Pokémon can head out again. Thirteen dungeons in five tiers each take a team under their own rules (one region, no legendaries, starters only, and more); a tier opens once every dungeon of the tier before is won. Pick four moves for each Pokémon on its Pokédex page (or keep the ones suggested, aimed at the dungeon's types and at its boss, the known one of a daily or weekly dungeon; "Compose for me" weighs the boss too), then send the team in: the tokens you spend walk it down floor by floor while your companion's growth pauses, except while the team waits for your answer to an emergency heal (no egg, stone or Rare Candy can be used on it until the team is back). Battles play out on their own, one against one (the next Pokémon steps in at once when one falls, and when a new foe comes your Pokémon in front makes way for one that fares better against it), with the games' types, stats and damage rules, and any of them can be watched again as an arena from the journal or from the expedition history, which keeps the last 30 whole; your Pokémon are seen from behind there, as in the games (the few forms with no back render stay front-on). Every three floors a die picks the path: the risky one brings more battles and traps until the next die. From T2, a floor may hide a secret passage that skips the next floor or a hidden room with a chest. Artifacts count too: the growth bonuses for everyone, those of a type the dungeon has and the badges its types are weak to make its floors cheaper, added up as for growth. A boss waits at the bottom: beat it and the app throws your best balls by itself to catch it for its egg (the Master Ball only at a legendary boss, and only if you leave its box checked on the team screen). A boss you already have gives an egg of the dungeon's rarity instead. A legendary boss gives its egg once (shiny if you already have it, a Legendary Egg if you have it shiny), then the loot only; its Pokémon graduates for 200M tokens instead of a legendary's 600M, and nothing replaces it before then. From T2, chests can hold eggs too. A defeat or leaving keeps the loot of the floors crossed. Arceus waits at the end of the last dungeon, the Hall of Origin, which takes one Legendary Key like a T4 and a team with a Mega or Primal form, a Gigantamax form and four shinies (the forms need not be shiny); he fights a little less hard than the other legendary bosses, and each throw catches him one time in three (the Master Ball never misses). He hatches from no egg until you have caught one; then it hatches like every legendary, so its shiny is still within reach. The loot (berries, Revives, balls, Capsules that raise IVs to 31, Mints from T2, Rare Candies, eggs) goes to the Bag, and the Dungeons medals among the Artifacts reward each dungeon won once. One expedition at a time; the menu bar shows its floor, and a "!" when it needs you. **My team** keeps up to six Pokémon and their moves for every team screen, each dungeon's page lists its wild Pokémon, its loot with the odds and your past expeditions, and a type chart sits beside them.

Once a T3 dungeon is won, the **Daily dungeon** opens (8 floors, 200M tokens, one try a day), and after a T4 the **Weekly dungeon** (12 floors, one try a day, its boss the week's; once beaten, it waits for Monday). Their boss is a battle form of a Pokémon you graduated and do not have yet: a Mega Evolution for the day; a Gigantamax form, a Primal Reversion or a legendary Mega for the week. Beat it and the form is yours for good: in your Pokédex and its every-form count, a line of its own in the catch log, and any graduated Pokémon of that species can fight in it, chosen on the team screen. The Battle Forms Medal rewards 5, 15, 30, 60, 100 and every form won.

Each dungeon also hides a secret boss, a legendary or mythical Pokémon of the place, met one run in a hundred instead of its boss: caught, it gives its Secret Egg. A Wishing Piece swaps the daily or weekly dungeon's boss before that day's try. Only a Pokémon with the Gigantamax Factor wears a Gigantamax form, and a battle form won with no Pokémon to wear it brings a Wearer Egg. The Ruins of Alph, opened by a Treasure Map, draw a legendary or mythical Pokémon you lack.

The villain teams (Skull, Magma, Aqua, Galactic and Rocket) each have a hideout, open while they keep what they took: half as long as a dungeon of their tier, their leader and three Pokémon at the end, and the leader's chest behind them (Giovanni's very rarely holds the Armored Mewtwo, a form your own Mewtwo can wear in the dungeons).

</details>

<h2><img src="assets/readme/h-fusions.png" height="40" alt="Fusions"></h2>

<p align="center"><img src="assets/readme/fusions.webp" width="72%" alt="Charizard and Gengar come apart into their own pixels, wind into a double helix and rebuild as their fusion; the camera pulls back until it is one tile in a wall of fusions, and Fusions. lands on it. Beside it, the fusion Pokédex."></p>

Tokedex 3 adds **fusions**: two Pokémon in one, the 251,001 of Pokémon Infinite Fusion drawn by its artists. Once half
the Pokédex has graduated (513 species), Home lets your eggs hatch fusions. The one raised evolves as usual while its
partner stays as it is; fusions hatch and graduate three times faster, fight in the dungeons with their own types and
stats, and fill a fusion Pokédex of their own. The Super Splicers make the fusion you pick, the DNA Reverser swaps its
two Pokémon, Fusion Candies raise it, and the Cinnabar Lab is a dungeon of fused Pokémon under fused legendary bosses.
Six achievements bring their artifacts, Mew's DNA and Mewtwo's Gene among them. The update opens on a short
presentation, and the i beside the switch plays it again.

<h2><img src="assets/readme/h-world.png" height="40" alt="Villains, events and luck"></h2>

<p align="center"><img src="assets/readme/world.webp" width="87%" alt="Team Magma stealing Rare Candy on Home, the Advent calendar with today's box waiting, and the Luck screen with a score of 91."></p>

- **Villain teams** come by once a day, between 8:00 and 17:30, and steal an item from your Bag: chase them with your
  team, or take it back later from their hideout. Team Rocket never lets itself be caught.
- **Events**: an Advent calendar in December, eggs for Christmas, New Year, Valentine's Day, Pokémon Day, Easter,
  Halloween, each season and the anniversary of your first catch, a gift egg on your birthday, and a calendar of all of
  them.
- **Luck**: your hatches, shinies, IVs and dungeon finds, compared with 10,000 trainers who made exactly your draws.

<h2><img src="assets/readme/h-mac.png" height="40" alt="On your Mac"></h2>

<p align="center"><img src="assets/readme/desk.webp" width="60%" alt="The menu bar item four ways (tokens to the next stage and the Shop's tokens; today's tokens and the Claude limit; today's tokens and cost; the Pokémon alone), and below it the floating Dragonair, moving."></p>

- **The menu bar** shows your Pokémon, animated, still or hidden, beside the numbers you pick: tokens to its next stage
  and your Shop tokens, or today's tokens, cost and limit in the gauges' colors.
- **The floating pet** puts it on your desktop, from 48 to 384 px: hover it for today's usage, click it to open
  Tokedex; limit alerts appear as a speech bubble above it.
- **Settings** in eight languages (English, Korean, Japanese, Spanish, French, Portuguese, German, Russian), with
  backups, save export and import, and every Keychain switch.

<p align="center"><img src="assets/readme/mac.webp" width="59%" alt="Settings: language, representative Pokémon, birthday, Prof. Oak's advice, refresh interval and animation; and the advanced section with the claude.ai session key, the Keychain switch and additional Claude accounts."></p>

<details>
<summary><b>Everything else</b></summary>
<br>

**Tracking**

- **Per-tool tabs**: with two tools or more, compact tabs switch the detail and the limits; today's total stays combined.
- **Per-model breakdown**: a session log that routes several models (Pi) is split by real model id, biggest first.
- **Limits at a glance**: reset countdowns include the clock time, the percentages stay aligned at the right edge, and six color tiers show the pace, in the menu bar too.
- **Burn-rate forecast**: when the current 5-hour window will reach 100% at this pace.
- **Several Claude accounts**: Claude Code logins kept in their own config folder (`CLAUDE_CONFIG_DIR`) each get a tab under the official limits, with their own gauges, Rare Candy, alerts, and today/month tokens. `~/.claude-*` folders and an exported `CLAUDE_CONFIG_DIR` are found automatically; add others in Settings → Advanced. The menu bar percentage, companion mood, and forecast follow the account you used last (Settings → General → Tracked Claude account).
- **claude.ai session key**: pasted under Settings → Advanced (one per account), it is checked the moment you save it; limits then come straight from claude.ai with no Keychain access at all, and auto-polling keeps them fresh.
- **Additional scan folders**: per tool, comma or newline separated, `*` wildcards, with a live count of the folders that match; added to the built-in paths, never replacing them.
- **Incident banner**: Claude and OpenAI status incidents show in the popover (it can be turned off).
- **Reconnect refresh**: usage and limits refresh when the network comes back.

**Raising**

- **One growth pace for everyone**: thresholds and Shop prices are a tenth of the base tables. A hatch from a line you already graduated grows twice as fast; growth bonuses from items and badges add up (+25% and +25% make +50%) and the repeat boost multiplies their total. The Bonuses page on Home shows each one, and hovering the growth bar shows the exact tokens.
- **Rare Candy, Mints and Bottle Caps**: use several candies at once with a preview of the growth; a Mint re-rolls a graduated Pokémon's nature; Silver and Gold Capsules from the dungeons raise IVs to 31.
- **Shiny**: a shiny keeps its colors through every evolution, in the menu bar, on Home and in the Pokédex, with a notification of its own.
- **New form and Duplicate badges**: a Pokémon that hatched in a form its line never had says so; a 100% duplicate brings nothing new, so sending it off loses nothing.
- **Forms**: an individual's form follows its evolution, stays in saves and exports, and can be pinned to the menu bar. See the [form catalog](docs/reference/pokemon-forms.md).
- **Favorites**: the heart on a Pokédex page, and a ♥ filter in the Pokédex, the catch log and the team screens.
- **Representative Pokémon**: pin any species or form you own to the menu bar and the floating pet, apart from the one you raise.
- **Copy as image**: the card of the Pokémon raised, the Luck screen and the dungeon cards copy as a picture, ready to paste in a conversation.
- **Prof. Oak's advice** in the Shop: what to buy, keep or send off next, and when a dungeon is worth its tokens. It can be turned off in Settings.

**The app**

- **Menu-bar shortcuts**: right-click or Control-click for today's summary, Refresh, Pokédex, Settings, floating-pet visibility, and Quit. The eye button at the bottom of the popover hides the menu bar Pokémon, for a meeting.
- **Animation quality**: Power saver (the default), Balanced or Smooth, shared by the menu bar sprite and the floating pet (measured idle CPU about 1.8% and 5.1% for the last two). Low Power Mode keeps Power saver.
- **Local save backups**: automatic snapshots, corruption recovery and a restore screen in Settings; export the save to a file and import it on another Mac.
- **What's New**: the newspaper button lists every change update by update, grouped as new, improved and fixed; after an update, a banner says what changed since your last visit.
- **Ideas**: the light bulb button sends an idea or a bug as an issue of this repository, posted by the app when the GitHub CLI (`gh`) is signed in, else opened prefilled in the browser. The app holds no token.
- **In-app updates**: one click; the current version is shown in Settings.
- **Expeditions in the menu bar**: while a team explores, the menu bar shows its floor ("3/8"), and a "!" when the team needs you.

</details>

<sub>Every screen on this page is the app's own views, drawn with a sample save and sample usage, picture by picture for
the films (<code>Tests/TokedexTests/ReadmeShotsTests.swift</code>); the pixel art around them is drawn by
<code>scripts/readme/</code>.</sub>

<h2><img src="assets/readme/h-install.png" height="40" alt="Install"></h2>

macOS 14 or later, Apple silicon or Intel.

### Homebrew

```bash
brew tap killianhzr/tap
brew trust --cask killianhzr/tap/tokedex
brew install --cask killianhzr/tap/tokedex
```

Homebrew 7 installs a cask from outside its own repositories only once you trust it: that is the second line. The app updates itself afterwards.

### Download

Download `Tokedex.zip` from the [latest release](https://github.com/killianhzr/Tokedex/releases/latest), unzip it and
move `Tokedex.app` to Applications. If macOS stops it the first time you open it (macOS 15 and later), open **System
Settings → Privacy & Security** and choose **Open Anyway** next to Tokedex.

### Build from source

Xcode 16 or later.

```bash
git clone https://github.com/killianhzr/Tokedex.git && cd Tokedex
./scripts/build-app.sh       # builds Tokedex.app and puts it in /Applications
swift test                   # the test suite
```

Updates come in the app, in one click.

<h2><img src="assets/readme/h-privacy.png" height="40" alt="Privacy"></h2>

Your usage logs, prompts and project paths never leave your Mac. The app does go online for Pokémon data and sprites,
for the official limits of the tools you are signed in to, for the providers' status pages and for the update check.

<details>
<summary><b>Data sources</b>: every file and host the app reads</summary>
<br>

| Source | Used for | Notes |
|---|---|---|
| `~/.claude/projects/**/*.jsonl`, `<config folder>/projects/**/*.jsonl` | Claude Code daily/blocks/weekly/monthly | read directly; deduped by message id; cached incrementally |
| `~/.claude.json`, `~/.claude-*/.claude.json` | Claude accounts: which config folders are logged in, and their names | only the `oauthAccount` block is used; folders from an exported `CLAUDE_CONFIG_DIR` or Settings → Advanced are added |
| `~/.claude/history.jsonl`, `<config folder>/history.jsonl` | Claude tokens per account; the account used last | only session ids and prompt times are read, never the prompt text; only new lines are read |
| `~/.gemini/tmp/**/chats/*.json(l)` | Gemini CLI daily/monthly | session records (`tokens` per message); weekly = daily sum |
| `~/.gemini/antigravity/conversations/*.db`<br>`~/.gemini/antigravity-cli/conversations/*.db`<br>`~/.gemini/antigravity-ide/conversations/*.db` | Antigravity daily/blocks/weekly/monthly | SQLite read-only; per-call usage from the Cascade protobuf blob; supports Antigravity 2.0/Core, CLI & IDE; its own provider, not folded into Gemini; a subscription, so no cost is estimated |
| `~/.codex/sessions/**/*.jsonl` | Codex daily/monthly | `token_count` events; weekly = daily sum |
| `~/.local/share/opencode/opencode.db` | OpenCode daily/blocks/weekly/monthly | SQLite read-only (`message` on V1, `session_message` on V2); legacy `storage/message` JSON is also supported |
| `~/.hermes/state.db` | Hermes Agent daily/blocks/weekly/monthly | SQLite read-only; session token totals and persisted cost |
| `~/Library/Application Support/Cursor/User/globalStorage/state.vscdb` | Cursor daily/blocks/weekly/monthly | SQLite read-only fallback (`cursorDiskKV` bubble `tokenCount`); when signed in, primary source is `cursor.com` dashboard API (see Privacy) |
| `cursor.com` (dashboard API) | Cursor daily/blocks/weekly/monthly | unofficial JSON endpoint (`get-filtered-usage-events`); session from `cursorAuth/accessToken` in `state.vscdb` or `CURSOR_SESSION_TOKEN`; refetches when the provider reloads; on network error falls back to an account-scoped disk cache up to 6 h old; disable with `CURSOR_USAGE_API=0` |
| `opencode.ai` (OpenCode Go usage API) | OpenCode Go official 5h / weekly / monthly usage | unofficial JSON endpoint the opencode.ai console uses (`/zen/go/v1/usage`); Bearer OpenCode Go API key from OpenCode's `credential` table in `opencode.db`, falling back to `auth.json`; only when a Go key exists, failure hides the limits only |
| `cli-chat-proxy.grok.com` (Grok billing API) | Grok official credit allowance for the current period | unofficial JSON endpoint behind the Grok CLI `/usage` modal (`/v1/billing?format=credits`); Bearer access token from `$GROK_HOME/auth.json` (default `~/.grok`); never refreshes the token itself, so an expired login asks you to run Grok once; failure hides the limits only |
| `api2.cursor.sh` (dashboard limits API) | Cursor official monthly included usage | Connect RPC `GetCurrentPeriodUsage`; Bearer JWT from `state.vscdb` or `CURSOR_SESSION_TOKEN`; same disable switch as usage events |
| `~/.grok/sessions/**/updates.jsonl` | Grok Build CLI daily/blocks/weekly/monthly | `turn_completed` records (per-turn `usage`, server-reported cost); honours `$GROK_HOME`; subagent sessions are skipped because their tokens are already folded into the parent turn |
| `~/.copilot/session-store.db` | Copilot CLI daily/blocks/weekly/monthly | SQLite read-only; one `assistant_usage_events` row per API call; honours `$COPILOT_HOME`; `input_tokens` already contains the cached prompt, so cache reads/writes are subtracted; premium-request billing, so no cost is estimated |
| `~/Library/Application Support/kiro-cli/data.sqlite3`<br>`~/.kiro/sessions/cli/*.jsonl`<br>`~/.kiro/sessions/<ws>/<session>/messages.jsonl` | Kiro CLI daily/blocks/weekly/monthly | Pre-2.20 SQLite plus 2.20+ / `--v3` JSONL; neither store records real token counts, so input is a bytes÷4 **estimate** of accumulated conversation text resent on every turn; `usage_summary` credits are not converted to USD; a `/clear`d SQLite conversation's already-counted tokens stay counted until the app restarts; honours `$KIRO_CLI_HOME` and `$KIRO_HOME` |
| `~/.pi/agent/sessions/**/*.jsonl` | Pi Agent daily/blocks/weekly/monthly | Direct persisted usage from all projects; `$PI_CODING_AGENT_DIR` and `$PI_CODING_AGENT_SESSION_DIR` overrides supported; output already includes reasoning (not counted twice); forked history deduplicated by entry ID; source-recorded costs are retained |
| `~/.omp/agent/sessions/**/*.jsonl` | omp (oh-my-pi) daily/blocks/weekly/monthly | pi-format session JSONL; every assistant `usage` event is summed (rewound branches are already billed) and subagent session files count too, since their tokens are not folded into the parent; honours `$OMP_CODING_AGENT_DIR`; per-event `cost` is trusted when reported; `bridge/` conversion copies are skipped because their originals are already counted at the source |
| `~/.omo/agent/sessions/**/*.jsonl`<br>`~/.senpi/agent/sessions/**/*.jsonl` | omo (senpi) daily/blocks/weekly/monthly | pi-format session JSONL from senpi `docs/session-format.md`; assistant usage, nested `toolResult.usage`, and compaction/branch-summary usage are summed; output already includes reasoning; `cacheWrite1h` is added to cache write; honours `$OMO_CODING_AGENT_DIR` and `$SENPI_CODING_AGENT_DIR`; recorded `usage.cost` is a price estimate, not a subscription invoice |
| `~/.aside/u/*/state.db` | Aside daily/blocks/weekly/monthly | Read-only SQLite turn totals; deleted turns remain counted until the scan cache resets; only recorded costs are used |
| `~/.kimi-code/sessions/**/agents/*/wire.jsonl` | Kimi Code daily/blocks/weekly/monthly | Every `usage.record` (per-request, `turn` and `session` scope) is summed across main and subagent wire files; honours `$KIMI_CODE_HOME` and the Kimi desktop runtime root; `/fork` copies are folded by record content; Kimi records no cost, so cost shows as unavailable |
| `~/.local/share/devin/cli/sessions.db` | Devin CLI daily/blocks/weekly/monthly | Read-only SQLite `message_nodes` metrics joined to the session model; input and cache buckets are distinct; branch copies are deduplicated by message ID within each session; honours `$XDG_DATA_HOME` and additional scan folders; no cost is estimated |
| Keychain (`Claude Code-credentials`, plus `Claude Code-credentials-<hash>` for each other config folder) / `<config folder>/.credentials.json` → `api.anthropic.com` | Claude official 5h/weekly % per account | unofficial endpoint; the Keychain is read **only when you press refresh**: auto-polling never reads it |
| `codex app-server` | Codex official 5h/weekly % | local child process; account snapshot only, no model turn |
| [PokéAPI](https://pokeapi.co/): `pokeapi.co`, `graphql.pokeapi.co` | Pokémon species, stats, abilities, moves &amp; evolution | runtime fetch; cached locally, never bundled |
| `raw.githubusercontent.com/PokeAPI/sprites` | Pokémon &amp; item sprites | runtime fetch; cached under Application Support, never bundled |
| `status.claude.com`, `status.openai.com` | provider incident banner | statuspage summary; display only: turn it off in Settings |
| `api.github.com` | update check | latest release tag; on launch and when the popover opens |
| `github.com` (release download) | update | the signed `Tokedex.zip`, only when you press Update |

If a provider's logs live **outside** those built-in paths, add the folder in **Settings → Advanced → Additional scan folders**. Pick the provider first: each folder is parsed only by that provider, so pointing a Gemini field at Claude logs would mis-attribute tokens. Extra folders are added to the built-in locations; they never replace them.

</details>

<details>
<summary><b>Privacy and permissions</b>, in full</summary>
<br>

- **On-device first.** Token usage is read directly from local Claude Code, Codex, Gemini CLI, Antigravity, OpenCode, Hermes Agent, Cursor, Grok CLI, Copilot CLI, Kiro CLI, Pi Agent, omp, omo, Aside, Kimi Code, and Devin CLI data. The app never uploads usage or runs model turns. To split Claude usage between accounts, each config folder's `history.jsonl` is read for session ids and prompt times only; the prompt text is ignored and nothing leaves the Mac.
- **Outbound requests.** The app is not fully offline. It talks to sixteen hosts: `pokeapi.co` and `graphql.pokeapi.co` (species/evolution), `raw.githubusercontent.com` (sprites), `api.anthropic.com` (Claude official limits), `claude.ai` (Claude official limits when you save an optional claude.ai session key in Settings: the key only, no prompts or project paths), `cursor.com` (Cursor usage summary when you are signed into Cursor locally: session credential only, no prompts or project paths), `api2.cursor.sh` (Cursor official monthly included usage: Bearer JWT only, same credential class as the IDE login), `opencode.ai` (OpenCode Go official limits when an OpenCode Go key is connected locally: the API key only), `cli-chat-proxy.grok.com` (Grok official credit allowance when you are signed into Grok CLI: its access token only), `cloudcode-pa.googleapis.com` and `daily-cloudcode-pa.googleapis.com` (Antigravity official limits) plus `oauth2.googleapis.com` (their token refresh), `status.claude.com` and `status.openai.com` (incident banner: off switch in Settings), `api.github.com` (update check) and `github.com` (the update itself, downloaded when you press Update). **None of them carry your usage logs, prompts, or project paths**: only the request itself (Cursor sends your session cookie to fetch your own usage rows, same as the web dashboard).
- **Keychain (optional).** The Claude OAuth credential is read **only when you press a refresh button** (Settings, or the limits row in the popover). Automatic polling never touches the Keychain, so it never raises a password prompt; when `~/.claude/.credentials.json` is present, each poll re-reads it, so an in-place `/login` to another account is picked up without pressing refresh. The token is held in memory only: the app creates no Keychain item of its own. If there is no credentials file, limits stay on the cached token until it expires or you refresh. Turn it off in Settings: the limits section simply hides. With several Claude accounts, a refresh also reads each other config folder's own item, once per folder, and a declined prompt stops the remaining ones.
- **Pokémon data and assets** are fetched at runtime from PokéAPI and cached only under `~/Library/Application Support/Tokedex/`. Generated individual values (such as IVs, gender, ability and known moves) are stored in the local companion save so they remain stable. The app binary and its release artifacts contain no Pokémon assets.

</details>

<h2><img src="assets/readme/h-license.png" height="40" alt="License and disclaimer"></h2>

**MIT**: see [LICENSE](LICENSE). The MIT license covers this project's original source code only; it grants no rights to any third-party trademarks, artwork, or data accessed through the app.

Tokedex is an **unofficial, non-commercial fan project**. It is **not affiliated with, endorsed, sponsored, or approved by Nintendo, Game Freak, Creatures Inc., or The Pokémon Company.** "Pokémon" and all related names, characters, and imagery are trademarks and copyrights of their respective owners. This project claims no ownership of, and asserts no rights over, any Pokémon intellectual property.

- **The app binary and its release artifacts bundle no Pokémon assets.** Pokémon species data and sprites are fetched **at runtime** from the public [PokéAPI](https://pokeapi.co) and cached locally on the user's own device; sprite images served via PokéAPI remain the property of their respective owners.
- Any Pokémon imagery in this repository's documentation (screenshots and animations) is shown solely to illustrate the app's functionality.
- The app is provided free of charge for **personal, non-commercial use only.**
- If you are a rights holder with any concern about this project, please open an issue or contact the maintainer, and we will respond promptly.

*Provided "as is", without warranty of any kind. This notice is not legal advice.*

<h2><img src="assets/readme/h-thanks.png" height="40" alt="Thanks"></h2>

Tokedex grew out of [PokeTokenBar](https://github.com/chattymin/PokeTokenBar) by [chattymin](https://github.com/chattymin), which gave it its starting point. The app has been completely reworked since, but that is where it began: thank you.

The fusion sprites are Pokémon Infinite Fusion's, drawn by the artists of its community; each one's credit is kept with
the sprites, in [tokedex-fusion-sprites](https://github.com/KillianHzr/tokedex-fusion-sprites). Thank you to them.
