import SwiftUI

/// The difficulty slider, from 5% (half the tokens) to 10%, the one difficulty and the hardest (Killian, 2026-12-09).
/// The value applies on Save, the egg or stage in progress keeping its fraction. Not shown for now (Killian,
/// 2026-12-09): `CompanionStore.setDifficulty` and the saved value keep working, to show it again later.
@MainActor
struct DifficultySettingsSection: View {
    let companion: CompanionStore
    @State private var draft: Double

    init(companion: CompanionStore) {
        self.companion = companion
        _draft = State(initialValue: companion.growthDifficulty)
    }

    private var l: L { companion.l }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(text: l.difficultySectionTitle).padding(.leading, 4)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Slider(value: Binding(get: { draft * 100 }, set: { draft = ($0 / 100) }),
                           in: (PokemonBalance.difficultyRange.lowerBound * 100)...(PokemonBalance.difficultyRange.upperBound * 100),
                           step: 1)
                        .accessibilityLabel(l.difficultySectionTitle)
                        .accessibilityHint(l.difficultyScaleHint)
                    Text(l.difficultyValue(draft))
                        .font(.caption).monospacedDigit().frame(width: 40, alignment: .trailing)
                }
                HStack {
                    Text(l.difficultyLowLabel)
                    Spacer()
                    Text(l.difficultyHighLabel)
                }
                .font(.caption2).foregroundStyle(.secondary).padding(.trailing, 50)
                .accessibilityHidden(true)
                Text(l.difficultyFootnote).font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .designSurface()
            if abs(draft - companion.growthDifficulty) > 0.0001 {
                HStack {
                    Spacer()
                    Button(l.save) { companion.setDifficulty(draft) }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}
