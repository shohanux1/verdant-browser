import SwiftUI

/// A site's icon at exactly the displayed size, with a placeholder until (or unless) it loads.
struct FaviconImage<Placeholder: View>: View {
    let url: URL
    let size: CGFloat
    @ViewBuilder let placeholder: () -> Placeholder

    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            } else {
                placeholder()
            }
        }
        .task(id: url.host) {
            image = await FaviconLoader.shared.icon(for: url, pixelSize: Int((size * displayScale).rounded(.up)))
        }
    }
}
