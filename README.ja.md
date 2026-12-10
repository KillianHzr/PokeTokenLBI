<p align="center">
  <img src="assets/readme/banner-ja.webp" width="100%" alt="Tokedex。AIコーディングのトークンが、ポケモンに孵る。その下には、正確なトークントラッカー。ターミナルがテストを直すあいだトークンのカウンターが上がり、トークンが赤いピクセルのタマゴへ飛んでリングを満たし、タマゴがひび割れて、はてなマークのついた黒いシルエットが生まれます。">
</p>

<p align="center">
  macOS 14 以降のメニューバーアプリ。コーディングツールがすでに書いているログを読み、<br>
  トークンをひとつ残らず数えてコストを出し、そのトークンで仕事中にポケモンを育てます。
</p>

<p align="center">
  <a href="https://github.com/KillianHzr/Tokedex/releases/latest/download/Tokedex.zip"><img src="assets/readme/download-ja.png" width="366" alt="macOS 版の Tokedex をダウンロード"></a><br>
  <sub>macOS 14 以降、Apple Silicon または Intel。<a href="#ダウンロード">初めて開くとき</a> · <a href="#homebrew">Homebrew</a></sub>
</p>

<p align="center">
  <a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-14%2B-0969da" alt="macOS 14+"></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-6-f05138" alt="Swift 6"></a>
  <a href="#homebrew"><img src="https://img.shields.io/badge/Homebrew-cask-8957e5" alt="Homebrew cask"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-3fb950" alt="MIT license"></a>
</p>

<p align="center"><a href="README.md">English</a> · <a href="README.ko.md">한국어</a> · <b>日本語</b></p>

<h2><img src="assets/readme/h-how-ja.png" height="40" alt="しくみ"></h2>

<p><img src="assets/readme/how-ja.webp" width="100%" alt="1、コードを書く：ターミナルがログインのテストを直します。2、Tokedex が数え：ホーム画面で今日のトークンが上がるあいだ、育てているハクリューがカイリューに進化します。3、ポケモンが育つ：タマゴがトークンで満ちて孵ります。"></p>

設定は不要です。Tokedex は Claude Code、Codex、Gemini CLI、Antigravity、OpenCode、Hermes Agent、Cursor、Grok CLI、Copilot CLI、Kiro CLI、Pi Agent、omp、omo、Aside、Kimi Code、Devin CLI のローカルのログを読み、あとはトークンがやってくれます。

<details>
<summary><b>ポケモンの一生</b>、数字で</summary>
<br>

1. **孵化。** [PokéAPI](https://pokeapi.co/) の第1〜9世代の進化系統（起点541種）から、捕獲率の重みで1匹が生まれます。よくいるポケモンは頻繁に、伝説は約220回に1回。孵化ごとに25種類のせいかくとすがたが決まり、ごくまれに**色違い**が生まれます。
2. **進化。** 分岐も含めた本物の進化ツリーに沿って育ちます。ホームには、いまのペースで次の段階までの時間が出ます。
3. **卒業。** 最終進化は図鑑にずっと残り（1日2.5億トークンで common 約7時間、legendary 約2.4日）、新しいタマゴが届きます。

</details>

<h2><img src="assets/readme/h-tracker-ja.png" height="40" alt="すべてのトークンを数える"></h2>

<p align="center"><img src="assets/readme/tracker-ja.webp" width="60%" alt="公式の上限までスクロールしたホーム：メインの Claude アカウントの5時間セッションが埋まっていき、2つ目のアカウントのタブが開いてそちらも埋まります。隣には、月をトークンの種類とツール別に分けた統計画面。"></p>

- **今日、今週、今月**のトークンとコストを、開いた瞬間に。ツールごとのタブ、種類別とモデル別の内訳。
- **公式の上限**：Claude Code、Codex、Antigravity、Cursor、OpenCode Go、Grok。各ウィンドウの使用量、リセット、ペースの目盛り。複数の Claude アカウントはそれぞれタブを持ち、アカウントごとの claude.ai セッションキーで Keychain なしに更新され続けます。
- **統計**：週、月、年のまとめ、トークンの行き先、キャッシュで節約した量、あなたの記録。

<details>
<summary><b>対応ツール</b>：ツールごとに見られるもの</summary>
<br>

| ツール | 追跡 | 公式の上限 |
|---|---|---|
| **Claude Code** | 今日 · 5時間ブロック · 週 · 月 | ✅ 5時間 / 週間、アカウントごと |
| **Codex** | 今日 · 週 · 月 | ✅ 5時間 / 週間 |
| **Gemini CLI** | 今日 · 週 · 月 | なし |
| **Antigravity** | 今日 · 5時間ブロック · 週 · 月 | ✅ 5時間 / 週間、モデルグループごと |
| **OpenCode** | 今日 · 5時間ブロック · 週 · 月 | ✅ 5時間 / 週間 / 月間（OpenCode Go） |
| **Hermes Agent** | 今日 · 5時間ブロック · 週 · 月 | なし |
| **Cursor** | 今日 · 5時間ブロック · 週 · 月 | ✅ 月間の含まれる使用量 |
| **Grok Build CLI** | 今日 · 5時間ブロック · 週 · 月 | ✅ クレジット上限（週間） |
| **Copilot CLI** | 今日 · 5時間ブロック · 週 · 月 | なし |
| **Kiro CLI** | 今日 · 5時間ブロック · 週 · 月 | なし（トークンは推定値） |
| **Pi Agent** | 今日 · 5時間ブロック · 週 · 月 | なし |
| **omp**（oh-my-pi） | 今日 · 5時間ブロック · 週 · 月 | なし |
| **omo**（senpi） | 今日 · 5時間ブロック · 週 · 月 | なし |
| **Aside** | 今日 · 5時間ブロック · 週 · 月 | なし |
| **Kimi Code** | 今日 · 5時間ブロック · 週 · 月 | なし |
| **Devin CLI** | 今日 · 5時間ブロック · 週 · 月 | なし |

Grok は Grok Build CLI のローカルのセッションログを読みます。Grok Bot のクラウド使用量とサブスクリプションの上限は連携していません。既定の場所の外にあるログは、**設定 → 詳細 → 追加スキャンフォルダ**でツールごとに追加できます。ツールの追加は、プロバイダーをひとつ実装して登録するだけです（[CONTRIBUTING.ja.md](CONTRIBUTING.ja.md) を参照）。

</details>

<h2><img src="assets/readme/h-pokedex-ja.png" height="40" alt="埋めていく図鑑"></h2>

<p align="center"><img src="assets/readme/pokedex-ja.webp" width="69%" alt="地方ごとの図鑑：系統が卒業するたびに、カントーの最初の列が黒いシルエットから色に変わります。隣には、ハクリューがカイリューに進化する、育てているポケモンのカード。"></p>

全1,025種を地方ごとに。持っていないポケモンは、あなたのポケモンが卒業するまで黒いシルエットのままです。ポケモンごとにページ（せいかく、個体値、能力値、わざ、ツール別とモデル別のトークンが残る育成記録）があり、集めるすがたもひとつではありません：リージョンフォーム、ピカチュウのコスチューム15種、Pokémon GO のコスチュームポケモン217匹（月ごとにひと組、3億トークンごとにコスチュームのタマゴ）、ダンジョンで勝ち取るメガ、ゲンシ、キョダイマックスのすがた。

<h2><img src="assets/readme/h-shop-ja.png" height="40" alt="使ったトークンが通貨に"></h2>

<p align="center"><img src="assets/readme/shop-ja.webp" width="87%" alt="使えるトークン25.5億とオーキド博士のアドバイスのあるショップ、ふしぎなアメとタマゴの入ったバッグ、しんかのいしの実績。"></p>

5時間と週間の上限が埋まるにつれて、プランが**ふしぎなアメ**をくれます。どのプランでも同じペースで、上限のないツールは6500万トークンごとに1個。使ったトークンで、確率つきのタマゴ、アメ、ミント、ひかるおまもり、ダンジョン用のボールを買えます。旅の商人が毎日ひと種類のアイテムを買い取り、オーキド博士が次にすることを教えてくれます。**実績**が図鑑をごほうびに変えます：しんかのいし10種、世代ごとに地方があるジムバッジ18種、40近いでんせつのどうぐ、すがたのセット、発掘で掘り出す化石のタマゴ15個、地方を埋めるたびに伝説のタマゴ、そしてメダル。

<details>
<summary><b>コレクションアイテムのすべて</b>：しんかのいし、どうぐ、すがた、バッジ</summary>
<br>

どのコレクションアイテムも、必要なポケモンを図鑑に登録するまで**ロック**されています。卒業させたポケモンと手放したポケモン、いま育てているポケモンがすでに到達した段階が登録として数えられます。解放されたアイテムはすべて**トレーナー**タブの**実績**で無料で受け取り、トレーナーのタブには受け取れる報酬の数が表示されます。実績タブのロック中のカードには必要なポケモンが表示され、未登録のポケモンはグレーで表示されます。受け取った後もカードに条件が小さく残ります。

### しんかのいし

石の実績を受け取ると、その石が**5個**、バッグのタマゴの下に入ります。バッグはショップと同じ順に並びます（タマゴ、レアのタマゴの下に伝説のタマゴ、そのあと石；育てているポケモンに使うもの；ダンジョンの道具）。1個使うといまのポケモンをすぐに手放し(図鑑には手放した記録として残ります)、石のタイプが確定で孵るタマゴを受け取ります。そのため、手放すポケモンがいるときだけ使えます。そのタイプでもう集め終えた系統は、石のタマゴでは4分の1の確率で出ます（ふつうのタマゴは半分）。どのタマゴも、直前に生まれた系統を続けて出しません。石の実績は1回だけ受け取れ、石はショップでは販売されません。

| 石 | スプライト | タマゴのタイプ | 解放条件 |
| :--- | :---: | :---: | :--- |
| **リーフのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/leaf-stone.png" width="28" height="28" alt="リーフのいし"> | くさ | フシギバナ、リザードン、カメックス |
| **ほのおのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fire-stone.png" width="28" height="28" alt="ほのおのいし"> | ほのお | メガニウム、バクフーン、オーダイル |
| **みずのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/water-stone.png" width="28" height="28" alt="みずのいし"> | みず | ジュカイン、バシャーモ、ラグラージ |
| **かみなりのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/thunder-stone.png" width="28" height="28" alt="かみなりのいし"> | でんき | ドダイトス、ゴウカザル、エンペルト |
| **たいようのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-stone.png" width="28" height="28" alt="たいようのいし"> | エスパー | ジャローダ、エンブオー、ダイケンキ |
| **つきのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/moon-stone.png" width="28" height="28" alt="つきのいし"> | フェアリー | ブリガロン、マフォクシー、ゲッコウガ |
| **やみのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dusk-stone.png" width="28" height="28" alt="やみのいし"> | あく | ジュナイパー、ガオガエン、アシレーヌ |
| **こおりのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/ice-stone.png" width="28" height="28" alt="こおりのいし"> | こおり | ゴリランダー、エースバーン、インテレオン |
| **めざめいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dawn-stone.png" width="28" height="28" alt="めざめいし"> | かくとう | マスカーニャ、ラウドボーン、ウェーニバル |
| **ひかりのいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shiny-stone.png" width="28" height="28" alt="ひかりのいし"> | ドラゴン | カイリュー、ボーマンダ、レックウザ |

最初の9つの石は世代の順番どおり: カントーからパルデアまで、石ごとにひとつの地方の最終進化の御三家を求めます。

### でんせつのどうぐ

**トレーナー**タブの**実績**で一度受け取れば、バッグにある間ずっと効果が続きます。

| どうぐ | スプライト | 解放条件 | 効果 |
| :--- | :---: | :--- | :--- |
| **てんかいのふえ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/azure-flute.png" width="28" height="28" alt="てんかいのふえ"> | 同じ伝説のポケモンを2回卒業 | 伝説のポケモンが2倍生まれやすくなる |
| **ぎんいろのはね** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/silver-wing.png" width="28" height="28" alt="ぎんいろのはね"> | フリーザー、サンダー、ファイヤー | タマゴの孵化に必要なトークンが半分になる |
| **ふるびたかいず** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-sea-map.png" width="28" height="28" alt="ふるびたかいず"> | ミュウツー、ミュウ | トークン消費による成長 +20% |
| **とうめいなスズ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/clear-bell.png" width="28" height="28" alt="とうめいなスズ"> | ライコウ、エンテイ、スイクン | レアのポケモンが25%早く育つ |
| **にじいろのはね** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rainbow-wing.png" width="28" height="28" alt="にじいろのはね"> | ルギア、ホウオウ | ショップの全商品が25%引き |
| **かざんのおきいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/magma-stone.png" width="28" height="28" alt="かざんのおきいし"> | レジロック、レジアイス、レジスチル **または** レジエレキ、レジドラゴ **または** 化石ポケモンのうち4匹¹ **または** ヒードラン、グラードン | 卒業済みのラインの成長必要量が25%減 |
| **こころのしずく** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/soul-dew.png" width="28" height="28" alt="こころのしずく"> | ラティアス、ラティオス | ふしぎなアメの経験値 +50% |
| **もえぎいろのたま** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/jade-orb.png" width="28" height="28" alt="もえぎいろのたま"> | カイオーガ、グラードン、レックウザ | タマゴがさらに20%引き |
| **グラシデアのはな** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/gracidea.png" width="28" height="28" alt="グラシデアのはな"> | ユクシー、エムリット、アグノム | 進化するポケモンが最初の段階で25%早く育つ |
| **はっきんだま** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/griseous-orb.png" width="28" height="28" alt="はっきんだま"> | ディアルガ、パルキア、ギラティナ | ゴースト・ドラゴンタイプのポケモンが30%早く育つ |
| **リバティチケット** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/liberty-pass.png" width="28" height="28" alt="リバティチケット"> | コバルオン、テラキオン、ビリジオン、ケルディオのうち3匹 | まだ卒業させていないラインの成長必要量が25%減 |
| **うつしかがみ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reveal-glass.png" width="28" height="28" alt="うつしかがみ"> | トルネロス、ボルトロス、ランドロス、ラブトロスのうち3匹 | 色違い確率2倍(光るお守りと重複) |
| **いでんしのくさび** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dna-splicers.png" width="28" height="28" alt="いでんしのくさび"> | レシラム、ゼクロム、キュレム | トークン消費による成長 +50% |
| **ジガルデキューブ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/zygarde-cube.png" width="28" height="28" alt="ジガルデキューブ"> | ゼルネアス、イベルタル、ジガルデ | 図鑑25種ごとにトークン消費による成長 +1%（最大+40%） |
| **いましめのツボ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/prison-bottle.png" width="28" height="28" alt="いましめのツボ"> | ディアンシー、フーパ、ボルケニオン | 図鑑にない姿で生まれたポケモンが50%早く育つ |
| **かがやくいし** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sparkling-stone.png" width="28" height="28" alt="かがやくいし"> | カプ・コケコ、カプ・テテフ、カプ・ブルル、カプ・レヒレ | フェアリータイプのポケモンが30%早く育つ |
| **たいようのふえ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-flute.png" width="28" height="28" alt="たいようのふえ"> | ソルガレオ、ルナアーラ、ネクロズマ | 最終進化のポケモンが25%早く育つ |
| **ウルトラボール** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/beast-ball.png" width="28" height="28" alt="ウルトラボール"> | ウルトラビーストのうち4匹² | ウルトラビーストが50%早く育つ |
| **くちたけん** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rusted-sword.png" width="28" height="28" alt="くちたけん"> | ザシアン、ザマゼンタ、ムゲンダイナ | 伝説のポケモンが25%早く育つ |
| **キズナのタヅナ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reins-of-unity.png" width="28" height="28" alt="キズナのタヅナ"> | ブリザポス、レイスポス、バドレックス | ポケモンが卒業するたびにふしぎなアメ+1 |
| **ブーストエナジー** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/booster-energy.png" width="28" height="28" alt="ブーストエナジー"> | パラドックスポケモンのうち4匹³ | パラドックスポケモンが50%早く育つ |
| **みどりのめん** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/teal-mask.png" width="28" height="28" alt="みどりのめん"> | オーガポン、イイネイヌ、マシマシラ、キチキギス、モモワロウのうち4匹 | くさ・みず・ほのお・いわタイプのポケモンが20%早く育つ |
| **テラスタルオーブ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/tera-orb.png" width="28" height="28" alt="テラスタルオーブ"> | コライドン、ミライドン、テラパゴス | 進化の石のタマゴが2倍早くかえる |
| **こだいのせきぞう** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-statue.png" width="28" height="28" alt="こだいのせきぞう"> | レジロック、レジアイス、レジスチル、レジギガス、レジエレキ、レジドラゴ | 進化しないポケモンが25%早く育つ |
| **みかづきのはね** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/lunar-wing.png" width="28" height="28" alt="みかづきのはね"> | クレセリア、ダークライ | エスパー・あくタイプのポケモンが30%早く育つ |
| **いんせき** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/meteorite.png" width="28" height="28" alt="いんせき"> | ジラーチ、デオキシス | トークン上限を使い切るたびにふしぎなアメが1個多くもらえる |
| **オーキドのてがみ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oaks-letter.png" width="28" height="28" alt="オーキドのてがみ"> | セレビィ、シェイミ | すべての地方の御三家がどの段階でも25%早く育つ |
| **うしおのおこう** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sea-incense.png" width="28" height="28" alt="うしおのおこう"> | マナフィ(フィオネが進化する)、カイオーガ | レア度確定のタマゴ(ショップ、レジェンドプレート)が2倍早くかえる |
| **イナズマカセット** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shock-drive.png" width="28" height="28" alt="イナズマカセット"> | ビクティニ、メロエッタ、ゲノセクト | ふしぎなアメを使うたびに4回に1回はバッグに残る |
| **Ｚリング** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/z-ring.png" width="28" height="28" alt="Ｚリング"> | シルヴァディ、マギアナ、マーシャドー、ゼラオラ、メルメタルのうち4匹 | はがね・でんきタイプのポケモンが30%早く育つ |
| **あくのかけじく** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/scroll-of-darkness.png" width="28" height="28" alt="あくのかけじく"> | ウーラオス、ザルード | かくとうタイプのポケモンが30%早く育つ |
| **こだいのツボ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-vase.png" width="28" height="28" alt="こだいのツボ"> | チオンジェン、パオジアン、ディンルー、イーユイ | 中間の進化段階のポケモンが25%早く育つ |
| **たんけんセット** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/explorer-kit.png" width="28" height="28" alt="たんけんセット"> | ハガネール、バンギラス、ガブリアス、ヤミラミ、ミミズズ、ヒードラン | ポケモンを5匹卒業させるたびに宝物を掘り当て、お知らせの先頭に出ます:ふしぎなアメ1個(85%)、アンコモンのタマゴ(12%)、レアのタマゴ(3%)、ごくまれに伝説のタマゴ |
| **ひみつのコハク** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-amber.png" width="28" height="28" alt="ひみつのコハク"> | 化石ポケモン¹15匹すべて | タマゴと引き換えに手放したポケモンの今の段階の経験値の半分を、生まれるポケモンに引き継ぐ。生まれてすぐ進化はしない |
| **レジェンドプレート** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/legend-plate.png" width="28" height="28" alt="レジェンドプレート"> | アルセウス | レアのタマゴとアンコモンのタマゴが1個ずつバッグに:ショップと同じく、ポケモンを手放してそのレア度以上のタマゴをもらう |
| **でんきだま** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/light-ball.png" width="28" height="28" alt="でんきだま"> | ピカチュウのいしょう15着すべて | レアのタマゴ2個とふしぎなアメ5個がバッグに |
| **タイプ：ヌルのタマゴ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/mystery-egg.png" width="28" height="28" alt="タイプ：ヌルのタマゴ"> | シルヴァディのメモリ17個すべて⁴ | いまのポケモンを手放して、タイプ：ヌルが生まれるタマゴを受け取る |
| **まるいおまもり** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oval-charm.png" width="28" height="28" alt="まるいおまもり"> | すべての種 (1,025) | 残っているあいだ、まだ集めていないフォルムがあるポケモンだけがそのフォルムで生まれる |
| **きらめくおまもり** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/glimmering-charm.png" width="28" height="28" alt="きらめくおまもり"> | すべてのフォルム (1,350) | 生まれるポケモンがすべて色違いになる |

生まれるポケモンの確率を変えるのはてんかいのふえとまるいおまもりだけで、まるいおまもりはすべての種を集めてから手に入ります。ケンタロスとネクロズマのごほうびは、すでにそろった系統だけを下げます。ほかのどうぐはすべて純粋なボーナスで、ほかのポケモンの確率を下げません。

¹ オムスター、カブトプス、プテラ、ユレイドル、アーマルド、ラムパルド、トリデプス、アバゴーラ、アーケオス、ガチゴラス、アマルルガ、パッチラゴン、パッチルドン、ウオノラゴン、ウオチルドン。
² ウツロイド、マッシブーン、フェローチェ、デンジュモク、テッカグヤ、カミツルギ、アクジキング、ベベノム、アーゴヨン、ツンデツンデ、ズガドーン。
³ イダイナキバ、サケブシッポ、アラブルタケ、ハバタクカミ、チヲハウハネ、スナノケガワ、テツノワダチ、テツノツツミ、テツノカイナ、テツノコウベ、テツノドクガ、テツノイバラ、トドロクツキ、テツノブジン、ウネルミナモ、テツノイサハ、ウガツホムラ、タケルライコ、テツノイワオ、テツノカシラ。
⁴ シルヴァディはタイプ：ヌルとして生まれ、ノーマルフォルムで進化します。図鑑にいる伝説・幻のポケモン(手放した個体も含む)ごとに、そのフォルムのタイプのメモリが手に入ります(ファイヤー：ほのお・ひこう、ガラルのすがたのファイヤー：あく・ひこう)。むしタイプの伝説はゲノセクトだけです。シルヴァディが図鑑にいれば、メモリごとにそのフォルムが解放され(図鑑のフォルム一覧に表示)、17個すべてそろうとタイプ：ヌルのタマゴを受け取れます。

**発掘**(いしタブ):いわタイプのポケモンを4種卒業させるたびに(ふだんいわタイプなのは74種、フォルムでさらに数種)化石のタマゴを1つ発掘します。化石の系統ごとに1つ、全15個。化石のタマゴからはまだ卒業していない化石の系統がランダムに生まれ、発掘より前に卒業した化石の系統は発掘して開けたものとして15個のうちに数えます。化石のタマゴから生まれたポケモンを卒業前に手放すと、タマゴが戻ります。化石の系統は卒業するまで化石のタマゴからしか生まれず(最初のポケモンの系統は、なかよし記念のタマゴからも戻ります)、卒業したあとはほかのポケモンと同じくすべてのタマゴに入り、色違いや別の性格でまた手に入ります。

**フォルム**(実績の新しいタブ):1種のすべてのフォルムを卒業させるともらえます。

| 実績 | どうぐ | 条件 | ごほうび |
|---|---|---|---|
| **ロトムのカタログ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rotom-catalog.png" width="28" height="28" alt="ロトムのカタログ"> | ロトムの6フォルム | 持っていると、その進化ラインになかったフォルムで生まれたポケモンごとにふしぎなアメ1個 |
| **すいせいのかけら** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/comet-shard.png" width="28" height="28" alt="すいせいのかけら"> | メテノの7つのコア | ふしぎなアメ5個 |
| **くれないのミツ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/red-nectar.png" width="28" height="28" alt="くれないのミツ"> | オドリドリの4スタイル | ふしぎなアメ3個 |
| **さらさらいわ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/smooth-rock.png" width="28" height="28" alt="さらさらいわ"> | ポワルンの4フォルム | ふしぎなアメ3個 |
| **メブキジカの四季** |  | メブキジカの4つの季節 | アンコモンのタマゴ1個 |
| **ようせいのハネ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fairy-feather.png" width="28" height="28" alt="ようせいのハネ"> | フラージェスの5色 | アンコモンのタマゴ1個 |
| **トリミアンの10のカット** |  | トリミアンの10のカット | レアのタマゴ1個 |
| **ビビヨンの20のもよう** |  | ビビヨンの20のもよう | レアのタマゴ2個 |
| **ホイップポップ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/whipped-dream.png" width="28" height="28" alt="ホイップポップ"> | マホイップの63フォルム | レアのタマゴ2個とふしぎなアメ5個 |
| **アンノーンのアルファベット** |  | アンノーンの28文字 | レアのタマゴ2個 |
| **ケンタロスの4つの品種** |  | ケンタロスの4品種（カントーとパルデアの3つ） | 持っているあいだ、そろった系統が2分の1ではなく3分の1しか生まれない（ネクロズマと合わせて5分の1） |
| **ネクロズマの4つのすがた** |  | ネクロズマの4つのすがた | 持っているあいだ、そろった系統が2分の1ではなく4分の1しか生まれない（ケンタロスと合わせて5分の1） |
| **キュレムの3つのすがた** |  | キュレムの3つのすがた | レアのタマゴ1個とふしぎなアメ5個 |
| **デオキシスの4つのすがた** |  | デオキシスの4つのすがた | レアのタマゴ1個とふしぎなアメ5個 |
| **ゲノセクトの5つのすがた** |  | ゲノセクトの5つのカセット | レアのタマゴ1個とふしぎなアメ5個 |
| **オーガポンの4つのすがた** |  | オーガポンの4つのめん | レアのタマゴ1個とふしぎなアメ5個 |
| **バドレックスの3つのすがた** |  | バドレックスの3つのすがた | レアのタマゴ1個とふしぎなアメ5個 |
| **ジガルデの3つのすがた** |  | ジガルデの3つのすがた | レアのタマゴ1個とふしぎなアメ5個 |
| **テラパゴスの3つのすがた** |  | テラパゴスの3つのすがた | レアのタマゴ1個とふしぎなアメ5個 |
| **ヒヒダルマの4つのすがた** |  | ヒヒダルマの4つのすがた | アンコモンのタマゴ1個 |
| **パンプジンの4つのすがた** |  | パンプジンの4つのサイズ | アンコモンのタマゴ1個 |
| **イキリンコの4つのすがた** |  | イキリンコの4つの羽の色 | アンコモンのタマゴ1個 |
| **ミノマダムの3つのすがた** |  | ミノマダムの3つのミノ | ふしぎなアメ3個 |
| **ルガルガンの3つのすがた** |  | ルガルガンの3つのすがた | ふしぎなアメ3個 |
| **ウッウの3つのすがた** |  | ウッウの3つのすがた | ふしぎなアメ3個 |
| **シャリタツの3つのすがた** |  | シャリタツの3つのすがた | ふしぎなアメ3個 |

### ジムバッジ

すべてのバッジには**世代ごとに1つの地方**があります。その地方のそのタイプのポケモンをすべて図鑑に登録すると完成し、**トレーナー**タブの**実績**で受け取れます(バッジのカードごとに9つの地方が受け取り済み・受け取り可能・進行中で表示されます)。受け取った地方ごとに、そのタイプに弱いポケモンが2.5%早く育つので、9つの地方すべてで22.5%です。カントーにはあくタイプのポケモンがいないため、あくのバッジは8つの地方(20%)です。複数のバッジに弱いポケモンには効果が重なります。地方ができる前に受け取ったバッジはカントー(あくはジョウト)の地方として数えられます。 バッジはアルセウスにそのタイプのプレートも与えます。アルセウスはノーマルフォルムで生まれ、図鑑に登録されると、地方を1つでも受け取ったバッジごとにそのタイプのフォルムが解放されます(クリムゾンバッジでほのおのアルセウス)。図鑑のフォルム一覧で、フォルムごとに必要なバッジを表示します。

| バッジ | スプライト | タイプ | 地方ごとのポケモン | 効果を受けるポケモン |
| :--- | :---: | :---: | :--- | :--- |
| **グレーバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/1.png" width="28" height="28" alt="グレーバッジ"> | いわ | カントー 11 · ジョウト 7 · ホウエン 12 · シンオウ 7 · イッシュ 10 · カロス 8 · アローラ 5 · ガラル 6 · パルデア 8 | ほのお、こおり、ひこう、むし |
| **ブルーバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/2.png" width="28" height="28" alt="ブルーバッジ"> | みず | カントー 32 · ジョウト 18 · ホウエン 28 · シンオウ 14 · イッシュ 17 · カロス 9 · アローラ 13 · ガラル 11 · パルデア 12 | ほのお、じめん、いわ |
| **オレンジバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/3.png" width="28" height="28" alt="オレンジバッジ"> | でんき | カントー 9 · ジョウト 8 · ホウエン 4 · シンオウ 7 · イッシュ 11 · カロス 3 · アローラ 6 · ガラル 9 · パルデア 12 | みず、ひこう |
| **レインボーバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/4.png" width="28" height="28" alt="レインボーバッジ"> | くさ | カントー 14 · ジョウト 10 · ホウエン 17 · シンオウ 14 · イッシュ 20 · カロス 9 · アローラ 13 · ガラル 10 · パルデア 20 | みず、じめん、いわ |
| **ピンクバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/5.png" width="28" height="28" alt="ピンクバッジ"> | どく | カントー 33 · ジョウト 4 · ホウエン 5 · シンオウ 8 · イッシュ 7 · カロス 2 · アローラ 7 · ガラル 5 · パルデア 12 | くさ、フェアリー |
| **ゴールドバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/6.png" width="28" height="28" alt="ゴールドバッジ"> | エスパー | カントー 14 · ジョウト 10 · ホウエン 20 · シンオウ 9 · イッシュ 15 · カロス 6 · アローラ 8 · ガラル 9 · パルデア 11 | かくとう、どく |
| **クリムゾンバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/7.png" width="28" height="28" alt="クリムゾンバッジ"> | ほのお | カントー 12 · ジョウト 10 · ホウエン 6 · シンオウ 5 · イッシュ 15 · カロス 8 · アローラ 8 · ガラル 7 · パルデア 10 | くさ、こおり、むし、はがね |
| **グリーンバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/8.png" width="28" height="28" alt="グリーンバッジ"> | じめん | カントー 14 · ジョウト 10 · ホウエン 13 · シンオウ 10 · イッシュ 11 · カロス 2 · アローラ 4 · ガラル 4 · パルデア 7 | ほのお、でんき、どく、いわ、はがね |
| **ウイングバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/9.png" width="28" height="28" alt="ウイングバッジ"> | ひこう | カントー 19 · ジョウト 19 · ホウエン 12 · シンオウ 14 · イッシュ 18 · カロス 8 · アローラ 8 · ガラル 5 · パルデア 6 | くさ、かくとう、むし |
| **インセクトバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/10.png" width="28" height="28" alt="インセクトバッジ"> | むし | カントー 12 · ジョウト 10 · ホウエン 14 · シンオウ 9 · イッシュ 18 · カロス 3 · アローラ 11 · ガラル 8 · パルデア 7 | くさ、エスパー、あく |
| **レギュラーバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/11.png" width="28" height="28" alt="レギュラーバッジ"> | ノーマル | カントー 22 · ジョウト 15 · ホウエン 18 · シンオウ 17 · イッシュ 17 · カロス 8 · アローラ 12 · ガラル 8 · パルデア 14 | ノーマルタイプ(ノーマルに弱いタイプがないため) |
| **ファントムバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/12.png" width="28" height="28" alt="ファントムバッジ"> | ゴースト | カントー 3 · ジョウト 1 · ホウエン 6 · シンオウ 8 · イッシュ 9 · カロス 8 · アローラ 8 · ガラル 9 · パルデア 13 | エスパー、ゴースト |
| **ショックバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/13.png" width="28" height="28" alt="ショックバッジ"> | かくとう | カントー 8 · ジョウト 3 · ホウエン 7 · シンオウ 7 · イッシュ 15 · カロス 4 · アローラ 10 · ガラル 8 · パルデア 11 | ノーマル、こおり、いわ、あく、はがね |
| **スチールバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/14.png" width="28" height="28" alt="スチールバッジ"> | はがね | カントー 2 · ジョウト 4 · ホウエン 9 · シンオウ 10 · イッシュ 12 · カロス 4 · アローラ 8 · ガラル 5 · パルデア 11 | こおり、いわ、フェアリー |
| **アイスバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/15.png" width="28" height="28" alt="アイスバッジ"> | こおり | カントー 5 · ジョウト 5 · ホウエン 6 · シンオウ 6 · イッシュ 7 · カロス 4 · アローラ 1 · ガラル 7 · パルデア 7 | くさ、じめん、ひこう、ドラゴン |
| **ライジングバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/16.png" width="28" height="28" alt="ライジングバッジ"> | ドラゴン | カントー 3 · ジョウト 1 · ホウエン 9 · シンオウ 6 · イッシュ 10 · カロス 9 · アローラ 7 · ガラル 11 · パルデア 14 | ドラゴン |
| **あくバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/59.png" width="28" height="28" alt="あくバッジ"> | あく | ジョウト 6 · ホウエン 10 · シンオウ 7 · イッシュ 16 · カロス 5 · アローラ 2 · ガラル 10 · パルデア 13 | エスパー、ゴースト |
| **フェアリーバッジ** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/48.png" width="28" height="28" alt="フェアリーバッジ"> | フェアリー | カントー 5 · ジョウト 8 · ホウエン 5 · シンオウ 2 · イッシュ 2 · カロス 13 · アローラ 12 · ガラル 8 · パルデア 9 | かくとう、ドラゴン、あく |

</details>

<h2><img src="assets/readme/h-dungeons-ja.png" height="40" alt="ダンジョン"></h2>

<p align="center"><img src="assets/readme/dungeons-ja.webp" width="62%" alt="アリーナで1対1で見直すバトルと、わざの記録。隣には、階とチームが見えるおつきみやま探検中のホーム。"></p>

卒業したポケモンでチームを組みます。それぞれにルールがある5段階、13のダンジョンのひとつに送ると、使ったトークンがチームを1階ずつ進めます。バトルはゲームと同じタイプとダメージのルールで自動で進み、すべて見直せます。今日のダンジョンと今週のダンジョンではメガ、ゲンシ、キョダイマックスのすがたを勝ち取り、ダンジョンごとにひみつの伝説がいて、最後にはアルセウスが待っています。

<details>
<summary><b>ダンジョンのルール</b>のすべて</summary>
<br>

卒業したポケモンが、もう一度旅に出られます。5つのランク、13のダンジョンが、それぞれのルール（1つの地方だけ、伝説禁止、御三家だけなど）でチームを受け入れ、次のランクは前のランクのダンジョンをすべてクリアすると開きます。図鑑ページでポケモンごとに4つのわざを選んで（またはダンジョンのタイプとボスを狙うおすすめのわざのままにして。今日と今週のダンジョンは決まったボスを狙います。おまかせ編成もボスを考えます）チームを送り出すと、使ったトークンがチームを1階ずつ進め、その間は育てているポケモンの成長が止まります。チームがきんきゅう回復の答えを待つあいだだけは、また育ちます（チームが戻るまでタマゴ、進化の石、ふしぎなアメも使えません）。バトルは1対1で（たおれるとすぐに次のポケモンが出て、新しい相手が出るとその相手にもっと強いポケモンと交代します）ゲームのタイプ、能力、ダメージのルールどおりに自動で進み、ログや最近の30件をまるごと残すたんけんの記録から、ステージのように見返せます。ステージでは自分のポケモンがゲームと同じく後ろ姿で映ります（後ろ姿のレンダーがない一部のフォルムは正面のまま）。3階ごとにサイコロが道を決め、きけんな道は次のサイコロまでバトルとわなが増えます。T2からは、次の階をとばすひみつの通路や、たからばこのあるかくし部屋が見つかることがあります。アーティファクトも効きます：みんなへの成長ボーナス、ダンジョンのタイプに合うもの、そのタイプが弱いバッジで各階が安くなります（成長と同じく足し算）。最下層にはボスが待っています：倒すと、アプリが手持ちのいちばん良いボールを自動で投げ、捕まえるとそのタマゴがもらえます（マスターボールは伝説のボスにだけ、チーム画面でチェックしたときだけ）。すでに持っているボスはかわりにダンジョンのレア度のタマゴをくれます。伝説のボスはタマゴを一度だけくれ（持っていれば色違いで、色違いも持っていれば伝説のタマゴ）、そのあとは戦利品だけです。そのポケモンは200Mトークンで卒業し（ふつうの伝説は600M）、卒業するまで入れ替えられません。T2からは宝箱からもタマゴが出ます。負けても途中で出ても、通った階の戦利品は残ります。アルセウスは最後のダンジョン、はじまりのまの奥で待っています。はじまりのまはT4と同じくでんせつのカギ1つで入れ、チームにはメガかゲンシのすがた1匹、キョダイマックス1匹、色違い4匹が必要で（すがたは色違いでなくてもかまいません）、アルセウスはほかの伝説のボスより少し弱く、1回投げるごとに3回に1回捕まえられます（マスターボールなら必ず捕まります）。一度捕まえるまではどのタマゴからも生まれません。捕まえたあとはほかの伝説と同じようにタマゴからも生まれ、色違いも狙えます。戦利品（きのみ、げんきのかけら、ボール、個体値を31にするカプセル、T2からミント、ふしぎなアメ、タマゴ）はバッグに入り、アーティファクトのダンジョンメダルは、ダンジョンに初めて勝つたびにごほうびをくれます。探検は一度に1つで、メニューバーに階層と、手が必要なときは「!」が出ます。**マイチーム**にポケモン6匹とわざを決めておけば、どのチーム画面もそこから始まり、ダンジョンごとのページでやせいのポケモン、戦利品とその確率、これまでの探検が見られ、タイプ相性表もあります。

T3のダンジョンにひとつ勝つと**今日のダンジョン**（8階、200Mトークン、1日1回）が、T4に勝つと**今週のダンジョン**（12階、1日1回、ボスは1週間同じで、倒したら月曜日まで待ちます）が開きます。ボスは、卒業させたけれどまだ持っていないポケモンのバトルのすがたです：今日はメガシンカ、今週はキョダイマックス、ゲンシカイキ、でんせつのメガシンカ。倒すとそのすがたはずっと自分のもの：図鑑とすべてのすがたの数に入り、捕獲ログに1行で残り、その種類の卒業したポケモンがチーム画面で選んでそのすがたで戦えます。バトルのすがたメダルは5、15、30、60、100、すべてでごほうびをくれます。

ダンジョンにはそれぞれひみつのボスもいます。その土地の伝説か幻のポケモンが、100回に1回ボスの代わりに現れ、つかまえるとそのひみつのタマゴをくれます。ねがいのかたまりは、その日の挑戦の前に今日のダンジョンか今週のダンジョンのボスを入れ替えます。キョダイマックスのすがたはキョダイマックスできるポケモンだけがまとえ、まとうポケモンがいないまま勝ち取ったバトルのすがたは、すがたのタマゴを連れてきます。たからのちずで開くアルフのいせきは、まだ持っていない伝説か幻のポケモンを引きます。

悪の組織（スカル団、マグマ団、アクア団、ギンガ団、ロケット団）は、盗んだものを持っている間それぞれのアジトを開きます。同じ段階のダンジョンの半分の長さで、最後にはボスとポケモン3匹、その奥にボスの宝箱があります（サカキの宝箱にはごくまれにアーマードミュウツーが入っています。あなたのミュウツーがダンジョンでまとえるすがたです）。

</details>

<h2><img src="assets/readme/h-fusions-ja.png" height="40" alt="フュージョン"></h2>

<p align="center"><img src="assets/readme/fusions-ja.webp" width="72%" alt="リザードンとゲンガーが自分のピクセルにほどけ、二重らせんを描いてから二匹のフュージョンに組み直され、カメラが引いてそのフュージョンがフュージョンの壁の一マスになります。となりはフュージョン図鑑。"></p>

Tokedex 3 には**フュージョン**があります。ポケモン2匹がひとつになった姿で、Pokémon Infinite Fusion のアーティストたちが
描いた 251,001 通りです。図鑑の半分(513種)を卒業すると、ホームでタマゴからフュージョンが生まれるように選べます。
育てている方はいつも通り進化し、パートナーはそのままです。フュージョンは3倍速く孵化して卒業し、独自のタイプと能力で
ダンジョンで戦い、専用のフュージョン図鑑を埋めていきます。スーパーいでんしのくさびで好きなフュージョンを作り、
いでんしリバーサーで2匹を入れ替え、フュージョンアメで育てます。グレンじまのけんきゅうじょは、フュージョンのポケモンと
伝説のフュージョンのボスがいるダンジョンです。フュージョンの実績6つが、ミュウのDNA やミュウツーのいでんしなどの
アーティファクトをくれます。アップデートすると短い紹介が開き、スイッチ横の i でもう一度見られます。

<h2><img src="assets/readme/h-world-ja.png" height="40" alt="悪の組織、イベント、運"></h2>

<p align="center"><img src="assets/readme/world-ja.webp" width="87%" alt="ホームでふしぎなアメを盗むマグマ団、今日の箱が待つアドベントカレンダー、スコア91の運の画面。"></p>

- **悪の組織**が1日1回、8:00から17:30の間にバッグのアイテムをひとつ盗みます。チームで追いかけるか、あとでアジトで取り返しましょう。ロケット団は決してつかまりません。
- **イベント**：12月のアドベントカレンダー、クリスマス、お正月、バレンタインデー、ポケモンデー、イースター、ハロウィン、季節ごと、初めての捕獲の記念日ごとのタマゴ、誕生日のプレゼントのタマゴ、そしてそのすべてのカレンダー。
- **運**：孵化、色違い、個体値、ダンジョンの収穫を、まったく同じ抽選をしたトレーナー10,000人と比べます。

<h2><img src="assets/readme/h-mac-ja.png" height="40" alt="Mac の上で"></h2>

<p align="center"><img src="assets/readme/desk.webp" width="60%" alt="メニューバーの項目の4つの姿（次の段階までのトークンとショップのトークン、今日のトークンと Claude の上限、今日のトークンとコスト、ポケモンだけ）と、その下で動くフローティングのハクリュー。"></p>

- **メニューバー**には、動く、止まった（または隠した）ポケモンの横に選んだ数字が出ます：次の段階までのトークンとショップのトークン、または今日のトークン、コスト、ゲージの色の上限。
- **フローティングペット**はポケモンをデスクトップに48〜384 pxで置きます。マウスを乗せると今日の使用量、クリックで Tokedex が開き、上限の通知は頭上に吹き出しで出ます。
- **設定**は8言語（英語、韓国語、日本語、スペイン語、フランス語、ポルトガル語、ドイツ語、ロシア語）に対応し、バックアップ、セーブの書き出しと読み込み、Keychain 関連のスイッチをすべて備えています。

<p align="center"><img src="assets/readme/mac-ja.webp" width="59%" alt="設定：言語、代表ポケモン、誕生日、オーキド博士のアドバイス、更新間隔、アニメーション。詳細：claude.ai セッションキー、Keychain のスイッチ、追加の Claude アカウント。"></p>

<details>
<summary><b>そのほかのすべて</b></summary>
<br>

**追跡**

- **ツールごとのタブ**：ツールが2つ以上あれば、小さなタブで詳細と上限を切り替えます。今日の合計はまとめたままです。
- **モデル別の内訳**：ひとつのセッションログに複数のモデルが流れる場合（Pi）、実際のモデル id で分け、大きい順に出します。
- **ひと目で読める上限**：リセットのカウントダウンに時刻も出て、パーセントは右端にそろい、6段階の色がペースを示します。メニューバーでも同じです。
- **消費ペースの予測**：いまのペースで現在の5時間ウィンドウがいつ100%に届くか。
- **複数の Claude アカウント**：自分の設定フォルダ（`CLAUDE_CONFIG_DIR`）を使う Claude Code のログインごとに、公式の上限の下にタブができ、ゲージ、ふしぎなアメ、通知、今日／今月のトークンを別々に持ちます。`~/.claude-*` フォルダと export された `CLAUDE_CONFIG_DIR` は自動で見つかり、ほかのフォルダは設定 → 詳細で追加します。メニューバーのパーセント、パートナーの気分、予測は最後に使ったアカウントに従います（設定 → 一般 → 追跡する Claude アカウント）。
- **claude.ai セッションキー**：設定 → 詳細にアカウントごとに貼り付けると、保存した瞬間に検証されます。以後の上限は Keychain なしで claude.ai から直接届き、自動更新が新しく保ちます。
- **追加スキャンフォルダ**：ツールごと、カンマか改行区切り、`*` ワイルドカード、いま一致するフォルダ数をその場で表示。既定の場所に加わるだけで、置き換えはしません。
- **障害バナー**：Claude と OpenAI の状態ページの障害をポップオーバーに表示します（オフにできます）。
- **再接続時の更新**：ネットワークが戻ると使用量と上限を読み直します。

**育成**

- **みんな同じ成長ペース**：成長のしきい値とショップの価格は基本の表の10分の1です。すでに卒業させた系統から生まれたポケモンは2倍速く育ち、どうぐとバッジの成長ボーナスは足し算され（+25%と+25%で+50%）、繰り返しボーナスがその合計に掛かります。ホームのボーナスのページがひとつずつ示し、成長バーにマウスを乗せると正確なトークンが出ます。
- **ふしぎなアメ、ミント、おうかん**：アメを成長のプレビューつきでまとめて使い、ミントで卒業したポケモンのせいかくを引き直し、ダンジョンで手に入るぎんのおうかんときんのおうかんで個体値を31に上げます。
- **色違い**：色違いは進化しても色を保ち、メニューバー、ホーム、図鑑のどこでもその色で表示され、専用の通知が届きます。
- **新しいすがた、重複のバッジ**：系統になかったすがたで生まれたポケモンはそう知らせ、100%重複なら新しく得るものがないので、送り出しても失うものはありません。
- **すがた**：個体のすがたは進化に引き継がれ、セーブと書き出しに残り、メニューバーに固定できます。[すがたの一覧](docs/reference/pokemon-forms.md)を参照してください。
- **お気に入り**：図鑑のページのハート、そして図鑑、捕獲ログ、チーム画面の ♥ フィルター。
- **代表ポケモン**：持っている種やすがたを、育てているポケモンとは別にメニューバーとフローティングペットに固定します。
- **画像としてコピー**：育てているポケモンのカード、運の画面、ダンジョンのカードを画像でコピーして、会話に貼り付けられます。
- **オーキド博士のアドバイス**（ショップ）：次に買うもの、残すもの、送り出すもの、そしてトークンをかける価値のあるダンジョン。設定でオフにできます。

**アプリ**

- **メニューバーのショートカット**：右クリックか Control+クリックで今日のまとめ、更新、図鑑、設定、フローティングペットの表示、終了。ポップオーバー下部の目のボタンは、会議のためにメニューバーのポケモンを隠します。
- **アニメーションの品質**：省電力（既定）、バランス、なめらか。メニューバーのスプライトとフローティングペットで共通です（後の2つはアイドル時 CPU 実測約1.8%と5.1%）。低電力モードでは省電力を保ちます。
- **ローカルのセーブバックアップ**：自動スナップショット、破損からの復旧、設定の復元画面。セーブをファイルに書き出して、別の Mac で読み込めます。
- **最新情報**：新聞のボタンがすべての変更をアップデートごとに、新機能、改善、修正に分けて並べます。アップデートのあとは、前回から変わったことをバナーで知らせます。
- **アイデア**：電球のボタンでアイデアやバグをこのリポジトリの Issue として送ります。GitHub CLI（`gh`）にサインインしていればアプリが直接投稿し、そうでなければ入力済みのままブラウザで開きます。アプリはトークンを持ちません。
- **アプリ内アップデート**：ワンクリック。現在のバージョンは設定に表示されます。
- **メニューバーの探検**：チームが探検している間、メニューバーに階（「3/8」）が出て、チームが呼ぶと「!」が出ます。

</details>

<sub>このページの画面はすべて、サンプルのセーブとサンプルの使用量で描いたアプリ自身の画面で、動画は1枚ずつ描いています（<code>Tests/TokedexTests/ReadmeShotsTests.swift</code>）。まわりのピクセルアートは <code>scripts/readme/</code> が描きます。</sub>

<h2><img src="assets/readme/h-install-ja.png" height="40" alt="インストール"></h2>

macOS 14 以降、Apple Silicon または Intel。

### Homebrew

```bash
brew tap killianhzr/tap
brew trust --cask killianhzr/tap/tokedex
brew install --cask killianhzr/tap/tokedex
```

Homebrew 7 は公式リポジトリ以外の cask を、信頼すると伝えたあとでしかインストールしません。2 行目がそれです。その後のアップデートはアプリが自分で行います。

### ダウンロード

[最新リリース](https://github.com/killianhzr/Tokedex/releases/latest) から `Tokedex.zip` をダウンロードして展開し、`Tokedex.app` をアプリケーションフォルダに移します。初めて開くときに macOS が止めた場合（macOS 15 以降）は、**システム設定 → プライバシーとセキュリティ**を開き、Tokedex の横の**このまま開く**を選んでください。

### ソースからビルド

Xcode 16 以降。

```bash
git clone https://github.com/killianhzr/Tokedex.git && cd Tokedex
./scripts/build-app.sh       # Tokedex.app をビルドして /Applications に入れます
swift test                   # テスト
```

アップデートはアプリの中でワンクリックで届きます。

<h2><img src="assets/readme/h-privacy-ja.png" height="40" alt="プライバシー"></h2>

使用量のログ、プロンプト、プロジェクトのパスが Mac の外に出ることはありません。ただし、ポケモンのデータとスプライト、サインインしているツールの公式の上限、各プロバイダーの状態ページ、アップデートの確認のためにインターネットに接続します。

<details>
<summary><b>データソース</b>：アプリが読むすべてのファイルとホスト</summary>
<br>

| ソース | 用途 | 備考 |
|---|---|---|
| `~/.claude/projects/**/*.jsonl`、`<設定フォルダ>/projects/**/*.jsonl` | Claude Code daily/blocks/weekly/monthly | 直接読み取り；メッセージ id で重複排除；増分キャッシュ |
| `~/.claude.json`、`~/.claude-*/.claude.json` | Claude アカウント：ログイン中の設定フォルダとアカウント名 | `oauthAccount` ブロックのみ使用；エクスポートされた `CLAUDE_CONFIG_DIR` と設定 → 詳細のフォルダも対象 |
| `~/.claude/history.jsonl`、`<設定フォルダ>/history.jsonl` | アカウントごとの Claude トークン；最後に使ったアカウント | セッション id とプロンプト時刻のみ読み取り、プロンプト本文は読みません；追加された行だけを読み取り |
| `~/.gemini/tmp/**/chats/*.json(l)` | Gemini CLI daily/monthly | セッションレコード（メッセージ別 `tokens`）；週間 = daily 合算 |
| `~/.gemini/antigravity/conversations/*.db`<br>`~/.gemini/antigravity-cli/conversations/*.db`<br>`~/.gemini/antigravity-ide/conversations/*.db` | Antigravity daily/blocks/weekly/monthly | SQLite 読み取り専用；Cascade protobuf blob の呼び出し単位の使用量；Antigravity 2.0/Core, CLI, IDE をサポート；Gemini には合算しない独立プロバイダ；サブスクのためコストは推定しない |
| `~/.codex/sessions/**/*.jsonl` | Codex daily/monthly | `token_count` イベント；週間 = daily 合算 |
| `~/.local/share/opencode/opencode.db` | OpenCode daily/blocks/weekly/monthly | SQLite 読み取り専用；レガシー `storage/message` JSON にも対応 |
| `~/.hermes/state.db` | Hermes Agent daily/blocks/weekly/monthly | SQLite 読み取り専用；セッショントークン合計と保存済みコスト |
| `~/Library/Application Support/Cursor/User/globalStorage/state.vscdb` | Cursor daily/blocks/weekly/monthly | SQLite 読み取り専用のフォールバック（`cursorDiskKV` バブルエントリの `tokenCount`）；サインイン時は `cursor.com` ダッシュボード API が主ソース（プライバシー参照） |
| `cursor.com`（ダッシュボード API） | Cursor daily/blocks/weekly/monthly | 非公式 JSON endpoint（`get-filtered-usage-events`）；セッションは `state.vscdb` の `cursorAuth/accessToken` または `CURSOR_SESSION_TOKEN`；プロバイダー更新のたびに再取得；ネットワーク失敗時はアカウント単位に分離された最大6時間以内のディスクキャッシュで代替；`CURSOR_USAGE_API=0` で無効化 |
| `opencode.ai`（OpenCode Go 使用量 API） | OpenCode Go 公式の5時間／週間／月間の使用率 | opencode.ai コンソールが使う非公式 JSON エンドポイント（`/zen/go/v1/usage`）；`opencode.db` の `credential` テーブルにある OpenCode Go API キー（なければ `auth.json`）を Bearer で使用；Go キーがある場合のみ呼び出し、失敗時は上限のみ非表示 |
| `cli-chat-proxy.grok.com`（Grok 課金 API） | Grok 公式のクレジット上限（現在の期間） | Grok CLI の `/usage` 画面が使う非公式 JSON エンドポイント（`/v1/billing?format=credits`）；`$GROK_HOME/auth.json`（既定 `~/.grok`）のアクセストークンを Bearer で使用；トークンを自分では更新しないため、ログイン期限切れ時は Grok を一度実行するよう案内；失敗時は上限のみ非表示 |
| `api2.cursor.sh`（ダッシュボード上限 API） | Cursor 公式の月間 included usage | Connect RPC `GetCurrentPeriodUsage`；`state.vscdb` または `CURSOR_SESSION_TOKEN` の Bearer JWT；usage events と同じ無効化スイッチ |
| `~/.grok/sessions/**/updates.jsonl` | Grok Build CLI daily/blocks/weekly/monthly | `turn_completed` レコード（ターン単位の `usage`、サーバー報告のコスト）；`$GROK_HOME` を設定していればそのパス；サブエージェントのセッションは親ターンに合算済みのため除外 |
| `~/.copilot/session-store.db` | Copilot CLI daily/blocks/weekly/monthly | SQLite 読み取り専用；`assistant_usage_events` の1行が API 呼び出し1回；`$COPILOT_HOME` を設定していればそのパス；`input_tokens` にキャッシュ分が含まれるため cache read/write を差し引いて集計；premium request 課金のためコストは推定しない |
| `~/Library/Application Support/kiro-cli/data.sqlite3`<br>`~/.kiro/sessions/cli/*.jsonl`<br>`~/.kiro/sessions/<ws>/<session>/messages.jsonl` | Kiro CLI daily/blocks/weekly/monthly | 2.20 以前の SQLite と 2.20+ / `--v3` の JSONL。どちらも実トークン数を記録しないため、input は毎ターン再送される累積会話テキストをバイト÷4 で**推定**。`usage_summary` のクレジットは USD に換算しない。`/clear`・圧縮で消えた SQLite 会話の集計済みトークンはアプリ再起動まで数え続ける。`$KIRO_CLI_HOME` と `$KIRO_HOME` に対応 |
| `~/.pi/agent/sessions/**/*.jsonl` | Pi Agent daily/blocks/weekly/monthly | 全プロジェクトの保存済み usage を直接集計；`$PI_CODING_AGENT_DIR`・`$PI_CODING_AGENT_SESSION_DIR` override 対応；output には reasoning がすでに含まれるため二重計上しない；fork のコピーは entry ID で重複排除；記録されたコストを使用 |
| `~/.omp/agent/sessions/**/*.jsonl` | omp (oh-my-pi) daily/blocks/weekly/monthly | pi 形式セッション JSONL；すべての assistant `usage` イベントを合算（巻き戻した分岐も請求済みトークン）し、サブエージェントのセッションファイルも親に折り込まれないため合算対象；`$OMP_CODING_AGENT_DIR` を尊重；イベントごとの `cost` が記録されていればそのまま信頼；`bridge/` 以下の変換コピーは原本側で集計済みのため除外 |
| `~/.omo/agent/sessions/**/*.jsonl`<br>`~/.senpi/agent/sessions/**/*.jsonl` | omo (senpi) daily/blocks/weekly/monthly | senpi `docs/session-format.md` の pi 形式 JSONL；assistant usage、ネストした `toolResult.usage`、compaction/branch-summary usage を合算；output には reasoning が含まれる；`cacheWrite1h` は cache write に加算；`$OMO_CODING_AGENT_DIR` と `$SENPI_CODING_AGENT_DIR` を尊重；記録された `usage.cost` は価格見積もりでありサブスクリプション請求額ではない |
| `~/.aside/u/*/state.db` | Aside daily/blocks/weekly/monthly | SQLite のターン合計を読み取り専用で集計；削除済みターンはスキャンキャッシュのリセットまで集計を保持；記録されたコストのみ使用 |
| `~/.kimi-code/sessions/**/agents/*/wire.jsonl` | Kimi Code daily/blocks/weekly/monthly | すべての `usage.record`（リクエスト単位、`turn`・`session` スコープ）をメイン・サブエージェントの wire ファイル全体で合算；`$KIMI_CODE_HOME` と Kimi デスクトップのランタイムルートを尊重；`/fork` のコピーはレコード内容で重複除去；Kimi はコストを記録しないためコストは「なし」と表示 |
| `~/.local/share/devin/cli/sessions.db` | Devin CLI daily/blocks/weekly/monthly | SQLite を読み取り専用で参照；`message_nodes` の metrics とセッションのモデルを結合；input とキャッシュの各トークンは別集計；同じセッションの分岐コピーは message ID で重複除去；`$XDG_DATA_HOME` と追加スキャンフォルダに対応；コストは推定しない |
| Keychain（`Claude Code-credentials`、ほかの設定フォルダごとに `Claude Code-credentials-<hash>`）/ `<設定フォルダ>/.credentials.json` → `api.anthropic.com` | アカウントごとの Claude 公式 5h/週間 % | 非公式 endpoint；Keychain は**更新ボタンを押した時のみ**読み取り：自動更新では読みません |
| `codex app-server` | Codex 公式 5h/週間 % | ローカル子プロセス；アカウント snapshot のみ、モデル turn なし |
| [PokéAPI](https://pokeapi.co/)：`pokeapi.co`, `graphql.pokeapi.co` | ポケモンの種・能力値・特性・技・進化 | ランタイム取得；ローカルキャッシュ、バンドルしない |
| `raw.githubusercontent.com/PokeAPI/sprites` | ポケモン・アイテムのスプライト | ランタイム取得；Application Support にキャッシュ、バンドルしない |
| `status.claude.com`, `status.openai.com` | プロバイダ障害バナー | statuspage の要約；表示専用：設定でオフにできます |
| `api.github.com` | アップデート確認 | 最新リリースのタグ；起動時とポップオーバーを開いた時 |
| `github.com`（リリースのダウンロード） | アップデート | 署名済みの `Tokedex.zip`、アップデートを押した時のみ |

ログが**上記の既定パスの外**にある場合は、**設定 → 詳細 → 追加スキャンフォルダ**にそのフォルダを追加します。先にプロバイダーを選んでください：フォルダはそのプロバイダーだけが解析するので、Gemini 欄に Claude のログを指定するとトークンの帰属が壊れます。追加フォルダは既定の場所に*足すだけ*で、置き換えません。

</details>

<details>
<summary><b>プライバシー & 権限</b>のすべて</summary>
<br>

- **オンデバイス優先。** トークン使用量はローカルの Claude Code・Codex・Gemini CLI・Antigravity・OpenCode・Hermes Agent・Cursor・Grok CLI・Copilot CLI・Kiro CLI・Pi Agent・omp・omo・Aside・Kimi Code・Devin CLI データから直接読み取ります。使用量のアップロードも、モデルの推論実行も行いません。アカウントごとに Claude の使用量を分けるため、各設定フォルダの `history.jsonl` からはセッション id とプロンプト時刻だけを読み取ります。プロンプト本文は読まず、Mac の外にも送りません。
- **外部リクエスト。** 本アプリは完全オフラインではありません。16のホストに接続します：`pokeapi.co`・`graphql.pokeapi.co`（種・進化）、`raw.githubusercontent.com`（スプライト）、`api.anthropic.com`（Claude 公式の上限）、`claude.ai`（設定で claude.ai セッションキーを保存した場合の Claude 公式の上限：そのキーのみ、プロンプトやプロジェクトのパスは送りません）、`cursor.com`（ローカルで Cursor にサインインしている場合の Cursor 使用量サマリー：セッション資格情報のみ、プロンプトやプロジェクトのパスは送りません）、`api2.cursor.sh`（Cursor 公式の月間 included usage：Bearer JWT のみ、IDE ログインと同じ資格情報）、`opencode.ai`（ローカルに OpenCode Go キーが接続されている場合の OpenCode Go 公式上限：API キーのみ）、`cli-chat-proxy.grok.com`（Grok CLI にログインしている場合の Grok 公式クレジット上限：アクセストークンのみ）、`cloudcode-pa.googleapis.com`・`daily-cloudcode-pa.googleapis.com`（Antigravity 公式の上限）と `oauth2.googleapis.com`（トークン更新）、`status.claude.com`・`status.openai.com`（障害バナー：設定でオフ可）、`api.github.com`（アップデート確認）、`github.com`（アップデートを押した時にダウンロードするアップデート本体）。**いずれのリクエストにも使用量ログ・プロンプト・プロジェクトのパスは含まれません**：送られるのはリクエストそのものだけです（Cursor は Web ダッシュボードと同様に、自分の使用量の行を取得するためセッション Cookie を送信します）。
- **Keychain（任意）。** Claude OAuth 資格情報は**更新ボタンを押した時のみ**読み取ります（設定、またはポップオーバーの上限行）。自動更新では Keychain に触れないためパスワードのプロンプトは表示されず、`~/.claude/.credentials.json` があれば毎回読み直すので、`/login` でアカウントを切り替えても更新ボタンなしで追従します。トークンはメモリ上にのみ保持し、**アプリ自身の Keychain 項目は作成しません。** 資格情報ファイルが無い場合、上限はキャッシュされたトークンが期限切れになるか更新するまで以前の値のままです。設定でオフにすると上限セクションが非表示になります。Claude アカウントが複数ある場合、更新時にほかの設定フォルダの項目もフォルダごとに1回読み取り、プロンプトを拒否すると残りは尋ねません。
- **ポケモンのデータとアセット** はランタイムに PokéAPI から取得し、`~/Library/Application Support/Tokedex/` にのみキャッシュされます。生成された個体値（IV・性別・特性・覚えている技など）は値が変わらないよう、ローカルのパートナーセーブに保存されます。アプリのバイナリおよびリリース成果物にポケモンのアセットは含まれません。

</details>

<h2><img src="assets/readme/h-license-ja.png" height="40" alt="ライセンス & 免責"></h2>

**MIT**：[LICENSE](LICENSE) を参照。MIT は本プロジェクトの**オリジナルソースコードのみ**を対象とし、アプリを通じてアクセスされる第三者の商標・アートワーク・データに関する権利を付与するものではありません。

Tokedex は**非公式・非商用のファンプロジェクト**です。**任天堂、ゲームフリーク、クリーチャーズ、株式会社ポケモンとの提携・推奨・後援・承認はありません。**「ポケモン（Pokémon）」および関連する名称・キャラクター・画像は、各権利者の商標および著作物であり、本プロジェクトはポケモンの知的財産に対する所有権や権利を一切主張しません。

- **アプリのバイナリおよびリリース成果物にポケモンのアセットは含まれません。** ポケモンの種族データおよびスプライトは、公開されている [PokéAPI](https://pokeapi.co) から**実行時に**取得され、ユーザーの端末にローカルキャッシュされます。PokéAPI 経由で提供されるスプライト画像の権利は各権利者に帰属します。
- 本リポジトリのドキュメント（スクリーンショットとアニメーション）に表示されるポケモンの画像は、アプリの機能を説明する目的でのみ使用されています。
- 本アプリは**個人的・非商用の利用に限り**無償で提供されます。
- 権利者の方で本プロジェクトに懸念がある場合は、Issue を作成するかメンテナーまでご連絡ください。速やかに対応いたします。

*本プロジェクトは、いかなる保証もなく「現状のまま」提供されます。本免責事項は法的助言ではありません。*

<h2><img src="assets/readme/h-thanks-ja.png" height="40" alt="謝辞"></h2>

Tokedex は [chattymin](https://github.com/chattymin) さんの [PokeTokenBar](https://github.com/chattymin/PokeTokenBar) を出発点にしています。その後アプリはすっかり作り直されましたが、始まりはそこでした。ありがとうございます。

フュージョンのスプライトは Pokémon Infinite Fusion のコミュニティのアーティストたちが描いたものです。それぞれの
クレジットはスプライトとともに [tokedex-fusion-sprites](https://github.com/KillianHzr/tokedex-fusion-sprites) に
残しています。ありがとうございます。
