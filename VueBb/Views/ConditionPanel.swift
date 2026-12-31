import SwiftUI
import VueBbCore

/// Panneau du bas en mode « défaut visuel » : description, sévérité et retour à la vue de bébé.
struct ConditionPanel: View {
    let condition: VisionCondition
    @Binding var severity: Double
    let onBackToBaby: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(condition.title).font(.title3.bold())
                Spacer()
                Button("Vue de bébé", action: onBackToBaby)
                    .font(.footnote.weight(.semibold))
            }

            Text(condition.summary).font(.footnote)

            VStack(alignment: .leading, spacing: 2) {
                Text("Sévérité : \(VisionCondition.severityLabel(severity))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Slider(value: $severity, in: VisionCondition.severityRange)
                    .accessibilityLabel("Sévérité")
                    .accessibilityValue(VisionCondition.severityLabel(severity))
            }

            Text("Simulation illustrative, non médicale.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
