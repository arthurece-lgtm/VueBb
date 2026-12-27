import SwiftUI
import VueBbCore

/// Panneau du bas : curseur d'âge, repères rapides, indicateurs, fiche d'étape et intensité.
struct ControlPanel: View {
    @Binding var ageMonths: Double
    @Binding var intensity: Double
    @State private var isExpanded = true

    private let shortcuts: [Double] = [0, 1, 2, 3, 4, 6, 9, 12, 24, 36]
    private let shortcutColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 5)

    var body: some View {
        let parameters = BabyVisionModel.parameters(ageMonths: ageMonths)
        let stage = AgeStages.stage(forAgeMonths: ageMonths)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(BabyVisionModel.ageLabel(ageMonths: ageMonths))
                    .font(.title2.bold())
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(isExpanded ? "Réduire le panneau" : "Agrandir le panneau")
            }

            Slider(value: $ageMonths,
                   in: BabyVisionModel.minAgeMonths...BabyVisionModel.maxAgeMonths,
                   step: 0.5)
                .accessibilityLabel("Âge du bébé")
                .accessibilityValue(BabyVisionModel.ageLabel(ageMonths: ageMonths))

            shortcutRow

            HStack(spacing: 12) {
                metric(title: "Netteté", value: parameters.acuityPercentLabel, detail: "≈ \(parameters.snellenLabel)")
                metric(title: "Couleurs", value: parameters.saturationPercentLabel, detail: "intensité")
            }

            if isExpanded {
                stageDetails(stage)
                intensityControl
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: - Sous-vues

    private var shortcutRow: some View {
        LazyVGrid(columns: shortcutColumns, spacing: 6) {
            ForEach(shortcuts, id: \.self) { months in
                let isSelected = abs(ageMonths - months) < 0.01
                Button {
                    ageMonths = months
                } label: {
                    Text(shortcutLabel(for: months))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(isSelected ? Color.accentColor : Color.white.opacity(0.15), in: Capsule())
                        .foregroundColor(isSelected ? .white : .primary)
                }
                .accessibilityLabel(BabyVisionModel.ageLabel(ageMonths: months))
            }
        }
    }

    private func shortcutLabel(for months: Double) -> String {
        switch months {
        case 12: return "1 an"
        case 24: return "2 ans"
        case 36: return "3 ans"
        default: return "\(Int(months))"
        }
    }

    private func metric(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundColor(.secondary)
            Text(value).font(.headline)
            Text(detail).font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func stageDetails(_ stage: AgeStage) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(stage.title).font(.subheadline.bold())
            ForEach(stage.lines, id: \.self) { line in
                Text("• \(line)").font(.footnote)
            }
            if let note = stage.note {
                Text(note).font(.caption).italic().foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var intensityControl: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Intensité du flou : ×\(intensityLabel)").font(.caption).foregroundColor(.secondary)
            Slider(value: $intensity, in: BabyVisionModel.intensityRange, step: 0.5)
                .accessibilityLabel("Intensité du flou")
                .accessibilityValue("×\(intensityLabel)")
        }
    }

    /// Le curseur avance par demi-pas : « 3 » ou « 3,5 ».
    private var intensityLabel: String {
        let whole = Int(intensity.rounded(.down))
        return intensity == intensity.rounded(.down) ? "\(whole)" : "\(whole),5"
    }
}
