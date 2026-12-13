import SwiftUI

/// HTTP authentication sheet (Rivian-style): circular close, centered title,
/// bordered fields with a show/hide toggle, full-width Sign In.
struct AuthSheet: View {
    let request: AuthRequest
    let onSignIn: (_ user: String, _ password: String) -> Void
    let onCancel: () -> Void

    private enum Field { case username, password }

    @State private var username: String
    @State private var password = ""
    @State private var revealsPassword = false
    @FocusState private var focusedField: Field?

    init(request: AuthRequest, onSignIn: @escaping (String, String) -> Void, onCancel: @escaping () -> Void) {
        self.request = request
        self.onSignIn = onSignIn
        self.onCancel = onCancel
        _username = State(initialValue: request.proposedUser ?? "")
    }

    private var canSubmit: Bool { !username.isEmpty && !password.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: Tokens.Spacing.xl) {
                HStack {
                    CloseButton(action: onCancel)
                    Spacer()
                }
                .padding(.leading, -Tokens.Spacing.s)

                VStack(spacing: Tokens.Spacing.s) {
                    Text("Sign in")
                        .font(Tokens.Typography.title)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(subtitle)
                        .font(Tokens.Typography.callout)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }

                if request.isRetry {
                    Label("Incorrect username or password", systemImage: "exclamationmark.circle.fill")
                        .font(Tokens.Typography.footnote)
                        .foregroundStyle(Tokens.Colors.warning)
                }

                VStack(spacing: Tokens.Spacing.m) {
                    TextField("Username", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.next)
                        .focused($focusedField, equals: .username)
                        .onSubmit { focusedField = .password }
                        .modifier(BorderedField(isFocused: focusedField == .username))

                    HStack(spacing: 0) {
                        Group {
                            if revealsPassword {
                                TextField("Password", text: $password)
                            } else {
                                SecureField("Password", text: $password)
                            }
                        }
                        .textContentType(.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .focused($focusedField, equals: .password)
                        .onSubmit(submit)

                        Button {
                            revealsPassword.toggle()
                            focusedField = .password
                        } label: {
                            Image(systemName: revealsPassword ? "eye" : "eye.slash")
                                .font(Tokens.Symbol.row)
                                .foregroundStyle(Tokens.Colors.textSecondary)
                                .frame(width: Tokens.Size.minTapTarget, height: Tokens.Size.minTapTarget)
                        }
                        .accessibilityLabel(revealsPassword ? "Hide password" : "Show password")
                    }
                    .modifier(BorderedField(isFocused: focusedField == .password))
                }

                Button("Sign In", action: submit)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!canSubmit)
            }
            .padding(.horizontal, Tokens.Layout.screenPadding)
            .padding(.top, Tokens.Spacing.m)
            .padding(.bottom, Tokens.Spacing.xxl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Tokens.Radius.sheet)
        .presentationBackground(Tokens.Colors.surface)
        .task { focusedField = username.isEmpty ? .username : .password }
    }

    private var subtitle: String {
        if let realm = request.realm, !realm.isEmpty {
            return "\(request.host) · \(realm)"
        }
        return request.host
    }

    private func submit() {
        guard canSubmit else { return }
        onSignIn(username, password)
    }
}

private struct BorderedField: ViewModifier {
    let isFocused: Bool

    func body(content: Content) -> some View {
        content
            .font(Tokens.Typography.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .padding(.leading, Tokens.Spacing.l)
            .frame(height: Tokens.Size.fieldHeight)
            .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous)
                    .strokeBorder(isFocused ? Tokens.Colors.accent : Tokens.Colors.border, lineWidth: Tokens.Stroke.focus)
            }
    }
}
