import SwiftUI

struct FavoriteDraft: Identifiable {
    let id = UUID()
    /// The favorite being edited; nil while adding a new one.
    let favoriteID: UUID?
    var title: String
    var address: String

    init(favorite: Favorite? = nil) {
        favoriteID = favorite?.id
        title = favorite?.title ?? ""
        address = favorite?.url.absoluteString ?? ""
    }

    var resolvedURL: URL? { URLResolver.webPageURL(from: address) }
}

/// Add or edit a favorite: title + validated address.
struct FavoriteEditSheet: View {
    let onSave: (FavoriteDraft) -> Void
    let onDelete: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: FavoriteDraft
    @FocusState private var focusesAddress: Bool

    init(draft: FavoriteDraft, onSave: @escaping (FavoriteDraft) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: draft)
    }

    private var isAddressValid: Bool { draft.resolvedURL != nil }
    private var showsError: Bool { !draft.address.trimmingCharacters(in: .whitespaces).isEmpty && !isAddressValid }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Optional", text: $draft.title)
                }
                Section {
                    TextField("example.com", text: $draft.address)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusesAddress)
                } header: {
                    Text("Address")
                } footer: {
                    if showsError {
                        Text("Enter a web address, like example.com.")
                            .foregroundStyle(Tokens.Colors.destructive)
                    }
                }
                if let id = draft.favoriteID {
                    Section {
                        Button("Remove Favorite", role: .destructive) {
                            onDelete(id)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tokens.Colors.background)
            .navigationTitle(draft.favoriteID == nil ? "Add Favorite" : "Edit Favorite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("favorite-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isAddressValid)
                }
            }
        }
        .tint(Tokens.Colors.accent)
        .presentationDetents([.medium])
        .presentationCornerRadius(Tokens.Radius.sheet)
        .task { focusesAddress = draft.favoriteID == nil }
    }
}
