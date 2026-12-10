---
summary: "How a version is published (release.yml on every push to main) and installed (the in-app update from releases), what goes with it, and the traps of the release gates."
read_when:
  - a merge into main is coming (each one is published as a version for every player)
  - the release workflow failed, or a published version must be checked or rehearsed
  - the in-app update, scripts/build-app.sh, fetch-release.sh, next-version.sh or publish-release.sh change
  - 버전을 배포할 때 (자연어 트리거 포함: "배포해줘", "릴리스 올려줘", "패치 배포")
  - UI 를 바꿔 스크린샷·랜딩을 갱신해야 할 때
---

# Publishing a version

The branch rules (everything to `release`, `main` only on the owner's word) are in `CLAUDE.md`. This document is what
happens from the merge into `main` to the player's app, and what goes with each version.

## 1. Every push to main is a version

`.github/workflows/release.yml` runs on every push to `main` (and by hand, `workflow_dispatch`), on macos-15, in
`KillianHzr/Tokedex` only:

1. `swift build` and `./scripts/test-gate.sh`, as `ci.yml` does.
2. The "Tokedex Releases" certificate, from the secrets `SIGNING_CERTIFICATE` (base64 .p12) and `SIGNING_PASSWORD`,
   into a temporary keychain that goes away with the runner.
3. `scripts/publish-release.sh`:
   - Nothing to do when the commit already carries a `vX.Y.Z` tag (a run again, by hand).
   - The version: `scripts/next-version.sh`, the latest plain `vX.Y.Z` tag plus one in the last place, never at or
     below the version local builds have (`VERSION="${PTB_VERSION:-3.0.0}"` in `scripts/build-app.sh`; 2.5.6 until
     Tokedex 3, the fusions, published as 3.0.1). The first
     release is therefore 2.5.7, or the next patch after the highest `v*` tag the repository holds (it may still hold
     the tags of the project Tokedex came from). Nobody bumps a number by hand. Only patches are automatic: for a
     minor or major step, raise that default in `build-app.sh` (to 2.6.0, say) in the merge, and the release is the
     patch after it (2.6.1), local builds saying 2.6.0.
   - The app: `PTB_VERSION=<version> PTB_REQUIRE_STABLE_SIGN=1 PTB_NO_INSTALL=1 ./scripts/build-app.sh`, universal
     (arm64 + x86_64), signed with `CODESIGN_IDENTITY="Tokedex Releases"`, not installed. It is refused unless its
     signature names a `certificate leaf` (never ad hoc), verifies with `--deep --strict`, carries that version and
     both architectures.
   - `build/Tokedex.zip` (`ditto -c -k --keepParent`).
   - The notes: the What's New entries (`Changelog.swift`) the previous release did not have, read by id from the
     previous release's `Changelog.swift` (the latest `v*` tag that has one, else where `main` was before the push),
     printed by the app itself (`Tokedex --release-notes <ids>`): English first, then the seven other languages.
   - `gh release create vX.Y.Z Tokedex.zip --target <commit> --latest`. GitHub gives every asset a SHA-256 digest;
     the app checks the download against it.

The job's check run is also what the builds from before releases wait for (section 3): they offer a commit of `main`
only once its checks passed, that is once its release is out. A failed job leaves the commit red: nothing is
published, nothing is offered, and the next push (or a run by hand) publishes the version.

The certificate is made once and kept in the owner's login keychain and in the repository's secrets. Never make
another one while the app has players: macOS would no longer know the app from one version to the next, and every
player would have to allow its Keychain reads again.

## 2. The in-app update

`UpdateChecker` asks GitHub's `releases/latest` on the web (no account) at launch and when the popover opens, at most
every 30 minutes, 10 after a failed check. A release is offered when its version is newer by number
(`Release.isNewer`) than the app's `CFBundleShortVersionString`; a tag that is not a plain `vX.Y.Z`, an answer without
`Tokedex.zip` and its digest, or a download outside github.com is a failed check. The banner, "Skip this version"
(`skippedUpdateVersion`) and Settings work as before; Settings says when a check got no answer.

One press (`applyUpdate`): `Tokedex.zip` is downloaded, then `Installer` checks the SHA-256 against GitHub's digest,
the bundle identifier, the version, and `codesign --verify --deep --strict`; copies the new app beside the old one
(`.Tokedex.app.new`), moves the old aside, puts the new in place, and puts the old back if that fails. Only then does
the app ask a small shell to `open` it again once this process is gone (waited for by pid), and quit. An app whose
folder cannot be written (opened from Downloads, macOS runs it from a read-only copy) is told to move to Applications,
and nothing is touched. The update status file (`update-status` in Application Support) says `running`, `success`, or
the error, which a relaunch within the hour shows again.

Rehearse without GitHub: a folder with `release.json` (GitHub's answer) and `Tokedex.zip`, then
`open -n --env PTB_UPDATE_FEED=<folder> /Applications/Tokedex.app`.

## 3. The builds from before releases

Every app installed before the first release was built from the sources, says 2.5.6, and runs the commit-based
updater: it offers the newest green commit of `main` and runs `scripts/build-app.sh` in its own copy of the sources
(`~/Library/Application Support/Tokedex/src`, or `PokeTokenBar/src` for the app from before the rename). In such a
copy, and only there, `build-app.sh` installs the latest published release instead of compiling
(`scripts/fetch-release.sh`, the same checks as `Installer`), in the same swap as a local build, then switches an app
from before the rename to Tokedex as before. One press moves those players to the signed release; from then on the
in-app update above takes over.

A player with a local patch (`~/Library/Application Support/Tokedex/local.patch`) keeps the build from the sources, and
so does a release that cannot be fetched or checked. Such a build says 2.5.6 and runs the new updater, which offers the
latest release.

Local builds (`./scripts/build-app.sh`) are unchanged: version 2.5.6, signed "Tokedex Local" (or ad hoc), installed in
`/Applications`. Being 2.5.6 they are offered every release. Do not take that offer on a build of `release` that `main`
does not hold: it would install an older `main` (defect log, "Different from main, or newer, is not after this build").

## 4. Before the merge into main: docs and images

문서·이미지 갱신은 `main` 머지(= 버전 공개) 전에 한다. "할까요?" 묻지 말고 무조건 한다.
`./scripts/release.sh --check-only` 로 경고를 확인한 뒤 아래를 모두 반영한다.

- **README.md/ko/ja**: 기능 목록·how-it-works·스크린샷 참조.
- **랜딩(gh-pages orphan 브랜치) — 필수.** `git worktree add /tmp/ptb-ghpages gh-pages` → `index.html`
  기능 카드(f#) + i18n 사전(en/ko/ja 동시·키 정합) 갱신 → 커밋 → `git push origin gh-pages` →
  `git worktree remove`. (Pages 자동 재빌드. 커밋은 gh-pages log 모방 = `landing:` 프리픽스.)
- **스크린샷(`assets/`)**: UI(`Sources/Tokedex/UI/`) 변경 시 재생성. 기존 방식 = **HTML 렌더**
  (팝오버 라이브 캡처 아님) — Chrome `--headless --screenshot --force-device-scale-factor=2` 로 다크
  팝오버를 720px PNG 로 그린다. 애니 GIF(home)는 프레임 합성 후 `gifsicle -O3 --lossy` 로 최적화
  (PIL 재인코딩 단독은 용량 팽창 주의). 언어별 이미지(`settings.png`/`-ko`/`-ja` 등) 각 README 참조.
- **README 그림·영상(`assets/readme/`)**: 프로덕션 SwiftUI 뷰를 샘플 저장·사용량·한도로 그린 것이다(실제 사용자
  데이터는 읽지 않는다). 가짜 홈(`CFFIXED_USER_HOME`, `PTB_STATE_DIR`)에서 `PTB_README_DIR=<shots>`(그림)와
  `PTB_README_FILM_DIR=<films>`(영상 프레임)로 `swift test --filter ReadmeShotsTests` 를 돌린 뒤
  `python3 scripts/readme/compose.py <shots> <films>` 가 픽셀 아트 틀과 en/ko/ja 애니메이션 WebP 를 만든다.
- homebrew-tap cask caveat.

### 게이트의 함정

- `release.sh` 문서검토는 *커밋된* 상태를 비교 → 스크린샷을 스테이징만 하면 경고 프롬프트가
  여전히 뜬다. 갱신을 미리 커밋한다.
- **신규 기능 = 신규 에셋 (하드 게이트, 프롬프트로 못 넘김).** 직전 태그 이후 `Sources/**/UI/` 를 건드린
  `feat:` 커밋이 있는데 `assets/` 에 **새로 추가된** 파일이 없으면 `release.sh` 가 중단한다
  (**예외 없음** — 통과시키려면 에셋을 만들거나 커밋 타입을 바꿔야 한다). 기존 staleness 검사는 "에셋이 하나라도 바뀌었나"만
  보기 때문에 **기존 스크린샷만 다시 그려도 통과**한다 — 2.5.0 에서 플로팅 펫이 이미지 없이 나간 경로가
  정확히 이것이다(`settings.png` 를 갱신해 둔 탓에 조용히 통과). 갱신(stale)과 커버리지(신규)는 다른 질문이다.

`scripts/release.sh` itself is the manual release of the project Tokedex came from (`RELEASE.md`). It only runs
`--check-only` here: versions are published by `release.yml`.

## 5. Checking a published version

- `PTB_LIVE_RELEASE=1 swift test --filter testTheLatestReleaseOnGitHubIsInstallable`: reads the latest release on
  GitHub, downloads it and makes every check the update makes, read only.
- `PTB_LIVE_UPDATE=<an older Tokedex.app> swift test --filter testAnOlderAppBecomesTheLatest`: updates a copy of that
  app over the web, the way the button does.
- `PTB_INSTALLED=<version> swift test --filter ZZUpdateProbe`: what an app of that version is offered.
- Once the Homebrew cask exists: `brew upgrade --cask tokedex`.
