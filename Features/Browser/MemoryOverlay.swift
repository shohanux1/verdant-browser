#if DEBUG
import SwiftUI

/// DEBUG-only readout of the app process's physical footprint, refreshed every second.
/// WebKit's content, GPU and networking processes are separate and not included.
struct MemoryOverlay: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            Text(MemoryFootprint.current().map(MemoryFootprint.formatted) ?? "—")
                .font(Tokens.Typography.captionEmphasized.monospacedDigit())
                .foregroundStyle(Tokens.Colors.textPrimary)
                .padding(.horizontal, Tokens.Spacing.s)
                .padding(.vertical, Tokens.Spacing.xs)
                .background { ChromeBackground(shape: Capsule(), showsShadow: false) }
        }
        .padding(.trailing, Tokens.Spacing.l)
        .allowsHitTesting(false)
        .accessibilityLabel("Memory footprint")
    }
}
#endif
