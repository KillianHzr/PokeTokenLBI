<p align="center">
  <img src="assets/readme/banner-ko.webp" width="100%" alt="Tokedex. AI 코딩 토큰이 포켓몬으로 부화합니다. 그 아래엔 정확한 토큰 트래커. 터미널이 테스트를 고치는 동안 토큰 카운터가 올라가고, 토큰이 빨간 픽셀 알로 날아가 고리를 채우고, 알이 금 가며 물음표가 있는 검은 실루엣으로 부화합니다.">
</p>

<p align="center">
  macOS 14 이상의 메뉴바 앱입니다. 코딩 도구가 이미 남기는 로그를 읽어<br>
  토큰을 하나하나 세고 비용을 매기며, 그 토큰으로 일하는 동안 포켓몬을 키웁니다.
</p>

<p align="center">
  <a href="https://github.com/KillianHzr/Tokedex/releases/latest/download/Tokedex.zip"><img src="assets/readme/download-ko.png" width="250" alt="macOS용 Tokedex 다운로드"></a><br>
  <sub>macOS 14 이상, Apple Silicon 또는 Intel. <a href="#직접-내려받기">처음 열 때</a> · <a href="#homebrew">Homebrew</a></sub>
</p>

<p align="center">
  <a href="https://www.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-14%2B-0969da" alt="macOS 14+"></a>
  <a href="https://swift.org"><img src="https://img.shields.io/badge/Swift-6-f05138" alt="Swift 6"></a>
  <a href="#homebrew"><img src="https://img.shields.io/badge/Homebrew-cask-8957e5" alt="Homebrew cask"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-3fb950" alt="MIT license"></a>
</p>

<p align="center"><a href="README.md">English</a> · <b>한국어</b> · <a href="README.ja.md">日本語</a></p>

<h2><img src="assets/readme/h-how-ko.png" height="44" alt="어떻게 돌아가나요"></h2>

<p><img src="assets/readme/how-ko.webp" width="100%" alt="1, 평소처럼 코딩: 터미널이 로그인 테스트를 고칩니다. 2, Tokedex가 세고: 홈 화면에서 오늘 토큰이 올라가는 동안 키우던 신뇽이 망나뇽으로 진화합니다. 3, 포켓몬이 자랍니다: 알이 토큰으로 차서 부화합니다."></p>

따로 설정할 것은 없습니다. Tokedex는 Claude Code, Codex, Gemini CLI, Antigravity, OpenCode, Hermes Agent, Cursor, Grok CLI,
Copilot CLI, Kiro CLI, Pi Agent, omp, omo, Aside, Kimi Code, Devin CLI의 로컬 로그를 읽고, 나머지는 토큰이 합니다.

<details>
<summary><b>포켓몬의 한살이</b>, 숫자로</summary>
<br>

1. **부화.** [PokéAPI](https://pokeapi.co/)의 1~9세대 진화 계보(시작점 541종) 가운데 하나가 capture rate 가중으로
   태어납니다. 흔한 포켓몬은 자주, 전설은 약 220번에 1번. 부화마다 25가지 성격 중 하나와 폼이 정해지고, 아주 드물게
   **이로치**가 나옵니다.
2. **진화.** 분기를 포함한 실제 진화 트리를 따라 자랍니다. 홈은 지금 페이스로 다음 단계까지 남은 시간을 보여 줍니다.
3. **졸업.** 최종 진화가 도감에 영구히 남고(하루 2억 5천만 토큰 기준 common 약 7시간, legendary 약 2.4일), 새 알이 옵니다.

</details>

<h2><img src="assets/readme/h-tracker-ko.png" height="44" alt="모든 토큰을 셉니다"></h2>

<p align="center"><img src="assets/readme/tracker-ko.webp" width="60%" alt="공식 한도까지 내린 홈: 기본 Claude 계정의 5시간 세션이 차오르고, 두 번째 계정 탭이 열려 그쪽도 찹니다. 옆에는 한 달을 토큰 종류와 도구별로 나눈 통계 화면."></p>

- **오늘, 이번 주, 이번 달**의 토큰과 비용을 여는 순간 보여 줍니다. 도구마다 탭, 토큰 종류별과 모델별 구성.
- **공식 한도**: Claude Code, Codex, Antigravity, Cursor, OpenCode Go, Grok. 창마다 사용량, 리셋, 페이스 눈금. 여러 Claude
  계정은 저마다 탭을 갖고, 계정별 claude.ai 세션 키로 Keychain 없이 계속 갱신됩니다.
- **통계**: 한 주, 한 달, 한 해를 돌아보는 요약, 토큰이 쓰인 곳, 캐시로 아낀 양, 내 기록.

<details>
<summary><b>지원 도구</b>: 도구마다 보이는 것</summary>
<br>

| 도구 | 추적 | 공식 한도 |
|---|---|---|
| **Claude Code** | 오늘 · 5시간 블록 · 주 · 월 | ✅ 5시간 / 주간, 계정별 |
| **Codex** | 오늘 · 주 · 월 | ✅ 5시간 / 주간 |
| **Gemini CLI** | 오늘 · 주 · 월 | 없음 |
| **Antigravity** | 오늘 · 5시간 블록 · 주 · 월 | ✅ 5시간 / 주간, 모델군별 |
| **OpenCode** | 오늘 · 5시간 블록 · 주 · 월 | ✅ 5시간 / 주간 / 월간 (OpenCode Go) |
| **Hermes Agent** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **Cursor** | 오늘 · 5시간 블록 · 주 · 월 | ✅ 월간 포함 사용량 |
| **Grok Build CLI** | 오늘 · 5시간 블록 · 주 · 월 | ✅ 크레딧 한도 (주간) |
| **Copilot CLI** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **Kiro CLI** | 오늘 · 5시간 블록 · 주 · 월 | 없음 (토큰은 추정치) |
| **Pi Agent** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **omp** (oh-my-pi) | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **omo** (senpi) | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **Aside** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **Kimi Code** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |
| **Devin CLI** | 오늘 · 5시간 블록 · 주 · 월 | 없음 |

Grok은 Grok Build CLI의 로컬 세션 로그를 읽습니다. Grok Bot 클라우드 사용량과 구독 한도는 연동하지 않습니다. 기본 경로
밖에 있는 로그는 **설정 → 고급 → 추가 스캔 폴더**에서 도구별로 더할 수 있습니다. 도구를 하나 추가하는 일은 프로바이더 하나를
구현하고 등록하는 일입니다([CONTRIBUTING.ko.md](CONTRIBUTING.ko.md) 참고).

</details>

<h2><img src="assets/readme/h-pokedex-ko.png" height="44" alt="채워 가는 도감"></h2>

<p align="center"><img src="assets/readme/pokedex-ko.webp" width="69%" alt="지방별 도감: 라인이 졸업할 때마다 관동의 첫 줄들이 검은 실루엣에서 색으로 바뀝니다. 옆에는 신뇽이 망나뇽으로 진화하는 키우는 포켓몬의 카드."></p>

1,025종 전체를 지방별로. 없는 포켓몬은 내 포켓몬이 졸업할 때까지 검은 실루엣으로 남습니다. 포켓몬마다 페이지(성격, 개체값,
능력치, 기술, 도구별과 모델별 토큰이 담긴 육성 기록)가 있고, 모을 모습도 하나가 아닙니다: 리전폼, 피카츄의 코스튬 15종,
Pokémon GO의 코스튬 포켓몬 217종(달마다 한 묶음, 3억 토큰마다 코스튬 알), 던전에서 얻는 메가, 원시, 거다이맥스 형태.

<h2><img src="assets/readme/h-shop-ko.png" height="44" alt="쓴 토큰이 곧 재화"></h2>

<p align="center"><img src="assets/readme/shop-ko.webp" width="87%" alt="쓸 수 있는 토큰 25.5억과 오박사의 조언이 있는 상점, 이상한 사탕과 알이 든 가방, 진화의 돌 업적."></p>

5시간·주간 한도가 차는 만큼 요금제가 **이상한 사탕**을 줍니다. 어떤 요금제든 같은 속도이고, 한도가 없는 도구는 6,500만
토큰마다 1개를 줍니다. 그동안 쓴 토큰으로 알(확률 표시), 사탕, 민트, 이로치 부적, 던전용 볼을 삽니다. 떠돌이 상인이 매일
한 종류의 아이템을 되사 가고, 오박사가 다음에 할 일을 알려 줍니다. **업적**이 도감을 보상으로 바꿉니다: 진화의 돌 10종,
세대마다 지방이 있는 체육관 배지 18종, 전설의 유물 40종 가까이, 폼 세트, 발굴로 캐는 화석 알 15개, 지방을 다 채울 때마다
전설의 알, 그리고 메달.

<details>
<summary><b>수집 아이템 전체</b>: 진화의 돌, 유물, 폼, 배지</summary>
<br>

각 수집 아이템은 필요한 포켓몬을 도감에 등록하기 전까지 **잠겨** 있어요. 졸업시킨 포켓몬과 놓아준 포켓몬, 그리고 지금 키우는 포켓몬이 이미 도달한 단계가 모두 등록으로 인정돼요. 해금된 아이템은 모두 **트레이너** 탭의 **업적**에서 무료로 받으며, 트레이너 탭에 받을 수 있는 보상 수가 표시돼요. 업적 탭의 잠긴 카드에는 필요한 포켓몬이 표시되고, 아직 등록하지 않은 포켓몬은 회색으로 보여요. 받은 뒤에도 카드에 조건이 작게 남아요.

### 진화의 돌

돌 업적을 받으면 그 돌 **5개**가 가방의 알 아래에 들어와요. 가방은 상점처럼 정리돼요(알, 희귀 알 아래 전설의 알, 그다음 돌; 키우는 포켓몬에게 쓰는 것; 던전 아이템). 하나를 쓰면 지금 포켓몬을 즉시 놓아주고(도감에는 놓아준 기록으로 남아요) 돌의 타입이 확정으로 나오는 새 알을 받아요. 그래서 놓아줄 포켓몬이 있을 때만 쓸 수 있어요. 그 타입으로 이미 다 모은 라인은 돌 알에서 4분의 1 확률로 나오고(일반 알은 절반), 어떤 알도 방금 태어난 라인을 연달아 주지 않아요. 돌 업적은 한 번만 받을 수 있고, 돌은 상점에서 팔지 않아요.

| 돌 | 스프라이트 | 알 타입 | 해금 조건 |
| :--- | :---: | :---: | :--- |
| **리프의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/leaf-stone.png" width="28" height="28" alt="리프의돌"> | 풀 | 이상해꽃, 리자몽, 거북왕 |
| **불꽃의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fire-stone.png" width="28" height="28" alt="불꽃의돌"> | 불꽃 | 메가니움, 블레이범, 장크로다일 |
| **물의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/water-stone.png" width="28" height="28" alt="물의돌"> | 물 | 나무킹, 번치코, 대짱이 |
| **천둥의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/thunder-stone.png" width="28" height="28" alt="천둥의돌"> | 전기 | 토대부기, 초염몽, 엠페르트 |
| **태양의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-stone.png" width="28" height="28" alt="태양의돌"> | 에스퍼 | 샤로다, 염무왕, 대검귀 |
| **달의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/moon-stone.png" width="28" height="28" alt="달의돌"> | 페어리 | 브리가론, 마폭시, 개굴닌자 |
| **어둠의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dusk-stone.png" width="28" height="28" alt="어둠의돌"> | 악 | 모크나이퍼, 어흥염, 누리레느 |
| **얼음의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/ice-stone.png" width="28" height="28" alt="얼음의돌"> | 얼음 | 고릴타, 에이스번, 인텔리레온 |
| **각성의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dawn-stone.png" width="28" height="28" alt="각성의돌"> | 격투 | 마스카나, 라우드본, 웨이니발 |
| **빛의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shiny-stone.png" width="28" height="28" alt="빛의돌"> | 드래곤 | 망나뇽, 보만다, 레쿠쟈 |

앞의 아홉 개 돌은 세대 순서를 따라요: 관동부터 팔데아까지, 돌마다 한 지방의 최종 스타팅 포켓몬 셋을 요구해요.

### 전설의 유물

**트레이너** 탭의 **업적**에서 한 번 받으면 가방에 있는 동안 효과가 계속 적용돼요.

| 유물 | 스프라이트 | 해금 조건 | 효과 |
| :--- | :---: | :--- | :--- |
| **천공의피리** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/azure-flute.png" width="28" height="28" alt="천공의피리"> | 같은 전설의 포켓몬을 두 번 졸업 | 전설의 포켓몬이 2배 자주 태어나요 |
| **은빛날개** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/silver-wing.png" width="28" height="28" alt="은빛날개"> | 프리져, 썬더, 파이어 | 알 부화에 필요한 토큰이 절반으로 줄어요 |
| **오래된해도** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-sea-map.png" width="28" height="28" alt="오래된해도"> | 뮤츠, 뮤 | 토큰 사용으로 얻는 성장 +20% |
| **투명한방울** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/clear-bell.png" width="28" height="28" alt="투명한방울"> | 라이코, 앤테이, 스이쿤 | 희귀 등급 포켓몬이 25% 더 빨리 성장해요 |
| **무지갯빛날개** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rainbow-wing.png" width="28" height="28" alt="무지갯빛날개"> | 루기아, 칠색조 | 상점의 모든 구매 25% 할인 |
| **화산의돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/magma-stone.png" width="28" height="28" alt="화산의돌"> | 레지락, 레지아이스, 레지스틸 **또는** 레지에레키, 레지드래고 **또는** 화석 포켓몬 아무거나 4마리¹ **또는** 히드런, 그란돈 | 이미 졸업시킨 라인의 성장 요구량 25% 감소 |
| **마음의물방울** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/soul-dew.png" width="28" height="28" alt="마음의물방울"> | 라티아스, 라티오스 | 이상한 사탕 경험치 +50% |
| **초록구슬** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/jade-orb.png" width="28" height="28" alt="초록구슬"> | 가이오가, 그란돈, 레쿠쟈 | 알 추가 20% 할인 |
| **그라시데아꽃** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/gracidea.png" width="28" height="28" alt="그라시데아꽃"> | 유크시, 엠라이트, 아그놈 | 진화할 포켓몬이 첫 단계에서 25% 빨리 자라요 |
| **백금옥** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/griseous-orb.png" width="28" height="28" alt="백금옥"> | 디아루가, 펄기아, 기라티나 | 고스트·드래곤타입 포켓몬이 30% 더 빨리 성장해요 |
| **리버티티켓** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/liberty-pass.png" width="28" height="28" alt="리버티티켓"> | 코바르온, 테라키온, 비리디온, 케르디오 중 3마리 | 아직 졸업시킨 적 없는 라인의 성장 요구량 25% 감소 |
| **비추는거울** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reveal-glass.png" width="28" height="28" alt="비추는거울"> | 토네로스, 볼트로스, 랜드로스, 러브로스 중 3마리 | 이로치 확률 2배 (이로치 부적과 중첩) |
| **유전자쐐기** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/dna-splicers.png" width="28" height="28" alt="유전자쐐기"> | 레시라무, 제크로무, 큐레무 | 토큰 사용으로 얻는 성장 +50% |
| **지가르데큐브** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/zygarde-cube.png" width="28" height="28" alt="지가르데큐브"> | 제르네아스, 이벨타르, 지가르데 | 도감 25종마다 토큰 사용으로 얻는 성장 +1% (최대 +40%) |
| **굴레의항아리** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/prison-bottle.png" width="28" height="28" alt="굴레의항아리"> | 디안시, 후파, 볼케니온 | 도감에 없던 모습으로 태어난 포켓몬이 50% 더 빨리 성장해요 |
| **빛나는돌** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sparkling-stone.png" width="28" height="28" alt="빛나는돌"> | 카푸꼬꼬꼭, 카푸나비나, 카푸브루루, 카푸느지느 | 페어리타입 포켓몬이 30% 더 빨리 성장해요 |
| **태양의피리** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sun-flute.png" width="28" height="28" alt="태양의피리"> | 솔가레오, 루나아라, 네크로즈마 | 최종 진화 단계의 포켓몬이 25% 더 빨리 성장해요 |
| **울트라볼** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/beast-ball.png" width="28" height="28" alt="울트라볼"> | 울트라비스트 아무거나 4마리² | 울트라비스트가 50% 더 빨리 성장해요 |
| **녹슨검** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rusted-sword.png" width="28" height="28" alt="녹슨검"> | 자시안, 자마젠타, 무한다이노 | 전설의 포켓몬이 25% 더 빨리 성장해요 |
| **유대의고삐** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/reins-of-unity.png" width="28" height="28" alt="유대의고삐"> | 블리자포스, 레이스포스, 버드렉스 | 포켓몬이 졸업할 때마다 이상한 사탕 +1 |
| **부스트에너지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/booster-energy.png" width="28" height="28" alt="부스트에너지"> | 패러독스 포켓몬 아무거나 4마리³ | 패러독스 포켓몬이 50% 더 빨리 성장해요 |
| **벽록의가면** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/teal-mask.png" width="28" height="28" alt="벽록의가면"> | 오거폰, 조타구, 이야후, 기로치, 복숭악동 중 4마리 | 풀·물·불꽃·바위타입 포켓몬이 20% 더 빨리 성장해요 |
| **테라스탈오브** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/tera-orb.png" width="28" height="28" alt="테라스탈오브"> | 코라이돈, 미라이돈, 테라파고스 | 진화의 돌로 받은 알이 2배 빨리 부화해요 |
| **고대의석상** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-statue.png" width="28" height="28" alt="고대의석상"> | 레지락, 레지아이스, 레지스틸, 레지기가스, 레지에레키, 레지드래고 | 진화하지 않는 포켓몬이 25% 빨리 자라요 |
| **초승달깃털** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/lunar-wing.png" width="28" height="28" alt="초승달깃털"> | 크레세리아, 다크라이 | 에스퍼·악타입 포켓몬이 30% 더 빨리 성장해요 |
| **운석** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/meteorite.png" width="28" height="28" alt="운석"> | 지라치, 테오키스 | 토큰 한도를 다 채울 때마다 이상한 사탕 1개 더 |
| **오박사의편지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oaks-letter.png" width="28" height="28" alt="오박사의편지"> | 세레비, 쉐이미 | 모든 지방의 스타팅 포켓몬이 어느 단계든 25% 빨리 자라요 |
| **바닷물향로** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/sea-incense.png" width="28" height="28" alt="바닷물향로"> | 마나피 (피오네가 진화해요), 가이오가 | 등급이 확정된 알(상점, 레전드플레이트)이 2배 빨리 부화해요 |
| **번개카세트** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/shock-drive.png" width="28" height="28" alt="번개카세트"> | 비크티니, 메로엣타, 게노세크트 | 이상한 사탕을 쓸 때마다 4번에 1번은 그 사탕이 가방에 남아요 |
| **Z링** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/z-ring.png" width="28" height="28" alt="Z링"> | 실버디, 마기아나, 마샤도, 제라오라, 멜메탈 중 4마리 | 강철·전기타입 포켓몬이 30% 더 빨리 성장해요 |
| **악의 족자** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/scroll-of-darkness.png" width="28" height="28" alt="악의 족자"> | 우라오스, 자루도 | 격투타입 포켓몬이 30% 더 빨리 성장해요 |
| **고대의항아리** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/relic-vase.png" width="28" height="28" alt="고대의항아리"> | 총지엔, 파오젠, 딩루, 위유이 | 중간 진화 단계의 포켓몬이 25% 빨리 자라요 |
| **탐험세트** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/explorer-kit.png" width="28" height="28" alt="탐험세트"> | 강철톤, 마기라스, 한카리아스, 깜까미, 어써러셔, 히드런 | 포켓몬을 5마리 졸업시킬 때마다 보물을 발굴하고 소식 맨 앞에 떠요: 이상한 사탕 1개(85%), 고급 알(12%), 희귀 알(3%), 아주 드물게 전설의 알 |
| **비밀의호박** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/old-amber.png" width="28" height="28" alt="비밀의호박"> | 화석 포켓몬¹ 15마리 모두 | 알과 바꾸려고 놓아준 포켓몬이 지금 단계에서 쌓은 경험치의 절반을 새로 태어나는 포켓몬에게 넘겨줘요. 태어나자마자 진화하지는 않아요 |
| **레전드플레이트** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/legend-plate.png" width="28" height="28" alt="레전드플레이트"> | 아르세우스 | 가방에 희귀 알과 고급 알 하나씩: 상점처럼 포켓몬을 놓아주고 그 등급 이상의 알을 받아요 |
| **전기구슬** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/light-ball.png" width="28" height="28" alt="전기구슬"> | 피카츄의 옷 15개 모두 | 가방에 희귀 알 2개와 이상한 사탕 5개 |
| **타입:널의 알** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/mystery-egg.png" width="28" height="28" alt="타입:널의 알"> | 실버디의 메모리 17개 모두⁴ | 지금 포켓몬을 놓아주고 타입:널이 태어나는 알을 받아요 |
| **둥근부적** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/oval-charm.png" width="28" height="28" alt="둥근부적"> | 모든 종 (1,025) | 남은 폼이 있는 동안, 아직 모으지 못한 폼이 있는 포켓몬만 그 폼으로 태어나요 |
| **반짝이는부적** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/glimmering-charm.png" width="28" height="28" alt="반짝이는부적"> | 모든 폼 (1,350) | 태어나는 포켓몬이 모두 이로치예요 |

포켓몬이 태어날 확률을 바꾸는 건 천공의피리와 둥근부적뿐이고, 둥근부적은 모든 종을 모은 뒤에만 받을 수 있어요. 켄타로스와 네크로즈마의 보상은 이미 다 모은 계열만 낮춰요. 다른 유물은 모두 순수한 보너스라 다른 포켓몬의 확률을 낮추지 않아요.

¹ 암스타, 투구푸스, 프테라, 릴리요, 아말도, 램펄드, 바리톱스, 늑골라, 아케오스, 견고라스, 아마루르가, 파치래곤, 파치르돈, 어래곤, 어치르돈.
² 텅비드, 매시붕, 페로코체, 전수목, 철화구야, 종이신도, 악식킹, 베베놈, 아고용, 차곡차곡, 두파팡.
³ 위대한엄니, 우렁찬꼬리, 사나운버섯, 날개치는머리, 땅을기는날개, 모래털가죽, 무쇠바퀴, 무쇠보따리, 무쇠손, 무쇠머리, 무쇠독나방, 무쇠가시, 고동치는달, 무쇠무인, 굽이치는물결, 무쇠잎새, 꿰뚫는화염, 날뛰는우레, 무쇠암석, 무쇠감투.
⁴ 실버디는 타입:널로 태어나 노말폼으로 진화해요. 도감에 있는 전설·환상의 포켓몬마다(놓아준 개체 포함) 그 폼의 타입 메모리를 줘요(파이어: 불꽃·비행, 가라르 파이어: 악·비행). 벌레타입 전설은 게노세크트뿐이에요. 실버디가 도감에 있으면 메모리마다 그 폼이 해금되고(도감의 폼 목록에 표시), 17개를 모두 모으면 타입:널의 알을 받아요.

**발굴** (돌 탭): 바위 타입 포켓몬을 4종 졸업시킬 때마다(평소 바위 타입 74종, 폼으로 몇 종 더) 화석 알을 하나 발굴해요. 화석 계열마다 하나씩 모두 15개. 화석 알에서는 아직 졸업하지 않은 화석 계열이 무작위로 태어나고, 발굴 전에 졸업한 화석 계열은 발굴해서 연 것으로 15개 중에 쳐요. 화석 알에서 태어난 포켓몬을 졸업 전에 놓아주면 알이 돌아와요. 화석 계열은 졸업하기 전까지 화석 알에서만 태어나고(첫 포켓몬의 계열은 우정 기념 알에서도 돌아와요), 졸업한 뒤에는 다른 포켓몬처럼 모든 알에 들어가 이로치나 다른 성격으로 다시 얻을 수 있어요.

**폼** (업적의 새 탭): 한 종의 모든 폼을 졸업시키면 받아요.

| 업적 | 도구 | 조건 | 보상 |
|---|---|---|---|
| **로토무카탈로그** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/rotom-catalog.png" width="28" height="28" alt="로토무카탈로그"> | 로토무의 폼 6개 | 가지고 있으면 그 라인에 없던 폼으로 태어난 포켓몬마다 이상한 사탕 1개 |
| **혜성조각** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/comet-shard.png" width="28" height="28" alt="혜성조각"> | 메테노의 코어 7개 | 이상한 사탕 5개 |
| **빨강꿀** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/red-nectar.png" width="28" height="28" alt="빨강꿀"> | 춤추새의 스타일 4개 | 이상한 사탕 3개 |
| **보송보송바위** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/smooth-rock.png" width="28" height="28" alt="보송보송바위"> | 캐스퐁의 폼 4개 | 이상한 사탕 3개 |
| **바라철록의 사계절** |  | 바라철록의 계절 4개 | 고급 알 1개 |
| **요정의깃털** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/fairy-feather.png" width="28" height="28" alt="요정의깃털"> | 플라엣테의 색 5개 | 고급 알 1개 |
| **트리미앙의 열 가지 커트** |  | 트리미앙의 커트 10개 | 희귀 알 1개 |
| **비비용의 스무 가지 무늬** |  | 비비용의 무늬 20개 | 희귀 알 2개 |
| **휘핑팝** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items/whipped-dream.png" width="28" height="28" alt="휘핑팝"> | 마휘핑의 폼 63개 | 희귀 알 2개와 이상한 사탕 5개 |
| **안농의 알파벳** |  | 안농의 글자 28개 | 희귀 알 2개 |
| **켄타로스의 네 품종** |  | 켄타로스의 품종 4개(관동과 팔데아의 셋) | 보유하면 다 모은 계열이 2분의 1 대신 3분의 1만큼만 태어나요(네크로즈마와 함께면 5분의 1) |
| **네크로즈마의 네 가지 모습** |  | 네크로즈마의 모습 4개 | 보유하면 다 모은 계열이 2분의 1 대신 4분의 1만큼만 태어나요(켄타로스와 함께면 5분의 1) |
| **큐레무의 세 가지 모습** |  | 큐레무의 모습 3개 | 희귀 알 1개와 이상한 사탕 5개 |
| **테오키스의 네 가지 모습** |  | 테오키스의 모습 4개 | 희귀 알 1개와 이상한 사탕 5개 |
| **게노세크트의 다섯 가지 모습** |  | 게노세크트의 카세트 5개 | 희귀 알 1개와 이상한 사탕 5개 |
| **오거폰의 네 가지 모습** |  | 오거폰의 가면 4개 | 희귀 알 1개와 이상한 사탕 5개 |
| **버드렉스의 세 가지 모습** |  | 버드렉스의 모습 3개 | 희귀 알 1개와 이상한 사탕 5개 |
| **지가르데의 세 가지 모습** |  | 지가르데의 모습 3개 | 희귀 알 1개와 이상한 사탕 5개 |
| **테라파고스의 세 가지 모습** |  | 테라파고스의 모습 3개 | 희귀 알 1개와 이상한 사탕 5개 |
| **불비달마의 네 가지 모습** |  | 불비달마의 모습 4개 | 고급 알 1개 |
| **펌킨인의 네 가지 모습** |  | 펌킨인의 크기 4개 | 고급 알 1개 |
| **시비꼬의 네 가지 모습** |  | 시비꼬의 깃털 4개 | 고급 알 1개 |
| **도롱마담의 세 가지 모습** |  | 도롱마담의 도롱이 3개 | 이상한 사탕 3개 |
| **루가루암의 세 가지 모습** |  | 루가루암의 모습 3개 | 이상한 사탕 3개 |
| **윽우지의 세 가지 모습** |  | 윽우지의 모습 3개 | 이상한 사탕 3개 |
| **싸리용의 세 가지 모습** |  | 싸리용의 모습 3개 | 이상한 사탕 3개 |

### 체육관 배지

모든 배지에는 **세대마다 하나의 지방**이 있어요. 그 지방의 해당 타입 포켓몬을 모두 도감에 등록하면 완성되고, **트레이너** 탭의 **업적**에서 받을 수 있어요(배지 카드마다 9개 지방이 받음·받기 가능·진행 중으로 표시돼요). 받은 지방마다 그 타입에 약한 포켓몬이 2.5% 빨리 자라서, 9개 지방을 모두 받으면 22.5%예요. 관동에는 악타입 포켓몬이 없어서 악 배지는 8개 지방(20%)이에요. 여러 배지에 약한 포켓몬은 효과가 누적돼요. 지방이 생기기 전에 받은 배지는 관동 지방(악은 성도)으로 인정돼요. 배지는 아르세우스에게 그 타입의 플레이트도 줘요. 아르세우스는 노말폼으로 태어나고, 도감에 등록되면 지방을 하나라도 받은 배지마다 그 타입의 폼이 해금돼요(진홍배지로 불꽃 아르세우스). 도감의 폼 목록에서 폼마다 필요한 배지를 보여줘요.

| 배지 | 스프라이트 | 타입 | 지방별 포켓몬 | 효과를 받는 포켓몬 |
| :--- | :---: | :---: | :--- | :--- |
| **회색배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/1.png" width="28" height="28" alt="회색배지"> | 바위 | 관동 11 · 성도 7 · 호연 12 · 신오 7 · 하나 10 · 칼로스 8 · 알로라 5 · 가라르 6 · 팔데아 8 | 불꽃, 얼음, 비행, 벌레 |
| **블루배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/2.png" width="28" height="28" alt="블루배지"> | 물 | 관동 32 · 성도 18 · 호연 28 · 신오 14 · 하나 17 · 칼로스 9 · 알로라 13 · 가라르 11 · 팔데아 12 | 불꽃, 땅, 바위 |
| **오렌지배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/3.png" width="28" height="28" alt="오렌지배지"> | 전기 | 관동 9 · 성도 8 · 호연 4 · 신오 7 · 하나 11 · 칼로스 3 · 알로라 6 · 가라르 9 · 팔데아 12 | 물, 비행 |
| **무지개배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/4.png" width="28" height="28" alt="무지개배지"> | 풀 | 관동 14 · 성도 10 · 호연 17 · 신오 14 · 하나 20 · 칼로스 9 · 알로라 13 · 가라르 10 · 팔데아 20 | 물, 땅, 바위 |
| **핑크배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/5.png" width="28" height="28" alt="핑크배지"> | 독 | 관동 33 · 성도 4 · 호연 5 · 신오 8 · 하나 7 · 칼로스 2 · 알로라 7 · 가라르 5 · 팔데아 12 | 풀, 페어리 |
| **골드배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/6.png" width="28" height="28" alt="골드배지"> | 에스퍼 | 관동 14 · 성도 10 · 호연 20 · 신오 9 · 하나 15 · 칼로스 6 · 알로라 8 · 가라르 9 · 팔데아 11 | 격투, 독 |
| **진홍배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/7.png" width="28" height="28" alt="진홍배지"> | 불꽃 | 관동 12 · 성도 10 · 호연 6 · 신오 5 · 하나 15 · 칼로스 8 · 알로라 8 · 가라르 7 · 팔데아 10 | 풀, 얼음, 벌레, 강철 |
| **그린배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/8.png" width="28" height="28" alt="그린배지"> | 땅 | 관동 14 · 성도 10 · 호연 13 · 신오 10 · 하나 11 · 칼로스 2 · 알로라 4 · 가라르 4 · 팔데아 7 | 불꽃, 전기, 독, 바위, 강철 |
| **윙배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/9.png" width="28" height="28" alt="윙배지"> | 비행 | 관동 19 · 성도 19 · 호연 12 · 신오 14 · 하나 18 · 칼로스 8 · 알로라 8 · 가라르 5 · 팔데아 6 | 풀, 격투, 벌레 |
| **인섹트배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/10.png" width="28" height="28" alt="인섹트배지"> | 벌레 | 관동 12 · 성도 10 · 호연 14 · 신오 9 · 하나 18 · 칼로스 3 · 알로라 11 · 가라르 8 · 팔데아 7 | 풀, 에스퍼, 악 |
| **레귤러배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/11.png" width="28" height="28" alt="레귤러배지"> | 노말 | 관동 22 · 성도 15 · 호연 18 · 신오 17 · 하나 17 · 칼로스 8 · 알로라 12 · 가라르 8 · 팔데아 14 | 노말타입 (노말에 약한 타입이 없어서) |
| **팬텀배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/12.png" width="28" height="28" alt="팬텀배지"> | 고스트 | 관동 3 · 성도 1 · 호연 6 · 신오 8 · 하나 9 · 칼로스 8 · 알로라 8 · 가라르 9 · 팔데아 13 | 에스퍼, 고스트 |
| **쇼크배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/13.png" width="28" height="28" alt="쇼크배지"> | 격투 | 관동 8 · 성도 3 · 호연 7 · 신오 7 · 하나 15 · 칼로스 4 · 알로라 10 · 가라르 8 · 팔데아 11 | 노말, 얼음, 바위, 악, 강철 |
| **스틸배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/14.png" width="28" height="28" alt="스틸배지"> | 강철 | 관동 2 · 성도 4 · 호연 9 · 신오 10 · 하나 12 · 칼로스 4 · 알로라 8 · 가라르 5 · 팔데아 11 | 얼음, 바위, 페어리 |
| **아이스배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/15.png" width="28" height="28" alt="아이스배지"> | 얼음 | 관동 5 · 성도 5 · 호연 6 · 신오 6 · 하나 7 · 칼로스 4 · 알로라 1 · 가라르 7 · 팔데아 7 | 풀, 땅, 비행, 드래곤 |
| **라이징배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/16.png" width="28" height="28" alt="라이징배지"> | 드래곤 | 관동 3 · 성도 1 · 호연 9 · 신오 6 · 하나 10 · 칼로스 9 · 알로라 7 · 가라르 11 · 팔데아 14 | 드래곤 |
| **악배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/59.png" width="28" height="28" alt="악배지"> | 악 | 성도 6 · 호연 10 · 신오 7 · 하나 16 · 칼로스 5 · 알로라 2 · 가라르 10 · 팔데아 13 | 에스퍼, 고스트 |
| **페어리배지** | <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/badges/48.png" width="28" height="28" alt="페어리배지"> | 페어리 | 관동 5 · 성도 8 · 호연 5 · 신오 2 · 하나 2 · 칼로스 13 · 알로라 12 · 가라르 8 · 팔데아 9 | 격투, 드래곤, 악 |

</details>

<h2><img src="assets/readme/h-dungeons-ko.png" height="44" alt="던전"></h2>

<p align="center"><img src="assets/readme/dungeons-ko.webp" width="62%" alt="아레나에서 일대일로 다시 보는 배틀과 기술 기록. 옆에는 층과 팀이 보이는 달맞이산 탐험 중의 홈."></p>

졸업한 포켓몬으로 팀을 꾸립니다. 저마다 규칙이 있는 다섯 단계, 열세 개의 던전 중 하나에 보내면, 쓰는 토큰이 팀을 한 층씩
내려 보냅니다. 배틀은 게임과 같은 타입과 데미지 규칙으로 저절로 진행되고, 모두 다시 볼 수 있습니다. 오늘의 던전과 이번 주
던전에서는 메가, 원시, 거다이맥스 형태를 얻고, 던전마다 숨은 전설이 있으며, 맨 끝에는 아르세우스가 기다립니다.

<details>
<summary><b>던전 규칙</b> 전체</summary>
<br>

졸업한 포켓몬이 다시 길을 나설 수 있어요. 5개 등급, 13개의 던전마다 저마다의 규칙(한 지방만, 전설 금지, 스타팅만 등)으로 팀을 받고, 다음 등급은 이전 등급의 던전을 모두 이기면 열려요. 도감 페이지에서 포켓몬마다 기술 4개를 고르고(또는 던전의 타입과 보스를 노리는 추천 기술을 그대로 두고. 오늘과 이번 주 던전은 알려진 보스를 노려요; 팀 자동 구성도 보스를 따져요) 팀을 보내면, 쓰는 토큰이 팀을 한 층씩 내려보내고 그동안 키우는 포켓몬의 성장은 멈춰요. 팀이 긴급 회복의 답을 기다리는 동안만은 다시 자라요(팀이 돌아올 때까지 알, 진화의 돌, 이상한 사탕도 쓸 수 없어요). 전투는 1대1로(쓰러지면 바로 다음 포켓몬이 나오고, 새 상대가 나오면 그 상대에게 더 강한 포켓몬과 교대해요) 게임의 타입, 능력치, 대미지 규칙대로 저절로 진행되고, 일지나 최근 30개를 통째로 간직하는 탐험 기록에서 무대처럼 다시 볼 수 있어요. 무대에서 내 포켓몬은 게임처럼 뒷모습으로 보여요(뒷모습 렌더가 없는 몇몇 폼은 앞모습). 3층마다 주사위가 길을 정해요: 위험한 길은 다음 주사위까지 전투와 함정이 늘어요. T2부터는 층에 다음 층을 건너뛰는 비밀 통로나 상자가 있는 숨겨진 방이 있을 수 있어요. 유물도 효과가 있어요: 모두에게 주는 성장 보너스, 던전 타입에 맞는 보너스, 그 타입이 약한 배지가 층을 싸게 해 줘요(성장처럼 더해져요). 맨 아래에는 보스가 기다려요: 이기면 앱이 가진 가장 좋은 볼을 알아서 던져, 잡으면 그 알을 받아요(마스터볼은 전설의 보스에게만, 팀 화면에서 체크해 두었을 때만). 이미 가진 보스는 대신 던전 등급의 알을 줘요. 전설의 보스는 알을 한 번만 주고(이미 가졌다면 이로치로, 이로치까지 가졌다면 전설의 알로) 그 뒤로는 전리품만 줘요. 그 포켓몬은 200M 토큰이면 졸업하고(보통 전설은 600M), 졸업할 때까지 다른 것으로 바꿀 수 없어요. T2부터는 상자에서도 알이 나와요. 져도 중간에 나와도 지나온 층의 전리품은 지켜요. 아르세우스는 마지막 던전인 시작의 방 끝에서 기다려요. 시작의 방은 T4처럼 전설의 열쇠 1개로 들어가고, 팀에는 메가나 원시 형태 하나, 거다이맥스 하나, 이로치 넷이 있어야 해요(형태는 이로치가 아니어도 돼요). 아르세우스는 다른 전설 보스보다 조금 덜 강하며, 던질 때마다 3번에 1번 잡혀요(마스터볼로는 반드시 잡혀요). 한 번 잡기 전에는 어떤 알에서도 태어나지 않아요. 잡은 뒤에는 다른 전설처럼 알에서도 나와 이로치도 노릴 수 있어요. 전리품(나무열매, 기력의조각, 볼, 개체값을 31로 올리는 캡슐, T2부터 민트, 이상한 사탕, 알)은 가방으로 들어가고, 유물 속 던전 메달은 던전을 처음 이길 때마다 보상을 줘요. 탐험은 한 번에 하나이고, 메뉴 막대에 층과, 손이 필요할 때 "!"가 떠요. **내 팀**에 포켓몬 6마리와 기술을 정해 두면 모든 팀 화면이 거기서 시작하고, 던전마다 페이지에서 야생 포켓몬, 전리품과 그 확률, 지난 탐험을 볼 수 있으며, 타입 상성표도 있어요.

T3 던전을 하나 이기면 **오늘의 던전**(8층, 토큰 200M, 하루 한 번)이, T4를 이기면 **이번 주 던전**(12층, 하루 한 번, 보스는 한 주 동안 같고, 이기면 월요일까지 기다려요)이 열려요. 보스는 졸업시켰지만 아직 없는 포켓몬의 전투 형태예요: 오늘은 메가진화, 이번 주는 거다이맥스나 원시회귀, 전설의 메가진화. 쓰러뜨리면 그 형태는 영원히 내 것: 도감과 모든 형태 집계에 오르고, 포획 로그에 한 줄로 남고, 그 종의 졸업한 포켓몬이 팀 화면에서 골라 그 형태로 싸울 수 있어요. 전투 형태 메달은 5, 15, 30, 60, 100개와 전부에서 보상을 줘요.

던전마다 숨은 보스도 있습니다. 그곳에 사는 전설이나 환상의 포켓몬이 백 번에 한 번 보스 대신 나오고, 잡으면 그 비밀의 알을 줍니다. 소원의덩어리는 그날 도전 전에 오늘의 던전이나 이번 주 던전의 보스를 바꿉니다. 거다이맥스 형태는 거다이맥스 가능한 포켓몬만 입을 수 있고, 입을 포켓몬 없이 얻은 전투 형태는 폼 알을 가져옵니다. 보물지도로 여는 알프의 유적은 아직 없는 전설이나 환상의 포켓몬을 뽑습니다.

악당 조직(스컬단, 마그마단, 아쿠아단, 갤럭시단, 로켓단)은 훔친 것을 갖고 있는 동안 저마다 아지트를 엽니다. 같은 단계 던전의 절반 길이이고, 끝에는 보스와 포켓몬 셋, 그 뒤에 보스의 상자가 있습니다(비주기의 상자에는 아주 드물게 아머드 뮤츠가 들어 있습니다. 내 뮤츠가 던전에서 입을 수 있는 형태입니다).

</details>

<h2><img src="assets/readme/h-fusions-ko.png" height="44" alt="퓨전"></h2>

<p align="center"><img src="assets/readme/fusions-ko.webp" width="72%" alt="리자몽과 팬텀이 자기 픽셀로 흩어져 이중 나선을 그리다 둘의 퓨전으로 다시 맞춰지고, 카메라가 물러나며 그 퓨전이 퓨전 벽의 한 칸이 됩니다. 옆에는 퓨전 도감."></p>

Tokedex 3에는 **퓨전**이 있습니다. 포켓몬 두 마리가 하나가 된 모습으로, Pokémon Infinite Fusion의 아티스트들이 그린
251,001가지입니다. 도감의 절반(513종)을 졸업하면 홈에서 알이 퓨전을 낳게 고를 수 있습니다. 키우는 쪽은 평소처럼
진화하고 파트너는 그대로입니다. 퓨전은 3배 빨리 부화하고 졸업하며, 고유한 타입과 능력치로 던전에서 싸우고, 따로
퓨전 도감을 채웁니다. 슈퍼 유전자쐐기로 원하는 퓨전을 만들고, 유전자 반전기로 두 포켓몬을 맞바꾸고, 퓨전 사탕으로
키웁니다. 홍련섬 연구소는 퓨전 포켓몬과 전설 퓨전 보스가 있는 던전입니다. 퓨전 업적 6개가 뮤의 DNA, 뮤츠의 유전자
같은 아티팩트를 줍니다. 업데이트하면 짧은 소개가 열리고, 스위치 옆 i로 다시 볼 수 있습니다.

<h2><img src="assets/readme/h-world-ko.png" height="44" alt="악당, 이벤트, 운"></h2>

<p align="center"><img src="assets/readme/world-ko.webp" width="87%" alt="홈에서 이상한 사탕을 훔치는 마그마단, 오늘의 상자가 기다리는 어드벤트 캘린더, 91점의 운 화면."></p>

- **악당 조직**이 하루 한 번, 8:00에서 17:30 사이에 가방에서 아이템 하나를 훔쳐 갑니다. 팀으로 쫓아가거나 나중에
  아지트에서 되찾으세요. 로켓단은 절대 잡히지 않습니다.
- **이벤트**: 12월의 어드벤트 캘린더, 크리스마스, 새해, 밸런타인데이, 포켓몬 데이, 부활절, 핼러윈, 계절마다, 첫 포획
  기념일마다 오는 알, 생일 선물 알, 그리고 이 모두를 담은 달력.
- **운**: 부화, 이로치, 개체값, 던전 수확을 똑같은 뽑기를 한 트레이너 10,000명과 비교합니다.

<h2><img src="assets/readme/h-mac-ko.png" height="44" alt="Mac 위에서"></h2>

<p align="center"><img src="assets/readme/desk.webp" width="60%" alt="메뉴바 아이템의 네 가지 모습(다음 단계까지의 토큰과 상점 토큰, 오늘 토큰과 Claude 한도, 오늘 토큰과 비용, 포켓몬만)과 그 아래에서 움직이는 플로팅 신뇽."></p>

- **메뉴바**에는 움직이거나 멈춘(또는 숨긴) 포켓몬 옆에 고른 숫자가 보입니다: 다음 단계까지의 토큰과 상점 토큰, 또는 오늘
  토큰, 비용, 게이지 색의 한도.
- **플로팅 펫**은 포켓몬을 바탕화면에 48~384 px로 띄웁니다. 마우스를 올리면 오늘 사용량, 클릭하면 Tokedex가 열리고, 한도
  알림은 그 위에 말풍선으로 뜹니다.
- **설정**은 8개 언어(영어, 한국어, 일본어, 스페인어, 프랑스어, 포르투갈어, 독일어, 러시아어)를 지원하고, 백업, 저장 파일
  내보내기와 가져오기, Keychain 관련 스위치를 모두 담고 있습니다.

<p align="center"><img src="assets/readme/mac-ko.webp" width="59%" alt="설정: 언어, 대표 포켓몬, 생일, 오박사의 조언, 갱신 주기, 애니메이션. 고급: claude.ai 세션 키, Keychain 스위치, 추가 Claude 계정."></p>

<details>
<summary><b>그 밖의 모든 것</b></summary>
<br>

**추적**

- **도구별 탭**: 도구가 둘 이상이면 작은 탭으로 상세와 한도를 넘나듭니다. 오늘 합계는 합친 그대로입니다.
- **모델별 구성**: 세션 로그 하나에 여러 모델이 지나가는 경우(Pi) 실제 모델 id로 나눠, 큰 것부터 보여 줍니다.
- **한눈에 읽는 한도**: 리셋 카운트다운에 시각이 함께 나오고, 퍼센트는 오른쪽 끝에 맞춰 정렬되며, 여섯 가지 색 단계가 페이스를 보여 줍니다. 메뉴바에서도 같습니다.
- **소진 예측**: 지금 페이스로 현재 5시간 창이 언제 100%에 닿는지.
- **여러 Claude 계정**: 자기 설정 폴더(`CLAUDE_CONFIG_DIR`)를 쓰는 Claude Code 로그인마다 공식 한도 아래 탭이 생기고, 게이지, 이상한 사탕, 알림, 오늘/이번 달 토큰을 따로 가집니다. `~/.claude-*` 폴더와 export 된 `CLAUDE_CONFIG_DIR`는 자동으로 찾고, 다른 폴더는 설정 → 고급에서 추가합니다. 메뉴바 퍼센트, 포켓몬 기분, 예측은 마지막으로 쓴 계정을 따릅니다(설정 → 일반 → 추적할 Claude 계정).
- **claude.ai 세션 키**: 설정 → 고급에 계정마다 붙여 넣으면 저장하는 즉시 검증합니다. 그 뒤 한도는 Keychain 없이 claude.ai에서 바로 오고, 자동 폴링이 계속 갱신합니다.
- **추가 스캔 폴더**: 도구별, 쉼표나 줄바꿈 구분, `*` 와일드카드, 지금 일치하는 폴더 수를 바로 보여 줍니다. 기본 경로에 더해질 뿐 대신하지 않습니다.
- **장애 배너**: Claude와 OpenAI의 상태 페이지 장애를 팝오버에 보여 줍니다(끌 수 있습니다).
- **재연결 시 갱신**: 네트워크가 돌아오면 사용량과 한도를 다시 읽습니다.

**육성**

- **모두 같은 성장 속도**: 성장 임계와 상점 가격은 기본 표의 10분의 1입니다. 이미 졸업시킨 라인에서 태어난 포켓몬은 2배 빨리 자라고, 아이템과 배지의 성장 보너스는 더해지며(+25%와 +25%는 +50%), 반복 보너스가 그 합에 곱해집니다. 홈의 보너스 페이지가 하나하나 보여 주고, 성장 막대에 마우스를 올리면 정확한 토큰이 나옵니다.
- **이상한 사탕, 민트, 왕관**: 사탕 여러 개를 성장 미리보기와 함께 한 번에 쓰고, 민트로 졸업한 포켓몬의 성격을 다시 뽑고, 던전에서 얻는 은색왕관과 금색왕관으로 개체값을 31로 올립니다.
- **이로치**: 이로치는 진화해도 색을 유지하고, 메뉴바, 홈, 도감 어디서나 그 색으로 보이며, 전용 알림이 옵니다.
- **새 폼, 중복 배지**: 그 라인에 없던 폼으로 태어난 포켓몬은 그렇다고 알려 주고, 100% 중복이면 새로 가져올 것이 없으니 보내도 잃는 것이 없습니다.
- **폼**: 개체의 폼은 진화를 따라가고, 저장과 내보내기에 남으며, 메뉴바에 고정할 수 있습니다. [폼 카탈로그](docs/reference/pokemon-forms.md)를 보세요.
- **즐겨찾기**: 도감 페이지의 하트, 그리고 도감, 포획 로그, 팀 화면의 ♥ 필터.
- **대표 포켓몬**: 가진 종이나 폼을 키우는 포켓몬과 별개로 메뉴바와 플로팅 펫에 고정합니다.
- **이미지로 복사**: 키우는 포켓몬의 카드, 운 화면, 던전 카드를 그림으로 복사해 대화에 붙여 넣을 수 있습니다.
- **오박사의 조언**(상점): 다음에 살 것, 남길 것, 보낼 것, 그리고 토큰을 들일 만한 던전. 설정에서 끌 수 있습니다.

**앱**

- **메뉴바 바로가기**: 우클릭이나 Control 클릭으로 오늘 요약, 새로고침, 도감, 설정, 플로팅 펫 표시, 종료. 팝오버 아래의 눈 버튼은 회의 때를 위해 메뉴바의 포켓몬을 숨깁니다.
- **애니메이션 품질**: 절전(기본), 균형, 부드럽게. 메뉴바 스프라이트와 플로팅 펫이 함께 씁니다(뒤의 둘은 유휴 CPU 실측 약 1.8%, 5.1%). 저전력 모드에서는 절전을 유지합니다.
- **로컬 저장 백업**: 자동 스냅샷, 손상 복구, 설정의 복원 화면. 저장 파일을 내보내 다른 Mac에서 가져올 수 있습니다.
- **새 소식**: 신문 버튼이 모든 변경을 업데이트별로, 새 기능, 개선, 수정으로 묶어 보여 줍니다. 업데이트 뒤에는 지난번 이후 바뀐 것을 배너로 알려 줍니다.
- **아이디어**: 전구 버튼으로 아이디어나 버그를 이 저장소의 이슈로 보냅니다. GitHub CLI(`gh`)에 로그인돼 있으면 앱이 바로 올리고, 아니면 브라우저에 채워진 채로 엽니다. 앱은 토큰을 갖고 있지 않습니다.
- **앱 내 업데이트**: 클릭 한 번. 현재 버전은 설정에 보입니다.
- **메뉴바의 탐험**: 팀이 탐험하는 동안 메뉴바에 층("3/8")이 보이고, 팀이 부르면 "!"가 뜹니다.

</details>

<sub>이 페이지의 모든 화면은 샘플 저장 데이터와 샘플 사용량으로 그린 앱 자체의 화면이고, 영상은 한 장씩 그렸습니다
(<code>Tests/TokedexTests/ReadmeShotsTests.swift</code>). 둘레의 픽셀 아트는 <code>scripts/readme/</code>가 그립니다.</sub>

<h2><img src="assets/readme/h-install-ko.png" height="44" alt="설치"></h2>

macOS 14 이상, Apple Silicon 또는 Intel.

### Homebrew

```bash
brew tap killianhzr/tap
brew trust --cask killianhzr/tap/tokedex
brew install --cask killianhzr/tap/tokedex
```

Homebrew 7 은 공식 저장소 밖의 cask 를 믿는다고 한 뒤에만 설치해요: 두 번째 줄이 그 일을 해요. 그 뒤 업데이트는 앱이 알아서 해요.

### 직접 내려받기

[최신 릴리스](https://github.com/killianhzr/Tokedex/releases/latest)에서 `Tokedex.zip`을 내려받아 압축을 풀고
`Tokedex.app`을 응용 프로그램 폴더로 옮깁니다. 처음 열 때 macOS가 막으면(macOS 15 이상) **시스템 설정 → 개인정보 보호 및
보안**을 열고 Tokedex 옆의 **그래도 열기**를 누르세요.

### 소스 빌드

Xcode 16 이상.

```bash
git clone https://github.com/killianhzr/Tokedex.git && cd Tokedex
./scripts/build-app.sh       # Tokedex.app을 빌드해 /Applications에 넣습니다
swift test                   # 테스트
```

업데이트는 앱 안에서 클릭 한 번으로 받습니다.

<h2><img src="assets/readme/h-privacy-ko.png" height="44" alt="프라이버시"></h2>

사용량 로그, 프롬프트, 프로젝트 경로는 Mac 밖으로 나가지 않습니다. 다만 포켓몬 데이터와 스프라이트, 로그인한 도구의 공식
한도, 프로바이더 상태 페이지, 업데이트 확인을 위해 인터넷에 접속합니다.

<details>
<summary><b>데이터 소스</b>: 앱이 읽는 모든 파일과 호스트</summary>
<br>

| 소스 | 용도 | 비고 |
|---|---|---|
| `~/.claude/projects/**/*.jsonl`, `<설정 폴더>/projects/**/*.jsonl` | Claude Code daily/blocks/weekly/monthly | 직접 읽음; 메시지 id 로 중복제거; 증분 캐시 |
| `~/.claude.json`, `~/.claude-*/.claude.json` | Claude 계정: 로그인된 설정 폴더와 계정 이름 | `oauthAccount` 블록만 사용; export 된 `CLAUDE_CONFIG_DIR` 과 설정 → 고급의 폴더도 포함 |
| `~/.claude/history.jsonl`, `<설정 폴더>/history.jsonl` | 계정별 Claude 토큰; 마지막으로 사용한 계정 | 세션 id 와 프롬프트 시각만 읽고 프롬프트 내용은 읽지 않음; 새로 추가된 줄만 읽음 |
| `~/.gemini/tmp/**/chats/*.json(l)` | Gemini CLI daily/monthly | 세션 레코드(메시지별 `tokens`); 주간 = daily 합산 |
| `~/.gemini/antigravity/conversations/*.db`<br>`~/.gemini/antigravity-cli/conversations/*.db`<br>`~/.gemini/antigravity-ide/conversations/*.db` | Antigravity daily/blocks/weekly/monthly | SQLite 읽기 전용; Cascade protobuf blob 의 호출별 사용량; Antigravity 2.0/Core, CLI, IDE 모두 지원; Gemini 에 합산하지 않는 별도 프로바이더; 구독제라 비용은 추정하지 않음 |
| `~/.codex/sessions/**/*.jsonl` | Codex daily/monthly | `token_count` 이벤트; 주간 = daily 합산 |
| `~/.local/share/opencode/opencode.db` | OpenCode daily/blocks/weekly/monthly | SQLite 읽기 전용; 레거시 `storage/message` JSON도 지원 |
| `~/.hermes/state.db` | Hermes Agent daily/blocks/weekly/monthly | SQLite 읽기 전용; 세션 토큰 합계와 저장된 비용 |
| `~/Library/Application Support/Cursor/User/globalStorage/state.vscdb` | Cursor daily/blocks/weekly/monthly | SQLite 읽기 전용 폴백(`cursorDiskKV` 버블 엔트리의 `tokenCount`); 로그인 상태면 `cursor.com` 대시보드 API 가 기본 소스(개인정보 항목 참고) |
| `cursor.com`(대시보드 API) | Cursor daily/blocks/weekly/monthly | 비공식 JSON endpoint(`get-filtered-usage-events`); 세션은 `state.vscdb` 의 `cursorAuth/accessToken` 또는 `CURSOR_SESSION_TOKEN`; 프로바이더가 새로고침될 때마다 다시 가져옴; 네트워크 실패 시 계정별로 분리된 최대 6시간 이내의 디스크 캐시로 대체; `CURSOR_USAGE_API=0` 으로 비활성화 |
| `opencode.ai`(OpenCode Go 사용량 API) | OpenCode Go 공식 5시간 / 주간 / 월간 사용률 | opencode.ai 콘솔이 쓰는 비공식 JSON 엔드포인트(`/zen/go/v1/usage`); `opencode.db` 의 `credential` 테이블에 저장된 OpenCode Go API 키(없으면 `auth.json`)를 Bearer 로 사용; Go 키가 있을 때만 호출하고, 실패하면 한도만 숨김 |
| `cli-chat-proxy.grok.com`(Grok 결제 API) | Grok 공식 크레딧 한도(현재 기간) | Grok CLI `/usage` 화면이 쓰는 비공식 JSON 엔드포인트(`/v1/billing?format=credits`); `$GROK_HOME/auth.json`(기본 `~/.grok`)의 액세스 토큰을 Bearer 로 사용; 토큰을 직접 갱신하지 않아 로그인이 만료되면 Grok 을 한 번 실행하라고 안내; 실패하면 한도만 숨김 |
| `api2.cursor.sh`(대시보드 한도 API) | Cursor 공식 월간 included usage | Connect RPC `GetCurrentPeriodUsage`; `state.vscdb` 또는 `CURSOR_SESSION_TOKEN` 의 Bearer JWT; usage events 와 같은 비활성화 스위치 |
| `~/.grok/sessions/**/updates.jsonl` | Grok Build CLI daily/blocks/weekly/monthly | `turn_completed` 레코드(턴 단위 `usage`, 서버 보고 비용); `$GROK_HOME` 설정 시 그 경로; 서브에이전트 세션은 토큰이 부모 턴에 이미 포함돼 제외 |
| `~/.copilot/session-store.db` | Copilot CLI daily/blocks/weekly/monthly | SQLite 읽기 전용; `assistant_usage_events` 1행 = API 호출 1건; `$COPILOT_HOME` 설정 시 그 경로; `input_tokens` 에 캐시 프롬프트가 이미 포함돼 캐시 read/write 를 빼고 집계; premium request 과금이라 비용은 추정하지 않음 |
| `~/Library/Application Support/kiro-cli/data.sqlite3`<br>`~/.kiro/sessions/cli/*.jsonl`<br>`~/.kiro/sessions/<ws>/<session>/messages.jsonl` | Kiro CLI daily/blocks/weekly/monthly | 2.20 이전 SQLite + 2.20+/`--v3` JSONL; 어느 쪽도 실제 토큰 수를 저장하지 않아 input 은 매 턴 재전송되는 누적 대화 텍스트를 바이트÷4 로 **추정**; `usage_summary` 크레딧은 USD 로 바꾸지 않음; `/clear`·압축으로 지워진 SQLite 대화의 이미 집계된 토큰은 앱을 재시작하기 전까지 계속 집계; `$KIRO_CLI_HOME`·`$KIRO_HOME` 지원 |
| `~/.pi/agent/sessions/**/*.jsonl` | Pi Agent daily/blocks/weekly/monthly | 모든 프로젝트의 저장된 usage를 직접 집계; `$PI_CODING_AGENT_DIR`·`$PI_CODING_AGENT_SESSION_DIR` override 지원; output에는 reasoning이 이미 포함되어 별도 합산하지 않음; fork 복사본은 entry ID로 중복 제거; 기록된 비용 사용 |
| `~/.omp/agent/sessions/**/*.jsonl` | omp (oh-my-pi) daily/blocks/weekly/monthly | pi 포맷 세션 JSONL; 모든 assistant `usage` 이벤트를 합산(되돌린 분기도 이미 청구된 토큰)하고 서브에이전트 세션 파일도 부모에 합산되지 않으므로 함께 집계; `$OMP_CODING_AGENT_DIR` 지원; 이벤트별 `cost` 가 기록돼 있으면 그대로 신뢰; `bridge/` 아래 변환 사본은 원본이 이미 집계되므로 제외 |
| `~/.omo/agent/sessions/**/*.jsonl`<br>`~/.senpi/agent/sessions/**/*.jsonl` | omo (senpi) daily/blocks/weekly/monthly | senpi `docs/session-format.md` 의 pi 포맷 JSONL; assistant usage, 중첩 `toolResult.usage`, compaction/branch-summary usage 를 합산; output 에 reasoning 이 이미 포함; `cacheWrite1h` 는 cache write 에 더함; `$OMO_CODING_AGENT_DIR`·`$SENPI_CODING_AGENT_DIR` 지원; 기록된 `usage.cost` 는 가격 추정치이지 구독 청구액이 아님 |
| `~/.aside/u/*/state.db` | Aside daily/blocks/weekly/monthly | SQLite 턴 합계 읽기 전용; 삭제된 턴은 스캔 캐시 초기화까지 집계 유지; 기록된 비용만 사용 |
| `~/.kimi-code/sessions/**/agents/*/wire.jsonl` | Kimi Code daily/blocks/weekly/monthly | 모든 `usage.record`(요청 단위, `turn`·`session` 스코프)를 메인·서브에이전트 wire 파일 전체에서 합산; `$KIMI_CODE_HOME` 과 Kimi 데스크톱 런타임 루트 지원; `/fork` 사본은 레코드 내용으로 중복 제거; Kimi 는 비용을 기록하지 않아 비용은 '없음'으로 표시 |
| `~/.local/share/devin/cli/sessions.db` | Devin CLI daily/blocks/weekly/monthly | SQLite 읽기 전용; `message_nodes`의 metrics와 세션 모델을 연결; input과 캐시 토큰은 별도 집계; 같은 세션의 분기 사본은 message ID로 중복 제거; `$XDG_DATA_HOME`과 추가 스캔 폴더 지원; 비용은 추정하지 않음 |
| Keychain(`Claude Code-credentials`, 다른 설정 폴더마다 `Claude Code-credentials-<hash>`) / `<설정 폴더>/.credentials.json` → `api.anthropic.com` | 계정별 Claude 공식 5h/주간 % | 비공식 endpoint; Keychain 은 **갱신 버튼을 누를 때만** 읽음: 자동 폴링은 읽지 않음 |
| `codex app-server` | Codex 공식 5h/주간 % | 로컬 자식 프로세스; 계정 snapshot만, 모델 turn 없음 |
| [PokéAPI](https://pokeapi.co/): `pokeapi.co`, `graphql.pokeapi.co` | 포켓몬 종·능력치·특성·기술·진화 | 런타임 fetch; 로컬 캐시, 번들 안 함 |
| `raw.githubusercontent.com/PokeAPI/sprites` | 포켓몬·아이템 스프라이트 | 런타임 fetch; Application Support 에 캐시, 번들 안 함 |
| `status.claude.com`, `status.openai.com` | 프로바이더 장애 배너 | statuspage 요약; 표시 전용: 설정에서 끌 수 있음 |
| `api.github.com` | 업데이트 확인 | 최신 릴리스 태그; 기동 시와 팝오버를 열 때 |
| `github.com` (릴리스 다운로드) | 업데이트 | 서명된 `Tokedex.zip`, 업데이트를 누를 때만 |

로그가 **위 기본 경로 밖**에 있으면 **설정 → 고급 → 추가 스캔 폴더**에 그 폴더를 넣습니다. 프로바이더를 먼저 고르세요: 폴더는 그 프로바이더만 파싱하므로, Gemini 칸에 Claude 로그를 넣으면 토큰이 잘못 귀속됩니다. 추가 폴더는 기본 위치에 *더해질* 뿐 대체하지 않습니다.

</details>

<details>
<summary><b>프라이버시 & 권한</b> 전체</summary>
<br>

- **온디바이스 우선.** 토큰 사용량은 로컬 Claude Code·Codex·Gemini CLI·Antigravity·OpenCode·Hermes Agent·Cursor·Grok CLI·Copilot CLI·Kiro CLI·Pi Agent·omp·omo·Aside·Kimi Code·Devin CLI 데이터에서 직접 읽습니다. 사용량을 업로드하거나 모델 turn을 실행하지 않습니다. Claude 사용량을 계정별로 나누려고 설정 폴더마다 `history.jsonl` 에서 세션 id 와 프롬프트 시각만 읽습니다. 프롬프트 내용은 읽지 않고 Mac 밖으로 보내지도 않습니다.
- **외부 요청.** 앱은 완전 오프라인이 아닙니다. 16개 호스트에 접속합니다: `pokeapi.co`·`graphql.pokeapi.co`(종·진화), `raw.githubusercontent.com`(스프라이트), `api.anthropic.com`(Claude 공식 한도), `claude.ai`(설정에서 claude.ai 세션 키를 저장한 경우의 Claude 공식 한도: 그 키만, 프롬프트·프로젝트 경로 없음), `cursor.com`(로컬에서 Cursor 에 로그인한 경우 Cursor 사용량 요약: 세션 자격증명만, 프롬프트·프로젝트 경로 없음), `api2.cursor.sh`(Cursor 공식 월간 included usage: Bearer JWT만, IDE 로그인과 동일한 자격증명), `opencode.ai`(로컬에 OpenCode Go 키가 연결된 경우의 OpenCode Go 공식 한도: API 키만), `cli-chat-proxy.grok.com`(Grok CLI 에 로그인한 경우의 Grok 공식 크레딧 한도: 액세스 토큰만), `cloudcode-pa.googleapis.com`·`daily-cloudcode-pa.googleapis.com`(Antigravity 공식 한도)와 `oauth2.googleapis.com`(토큰 갱신), `status.claude.com`·`status.openai.com`(장애 배너: 설정에서 끌 수 있음), `api.github.com`(업데이트 확인), `github.com`(업데이트를 누를 때 받는 업데이트 자체). **어느 요청에도 사용량 로그·프롬프트·프로젝트 경로는 담기지 않습니다**: 요청 자체만 나갑니다(Cursor 는 웹 대시보드와 동일하게 본인 사용량 행을 가져오기 위해 세션 쿠키를 보냅니다).
- **Keychain(선택).** Claude OAuth 자격증명은 **갱신 버튼을 누를 때만** 읽습니다(설정, 또는 팝오버의 한도 행). 자동 폴링은 Keychain 을 건드리지 않으므로 비밀번호 프롬프트가 뜨지 않고, `~/.claude/.credentials.json` 이 있으면 매 폴마다 다시 읽어 `/login` 으로 계정을 바꿔도 갱신 버튼 없이 따라갑니다. 토큰은 메모리에만 두며 **앱 자체 Keychain 항목은 만들지 않습니다.** 자격증명 파일이 없으면 캐시 토큰이 만료될 때까지(또는 갱신 버튼을 누를 때까지) 한도는 이전 값으로 남습니다. 설정에서 끄면 한도 섹션만 숨겨집니다. Claude 계정이 여러 개면 갱신할 때 다른 설정 폴더의 항목도 폴더마다 한 번씩 읽고, 프롬프트를 거절하면 나머지는 묻지 않습니다.
- **포켓몬 데이터와 에셋**은 런타임에 PokéAPI에서 받아오며 `~/Library/Application Support/Tokedex/`에만 캐시됩니다. 생성된 개체값(IV·성별·특성·배운 기술 등)은 값이 변하지 않도록 로컬 파트너 세이브에 저장됩니다. 앱 바이너리와 릴리스 아티팩트에는 포켓몬 에셋이 포함되지 않습니다.

</details>

<h2><img src="assets/readme/h-license-ko.png" height="44" alt="라이선스 & 면책"></h2>

**MIT**: [LICENSE](LICENSE) 참고. MIT는 본 프로젝트의 **원본 소스 코드에만** 적용되며, 앱을 통해 접근하는 제3자의 상표·아트워크·데이터에 대한 권리는 부여하지 않습니다.

Tokedex는 **비공식·비상업 팬 프로젝트**입니다. **Nintendo, Game Freak, Creatures Inc., The Pokémon Company와 제휴·보증·후원·승인 관계가 없습니다.** "포켓몬(Pokémon)"과 관련 명칭·캐릭터·이미지는 각 권리자의 상표 및 저작물이며, 본 프로젝트는 어떤 포켓몬 지식재산에 대해서도 소유권이나 권리를 주장하지 않습니다.

- **앱 바이너리와 릴리스 아티팩트에는 포켓몬 에셋이 포함되지 않습니다.** 포켓몬 종 데이터와 스프라이트는 공개 [PokéAPI](https://pokeapi.co)에서 **런타임에** 받아 사용자 기기에 로컬 캐시되며, PokéAPI를 통해 제공되는 스프라이트 이미지의 권리는 각 권리자에게 있습니다.
- 저장소 문서(스크린샷과 애니메이션)에 보이는 포켓몬 이미지는 앱 기능 설명 목적으로만 표시됩니다.
- 본 앱은 **개인적·비상업적 용도로만** 무료 제공됩니다.
- 권리자께서 본 프로젝트에 대해 우려가 있으시면 이슈를 열거나 메인테이너에게 연락 주시면 신속히 대응하겠습니다.

*본 프로젝트는 어떠한 보증도 없이 "있는 그대로" 제공됩니다. 본 고지는 법률 자문이 아닙니다.*

<h2><img src="assets/readme/h-thanks-ko.png" height="44" alt="감사의 말"></h2>

Tokedex는 [chattymin](https://github.com/chattymin)님의 [PokeTokenBar](https://github.com/chattymin/PokeTokenBar)에서 출발했습니다. 그 뒤로 앱은 완전히 새로 만들어졌지만, 시작은 거기였습니다. 고맙습니다.

퓨전 스프라이트는 Pokémon Infinite Fusion 커뮤니티의 아티스트들이 그린 것입니다. 스프라이트마다 작가 표기는
[tokedex-fusion-sprites](https://github.com/KillianHzr/tokedex-fusion-sprites)에 함께 보관되어 있습니다. 고맙습니다.
