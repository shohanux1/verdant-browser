import SwiftUI

/// About (Calm style): centered mark and tagline, plain icon rows, version footer.
struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Tokens.Spacing.xxxl) {
                VStack(spacing: Tokens.Spacing.m) {
                    VerdantMark(size: Tokens.Size.markLarge)
                    Text(AppInfo.name)
                        .font(Tokens.Typography.display)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text("A fast, quiet browser.\nBuilt with SwiftUI and WebKit.")
                        .font(Tokens.Typography.callout)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, Tokens.Spacing.xxl)

                VStack(spacing: 0) {
                    NavigationLink { PrivacyInfoView() } label: {
                        AboutRow(title: "Privacy", symbol: "lock.shield")
                    }
                    NavigationLink { AcknowledgementsView() } label: {
                        AboutRow(title: "Acknowledgements", symbol: "heart.text.square")
                    }
                }

                Text("Version \(AppInfo.version) (\(AppInfo.build))")
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .padding(.horizontal, Tokens.Layout.screenPadding)
            .padding(.bottom, Tokens.Spacing.xxxl)
            .frame(maxWidth: Tokens.Size.maxReadableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AboutRow: View {
    let title: String
    let symbol: String

    var body: some View {
        HStack(spacing: Tokens.Spacing.l) {
            Image(systemName: symbol)
                .font(Tokens.Symbol.large)
                .accentSymbol()
                .frame(width: Tokens.Size.rowIcon)
            Text(title)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Colors.textPrimary)
            Spacer()
        }
        .frame(minHeight: Tokens.Size.fieldHeight)
        .contentShape(Rectangle())
    }
}

struct PrivacyInfoView: View {
    var body: some View {
        InfoPage(title: "Privacy", paragraphs: [
            "Verdant has no accounts, analytics, ads or tracking. Nothing you browse is sent to us.",
            "History, favorites and settings stay on this device. Website cookies and storage are kept by WebKit on this device so sites remember you.",
            "To show site icons, Verdant asks each saved or recently visited site for its icon directly. No other service is involved.",
            "Searches go to the search engine you choose in Settings. Sites you visit see your requests as they would in any browser.",
            "You can clear history, cache, cookies and site data at any time in Settings → Clear Website Data.",
        ])
    }
}

struct AcknowledgementsView: View {
    var body: some View {
        InfoPage(title: "Acknowledgements", paragraphs: [
            "Verdant is built entirely with Apple frameworks: SwiftUI, WebKit, AVKit and Network.",
            "It uses no third-party code. Symbols are SF Symbols.",
        ])
    }
}

private struct InfoPage: View {
    let title: String
    let paragraphs: [String]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.l) {
                ForEach(paragraphs, id: \.self) { paragraph in
                    Text(paragraph)
                        .font(Tokens.Typography.body)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                }
            }
            .padding(Tokens.Layout.screenPadding)
            .frame(maxWidth: Tokens.Size.maxReadableWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
