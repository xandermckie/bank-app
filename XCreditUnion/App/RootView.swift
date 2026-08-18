/// X Credit Union — root phase router and idle lock on backgrounding.
import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch app.phase {
            case .ready:
                MainTabView()
            case .locked:
                LockScreenView()
            default:
                NavigationStack {
                    switch app.phase {
                    case .login:
                        LoginView()
                    case .mfa(let id, let code, let masked):
                        MFAView(challengeId: id, demoCode: code, masked: masked)
                    case .pinSetup:
                        PINSetupView()
                    case .biometricSetup:
                        BiometricSetupView()
                    default:
                        EmptyView()
                    }
                }
            }
        }
        .animation(XCUMotion.standard(reduceMotion), value: phaseID)
        .onChange(of: scenePhase) { _, phase in
            // Lock on background so a captured device cannot sit unlocked. Inactive is skipped so Control Center / Face ID do not bounce the lock screen.
            if phase == .background, app.phase == .ready {
                app.lock()
            }
            if phase == .active { app.ping() }
        }
    }

    private var phaseID: String {
        switch app.phase {
        case .login: return "login"
        case .mfa: return "mfa"
        case .pinSetup: return "pin"
        case .biometricSetup: return "bio"
        case .locked: return "locked"
        case .ready: return "ready"
        }
    }
}
