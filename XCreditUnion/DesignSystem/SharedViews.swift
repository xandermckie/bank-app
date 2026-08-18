/// X Credit Union — reusable chrome: demo banner, buttons, fields, success.
/// Keep styling here so feature screens stay layout-only.
import SwiftUI

/// Persistent legal strip so this prototype cannot be mistaken for a live FI.
struct DemoBanner: View {
    var compact = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.shield")
                .accessibilityHidden(true)
            Text(compact
                 ? "DEMO — not a real credit union"
                 : "DEMO APP — Not a real financial institution. Fake data. Not NCUA insured.")
                .font(.caption.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(XCUTheme.onRed)
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 6 : 8)
        .background(XCUTheme.brandRed)
        .accessibilityElement(children: .combine)
    }
}

/// Primary navy CTA. Height stays ≥ 44pt; busy state disables the control.
struct PrimaryButton: View {
    let title: String
    var isBusy = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .font(.headline)
                    .opacity(isBusy ? 0 : 1)
                if isBusy {
                    ProgressView()
                        .tint(XCUTheme.onPrimary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: XCUTheme.buttonHeight)
            .foregroundStyle(XCUTheme.onPrimary)
            .background(enabled && !isBusy ? XCUTheme.primaryFill : XCUTheme.primaryFill.opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .disabled(!enabled || isBusy)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .foregroundStyle(XCUTheme.primary)
    }
}

struct DestructiveButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(role: .destructive, action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
        }
    }
}

/// Labeled field. Placeholder is never the only label (WCAG).
struct LabeledField<Content: View>: View {
    let title: String
    var hint: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(XCUTheme.foreground)
            content()
            if let hint {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(XCUTheme.muted)
            }
        }
    }
}

struct XCUTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType?
    var systemImage: String

    @State private var reveal = false

    var body: some View {
        LabeledField(title: title) {
            HStack {
                Image(systemName: systemImage)
                    .foregroundStyle(XCUTheme.muted)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Group {
                    if isSecure && !reveal {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboard)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                .textContentType(contentType)
                if isSecure {
                    Button {
                        reveal.toggle()
                    } label: {
                        Image(systemName: reveal ? "eye.slash" : "eye")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(reveal ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 4)
            .overlay(alignment: .bottom) {
                Rectangle().fill(XCUTheme.border).frame(height: 1)
            }
        }
    }
}

struct ErrorText: View {
    let message: String?

    var body: some View {
        if let message, !message.isEmpty {
            Text(message)
                .font(.footnote)
                .foregroundStyle(XCUTheme.brandRed)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isStaticText)
        }
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(XCUTheme.muted)
    }
}

struct XCUCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(XCUTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: XCUTheme.cardRadius, style: .continuous))
    }
}

struct StatusChip: View {
    let status: RailStatus

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(status.rawValue.capitalized)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .accessibilityLabel("Status \(status.rawValue)")
    }

    private var icon: String {
        switch status {
        case .posted: return "checkmark.circle"
        case .pending: return "clock"
        case .scheduled: return "calendar"
        case .rejected: return "xmark.octagon"
        case .cancelled: return "minus.circle"
        }
    }

    private var color: Color {
        switch status {
        case .posted: return XCUTheme.success
        case .pending, .scheduled: return XCUTheme.primary
        case .rejected, .cancelled: return XCUTheme.brandRed
        }
    }
}

struct FlowSuccessView: View {
    let title: String
    let message: String
    let confirmation: String
    let doneTitle: String
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(XCUTheme.success)
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(XCUTheme.muted)
                .multilineTextAlignment(.center)
            Text("Confirmation \(confirmation)")
                .font(.body.monospaced())
                .privacySensitive()
            PrimaryButton(title: doneTitle, action: onDone)
        }
        .padding(24)
    }
}

struct AmountField: View {
    @Binding var text: String

    var body: some View {
        LabeledField(title: "Amount", hint: "US dollars") {
            HStack {
                Text("$")
                    .foregroundStyle(XCUTheme.muted)
                TextField("0.00", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.title3.monospacedDigit())
                    .accessibilityLabel("Amount in dollars")
            }
            .padding(.vertical, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(XCUTheme.border).frame(height: 1)
            }
        }
    }
}

/// Original wordmark. Intentionally not the three-seal Public Safety CU lockup.
struct XCUWordmark: View {
    var light = true

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(light ? Color.white : XCUTheme.primaryFill, lineWidth: 3)
                    .frame(width: 64, height: 64)
                Text("X")
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(light ? Color.white : XCUTheme.primaryFill)
                Rectangle()
                    .fill(XCUTheme.brandRed)
                    .frame(width: 36, height: 3)
                    .offset(y: 18)
            }
            .accessibilityHidden(true)
            VStack(spacing: 2) {
                Text("X CREDIT UNION")
                    .font(.title3.weight(.bold))
                    .tracking(1.2)
                Text("First responders • Prototype")
                    .font(.caption)
            }
            .foregroundStyle(light ? Color.white : XCUTheme.foreground)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("X Credit Union")
    }
}

struct LegalStubView: View {
    let title: String
    let bodyText: String

    var body: some View {
        ScrollView {
            Text(bodyText)
                .font(.body)
                .padding()
        }
        .navigationTitle(title)
        .background(XCUTheme.background)
    }
}

enum LegalCopy {
    static let privacy = """
    X Credit Union prototype privacy notice (demo)

    This app is a user-experience prototype. It is not a real credit union, bank, or broker-dealer. It does not collect production member data, does not send information to a live core processor, and is not insured by the NCUA or any government agency.

    Fake credentials and balances live in memory on this device. A session token and PIN hash are stored in the iOS Keychain on this device only.

    Do not enter real Social Security numbers, real account numbers from another institution you do not intend to use for a demo, or real passwords you use elsewhere.
    """

    static let terms = """
    X Credit Union prototype terms (demo)

    This software is a demonstration for internal product discussion. It cannot open real accounts, move real money, originate loans, or provide investment advice.

    Investment screens are simulated. Investments in a real product would not be NCUA insured and could lose principal.

    You agree not to represent this app as an official financial product.
    """
}
