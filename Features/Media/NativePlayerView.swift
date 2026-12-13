import AVKit
import SwiftUI

/// Owns the AVPlayer for one presentation and fully releases it on dismiss.
@MainActor
final class PlayerModel: ObservableObject {
    let player: AVPlayer

    init(url: URL) {
        player = AVPlayer(url: url)
    }

    deinit {
        Lifecycle.deinitialized("PlayerModel")
    }

    func start() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        } catch {
            Log.app.error("Audio session setup failed: \(error.localizedDescription, privacy: .public)")
        }
        player.play()
    }

    /// Stops playback and drops the item, which frees its decoded frames and network buffers.
    func release() {
        player.pause()
        player.replaceCurrentItem(with: nil)
    }
}

/// Plays direct media URLs (.mp4, .m4v, .mov, .m3u8) with AVKit.
struct NativePlayerView: View {
    let url: URL
    let onActiveChange: (Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var model: PlayerModel

    init(url: URL, onActiveChange: @escaping (Bool) -> Void) {
        self.url = url
        self.onActiveChange = onActiveChange
        _model = StateObject(wrappedValue: PlayerModel(url: url))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Done") { dismiss() }
                    .accessibilityIdentifier("player-done")
                    .font(Tokens.Typography.bodyEmphasized)
                    .foregroundStyle(Tokens.Colors.accent)
                    .frame(minHeight: Tokens.Size.minTapTarget)
                Spacer()
                Text(url.displayHost)
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, Tokens.Spacing.l)

            PlayerViewController(player: model.player)
        }
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .onAppear {
            model.start()
            onActiveChange(true)
        }
        .onDisappear {
            model.release()
            onActiveChange(false)
        }
    }
}

private struct PlayerViewController: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.videoGravity = .resizeAspect
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        if controller.player !== player {
            controller.player = player
        }
    }

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: ()) {
        controller.player = nil
    }
}
