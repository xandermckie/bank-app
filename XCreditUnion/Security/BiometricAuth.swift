/// X Credit Union — Face ID / Touch ID via LocalAuthentication.
/// Why: biometrics stay on device; we only store a flag that the member opted in.
import Foundation
import LocalAuthentication

enum BiometricAuth {
    /// Human-readable biometry name for buttons and VoiceOver.
    static func biometryTitle() -> String {
        let context = LAContext()
        var error: NSError?
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Biometrics"
        }
    }

    /// True when the device can prompt for biometrics right now.
    static func canEvaluate() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    /// Prompts the system Face ID / Touch ID sheet.
    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use PIN"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
        } catch {
            // Do not log LAError details; they can include lockout state.
            return false
        }
    }
}
