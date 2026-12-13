import SwiftUI

/// Compact "Clear Data" sheet (Arc Search style): three toggles and one Clear button.
struct ClearDataSheet: View {
    @ObservedObject var library: LibraryStore
    @ObservedObject var settings: SettingsViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var selection = WebsiteDataCleaner.Selection()
    @State private var isConfirming = false
    @State private var isClearing = false

    var body: some View {
        VStack(spacing: Tokens.Spacing.xl) {
            ZStack {
                Text("Clear Data")
                    .font(Tokens.Typography.headline)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                HStack {
                    Spacer()
                    CloseButton { dismiss() }
                }
            }

            VStack(spacing: 0) {
                toggle("Clear History", isOn: $selection.history)
                divider
                toggle("Clear Cache", isOn: $selection.cache)
                divider
                toggle("Clear Cookies and Site Data", isOn: $selection.cookiesAndSiteData)
            }
            .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))

            if selection.cookiesAndSiteData {
                Text("Clearing cookies signs you out of most websites.")
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                isConfirming = true
            } label: {
                if isClearing {
                    ProgressView().tint(Tokens.Colors.onAccent)
                } else {
                    Text("Clear")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(selection.isEmpty || isClearing)
            .accessibilityIdentifier("clear-data-clear")
        }
        .padding(.horizontal, Tokens.Layout.screenPadding)
        .padding(.top, Tokens.Spacing.m)
        .padding(.bottom, Tokens.Spacing.l)
        .presentationDetents([.height(380), .medium])
        .presentationCornerRadius(Tokens.Radius.sheet)
        .presentationBackground(Tokens.Colors.surface)
        .confirmationDialog("Clear the selected data?", isPresented: $isConfirming, titleVisibility: .visible) {
            Button("Clear Data", role: .destructive) {
                Task { await clear() }
            }
        } message: {
            Text("This can't be undone.")
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Tokens.Colors.border)
            .frame(height: Tokens.Stroke.midrib)
            .padding(.leading, Tokens.Spacing.l)
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .font(Tokens.Typography.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .tint(Tokens.Colors.accent)
            .padding(.horizontal, Tokens.Spacing.l)
            .frame(minHeight: Tokens.Size.fieldHeight)
    }

    private func clear() async {
        isClearing = true
        await WebsiteDataCleaner.clear(selection, library: library, settings: settings)
        isClearing = false
        Haptics.success()
        dismiss()
    }
}
