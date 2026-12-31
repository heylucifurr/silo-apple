#if os(iOS)
import SwiftUI

/// The top bar's Remote button. It opens the sheet with what plays and the
/// TVs. At rest it is a bare glyph; while a TV is engaged it is a filled disc,
/// so the bar shows at a glance that Play goes to the TV.
struct WeFlixControlModeButton: View {
    let controller: WeFlixControlClient
    let onChooseTarget: () -> Void

    var body: some View {
        Button(action: onChooseTarget) {
            buttonLabel(isActive: controller.remotePlaybackEngaged)
        }
        .buttonStyle(.plain)
        .weFlixControlAccessibility(controller)
    }

    private func buttonLabel(isActive: Bool) -> some View {
        Image(systemName: isActive ? "appletvremote.gen4.fill" : "appletvremote.gen4")
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(isActive ? Color.weFlixBackground : Color.weFlixOnSurface)
            .frame(width: WeFlixTheme.topBarIconHitSize, height: WeFlixTheme.topBarIconHitSize)
            .background {
                if isActive {
                    Circle()
                        .fill(Color.weFlixOnSurface)
                        .frame(width: Self.activeDiscSize, height: Self.activeDiscSize)
                }
            }
            .contentShape(Rectangle())
    }

    /// Smaller than the 44pt hit area, so the disc sits level with the
    /// profile picture beside it.
    private static let activeDiscSize: CGFloat = 34
}

extension WeFlixControlClient {
    /// "Connected to Living Room", or "Reconnecting to Living Room…" while
    /// the link is down. Nil when no TV is engaged.
    var engagedStatus: LocalizedStringResource? {
        guard remotePlaybackEngaged, let name = engagedTargetName else { return nil }
        return isReconnecting ? .remoteReconnectingTo(name) : .castRemoteConnectedTo(name)
    }
}

extension View {
    /// VoiceOver reads an engaged Remote button with its TV: "Connected to
    /// Living Room".
    func weFlixControlAccessibility(_ controller: WeFlixControlClient) -> some View {
        accessibilityLabel(Text(.castPickerRemoteControl))
            .accessibilityValue(controller.engagedStatus.map { Text($0) } ?? Text(verbatim: ""))
    }
}

#if DEBUG
#Preview {
    HStack(spacing: 20) {
        WeFlixControlModeButton(controller: WeFlixControlClient(), onChooseTarget: {})
    }
    .padding()
    .background(Color.weFlixBackground)
}
#endif
#endif
