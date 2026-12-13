import SwiftUI

/// The in-app version of the app icon: a leaf on a dark rounded square.
struct VerdantMark: View {
    var size: CGFloat = Tokens.Size.markSmall

    private var radius: CGFloat { size * 0.27 }

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(colors: Tokens.Colors.markBackground, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Image(systemName: "leaf.fill")
                    .font(.system(size: size * 0.48, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(colors: Tokens.Colors.markLeaf, startPoint: .topTrailing, endPoint: .bottomLeading)
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Tokens.Colors.border, lineWidth: Tokens.Stroke.midrib)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
