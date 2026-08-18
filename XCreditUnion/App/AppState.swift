/// X Credit Union — session, caches, and idle lock.
/// Why one observable: tabs share accounts/inbox without a forest of environment objects.
import Foundation
import Observation
import SwiftUI

enum AppPhase: Equatable {
    case login
    case mfa(challengeId: String, demoCode: String, masked: String)
    case pinSetup
    case biometricSetup
    case locked
    case ready
}

@MainActor
@Observable
final class AppState {
    var phase: AppPhase = .login
    var member: Member?
    var accounts: [Account] = []
    var inbox: [InboxItem] = []
    var settings: MemberSettings?
    var errorMessage: String?
    var isBusy = false
    /// Shown in the MFA demo banner so a pitch can continue without SMS.
    var lastDemoCode: String?

    let api = BankAPIClient()

    private var token: String?
    private var lastInteraction = Date()
    private var idleTimer: Timer?

    var unreadCount: Int { inbox.filter { !$0.read }.count }

    var hideBalances: Bool { settings?.hideBalances ?? false }

    var timeoutSeconds: Int {
        settings?.sessionTimeoutSeconds ?? SessionRules.defaultTimeoutSeconds
    }

    init() {
        restoreLockIfNeeded()
        startIdleTimer()
    }

    /// Call on any member interaction so the idle lock stays honest.
    func ping() {
        lastInteraction = Date()
    }

    func signIn(username: String, password: String, remember: Bool) async {
        await run {
            let response = try await api.login(username: username, password: password)
            lastDemoCode = response.demoCode
            if remember {
                rememberUsername(username)
            }
            phase = .mfa(challengeId: response.challengeId, demoCode: response.demoCode, masked: response.maskedDestination)
        }
    }

    func enroll(fullName: String, username: String, password: String, eligibility: String) async {
        await run {
            let response = try await api.enroll(fullName: fullName, username: username, password: password, eligibility: eligibility)
            lastDemoCode = response.demoCode
            rememberUsername(username)
            phase = .mfa(challengeId: response.challengeId, demoCode: response.demoCode, masked: response.maskedDestination)
        }
    }

    func verifyMFA(code: String) async {
        guard case let .mfa(id, _, _) = phase else { return }
        await run {
            let session = try await api.verifyMFA(challengeId: id, code: code)
            try KeychainStore.set(session.token, for: KeychainKey.sessionToken)
            token = session.token
            member = session.member
            try await refreshAll()
            if KeychainStore.data(for: KeychainKey.pinHash) == nil {
                phase = .pinSetup
            } else if BiometricAuth.canEvaluate(),
                      KeychainStore.string(for: KeychainKey.biometricEnabled) != "true" {
                phase = .biometricSetup
            } else {
                phase = .ready
            }
        }
    }

    func savePIN(_ pin: String) {
        guard PINRules.isValid(pin) else {
            errorMessage = "PIN must be 6 digits."
            return
        }
        let blob = PINHasher.hash(pin: pin, salt: PINHasher.makeSalt())
        try? KeychainStore.set(blob, for: KeychainKey.pinHash)
        guard phase == .pinSetup else { return }
        if BiometricAuth.canEvaluate() {
            phase = .biometricSetup
        } else {
            phase = .ready
        }
    }

    func skipPIN() {
        if BiometricAuth.canEvaluate() {
            phase = .biometricSetup
        } else {
            phase = .ready
        }
    }

    func enableBiometrics(_ enabled: Bool) async {
        if enabled {
            let ok = await BiometricAuth.authenticate(reason: "Enable \(BiometricAuth.biometryTitle()) for X Credit Union")
            try? KeychainStore.set(ok ? "true" : "false", for: KeychainKey.biometricEnabled)
        } else {
            try? KeychainStore.set("false", for: KeychainKey.biometricEnabled)
        }
        if let token {
            settings = try? await api.patchSettings(token: token, body: ["faceIDEnabled": enabled])
        }
        if phase == .biometricSetup {
            phase = .ready
        }
    }

    func unlockWithPIN(_ pin: String) -> Bool {
        guard let stored = KeychainStore.data(for: KeychainKey.pinHash), PINHasher.verify(pin: pin, stored: stored) else {
            errorMessage = "That PIN does not match."
            return false
        }
        return finishUnlock()
    }

    func unlockWithBiometrics() async {
        let ok = await BiometricAuth.authenticate(reason: "Unlock X Credit Union")
        if ok {
            _ = finishUnlock()
        } else {
            errorMessage = "\(BiometricAuth.biometryTitle()) was not successful. Use your PIN."
        }
    }

    func lock() {
        guard phase == .ready || phase == .locked else { return }
        if token != nil {
            phase = .locked
        }
    }

    func signOut() async {
        if let token { await api.logout(token: token) }
        try? KeychainStore.delete(KeychainKey.sessionToken)
        token = nil
        member = nil
        accounts = []
        inbox = []
        phase = .login
    }

    func refreshAll() async throws {
        guard let token else { throw APIClientError.unauthorized }
        async let accountsCall = api.accounts(token: token)
        async let inboxCall = api.inbox(token: token)
        async let settingsCall = api.settings(token: token)
        async let memberCall = api.member(token: token)
        accounts = try await accountsCall
        inbox = try await inboxCall
        settings = try await settingsCall
        member = try await memberCall
    }

    func requireToken() throws -> String {
        guard let token else { throw APIClientError.unauthorized }
        return token
    }

    func setHideBalances(_ hide: Bool) async {
        guard let token else { return }
        settings = try? await api.patchSettings(token: token, body: ["hideBalances": hide])
    }

    func maskedBalance(_ money: Money) -> String {
        hideBalances ? "••••••" : money.formatted()
    }

    func rememberedUsernames() -> [String] {
        guard let raw = KeychainStore.string(for: KeychainKey.rememberedUsernames),
              let data = raw.data(using: .utf8),
              let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return list
    }

    func lastUsername() -> String {
        KeychainStore.string(for: KeychainKey.lastUsername) ?? ""
    }

    func biometricEnabled() -> Bool {
        KeychainStore.string(for: KeychainKey.biometricEnabled) == "true"
    }

    func hasPIN() -> Bool {
        KeychainStore.data(for: KeychainKey.pinHash) != nil
    }

    private func rememberUsername(_ username: String) {
        try? KeychainStore.set(username, for: KeychainKey.lastUsername)
        var list = rememberedUsernames()
        if !list.contains(username) { list.append(username) }
        if let data = try? JSONEncoder().encode(list), let raw = String(data: data, encoding: .utf8) {
            try? KeychainStore.set(raw, for: KeychainKey.rememberedUsernames)
        }
    }

    private func finishUnlock() -> Bool {
        guard let stored = KeychainStore.string(for: KeychainKey.sessionToken) else {
            phase = .login
            return false
        }
        token = stored
        phase = .ready
        Task { try? await refreshAll() }
        return true
    }

    private func restoreLockIfNeeded() {
        if KeychainStore.string(for: KeychainKey.sessionToken) != nil, hasPIN() || biometricEnabled() {
            token = KeychainStore.string(for: KeychainKey.sessionToken)
            phase = .locked
        }
    }

    private func startIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let idle = Date().timeIntervalSince(self.lastInteraction)
                if self.phase == .ready, SessionRules.shouldLock(idleSeconds: idle, timeoutSeconds: self.timeoutSeconds) {
                    self.lock()
                }
            }
        }
    }

    @MainActor
    private func run(_ work: () async throws -> Void) async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
