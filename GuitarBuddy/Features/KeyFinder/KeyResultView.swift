import SwiftUI

struct KeyResultView: View {
    let result: KeyMatchResult
    let alternatives: [MusicalKey]

    var body: some View {
        VStack(spacing: 8) {
            Text(headline)
                .font(.title.bold())
                .accessibilityIdentifier("keyResultHeadline")
            Text("\(Int(result.confidence * 100))% confidence")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let key = result.key, !result.isAmbiguous {
                Text("Chords in \(key.name): \(key.diatonicChords.map(\.displayName).joined(separator: "  "))")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("diatonicChords")
            }

            if !alternatives.isEmpty {
                Text("Also fits: \(alternatives.map(\.name).joined(separator: ", "))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("alternativeKeys")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var headline: String {
        guard let key = result.key, !result.isAmbiguous else { return "Ambiguous" }
        return key.name
    }
}

#Preview {
    KeyResultView(
        result: KeyMatchResult(key: MusicalKey(tonic: .c), confidence: 1.0, isAmbiguous: false),
        alternatives: [MusicalKey(tonic: .g), MusicalKey(tonic: .f)]
    )
}
