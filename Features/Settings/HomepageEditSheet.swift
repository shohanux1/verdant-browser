import SwiftUI

/// "Edit Homepage" (Retro "Edit Homebase" style): Cancel / title / Save and one validated field.
struct HomepageEditSheet: View {
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @FocusState private var isFocused: Bool

    init(current: String, onSave: @escaping (String) -> Void) {
        self.onSave = onSave
        _text = State(initialValue: current)
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var resolved: URL? { URLResolver.webPageURL(from: trimmed) }
    private var isValid: Bool { trimmed.isEmpty || resolved != nil }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Tokens.Spacing.s) {
                Text("Homepage")
                    .font(Tokens.Typography.sectionHeader)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .padding(.leading, Tokens.Spacing.m)

                TextField("example.com", text: $text)
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isFocused)
                    .onSubmit(save)
                    .padding(.horizontal, Tokens.Spacing.l)
                    .frame(height: Tokens.Size.fieldHeight)
                    .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous)
                            .strokeBorder(isValid ? Tokens.Colors.border : Tokens.Colors.destructive, lineWidth: Tokens.Stroke.focus)
                    }

                Text(isValid ? "Leave empty to use the Verdant start page." : "Enter a web address, like example.com.")
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(isValid ? Tokens.Colors.textSecondary : Tokens.Colors.destructive)
                    .padding(.leading, Tokens.Spacing.m)

                Spacer()
            }
            .padding(.horizontal, Tokens.Layout.screenPadding)
            .padding(.top, Tokens.Spacing.xxl)
            .background(Tokens.Colors.background.ignoresSafeArea())
            .navigationTitle("Edit Homepage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("homepage-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!isValid)
                }
            }
        }
        .tint(Tokens.Colors.accent)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(Tokens.Radius.sheet)
        .task { isFocused = true }
    }

    private func save() {
        guard isValid else { return }
        onSave(resolved?.absoluteString ?? "")
        dismiss()
    }
}
