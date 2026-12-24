import SwiftUI

struct ShareholderShowcaseView: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    let name: String

    var body: some View {
        HStack(spacing: 12) {
            Text(name)
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 8)

            Image(systemName: "waveform")
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.format("ui.about.shareholder.accessibility", name))
    }
}
