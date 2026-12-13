import SwiftUI

/// Thin accent line that tracks page load progress and fades out on completion.
struct ProgressLine: View {
    let progress: Double
    let isVisible: Bool

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Tokens.Colors.accent)
                .frame(width: proxy.size.width * min(max(progress, 0), 1))
                .animation(Tokens.Motion.progress, value: progress)
        }
        .frame(height: Tokens.Size.progressLine)
        .opacity(isVisible ? 1 : 0)
        .animation(Tokens.Motion.fade, value: isVisible)
        .accessibilityHidden(true)
    }
}

/// Subscribes to load progress on its own, so throttled progress ticks redraw only this line.
struct LoadProgressLine: View {
    @ObservedObject var progress: LoadProgress
    var isHidden = false

    var body: some View {
        ProgressLine(progress: progress.value, isVisible: progress.isVisible && !isHidden)
    }
}
