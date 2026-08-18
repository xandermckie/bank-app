/// X Credit Union — in-memory ledger for the prototype.
/// Session-scoped: balances survive transfers until the process is killed. Secrets still go to Keychain.
import Foundation
import UIKit

/// Thread-safe fake core. URLProtocol and tests both talk to `shared`.
final class MockStore: @unchecked Sendable {
    static let shared = MockStore()

    private let lock = NSLock()
    private var users: [String: UserRecord] = [:]
    private var sessions: [String: String] = [:] // token -> username
    private var mfa: [String: MFARecord] = [:]

    private init() {
        seed()
    }

    /// Demo daily RDC cap so the limits screen has a real number to show.
    let dailyDepositLimitCents = 5_000_00

    // MARK: - Auth

    /// Validates password and starts MFA. Never logs the password.
    func login(username: String, password: String) throws -> (challengeId: String, masked: String, demoCode: String) {
        lock.lock()
        defer { lock.unlock() }
        let key = username.lowercased()
        guard let user = users[key], user.password == password else {
            throw StoreError.invalidCredentials
        }
        let code = Self.oneTimeCode()
        let id = UUID().uuidString
        mfa[id] = MFARecord(username: key, code: code, expires: Date().addingTimeInterval(300))
        return (id, user.member.phoneMasked, code)
    }

    /// Completes MFA and returns a session token plus member.
    func verifyMFA(challengeId: String, code: String) throws -> (token: String, member: Member) {
        lock.lock()
        defer { lock.unlock() }
        guard let record = mfa[challengeId], record.expires > Date(), record.code == code else {
            throw StoreError.invalidCode
        }
        mfa.removeValue(forKey: challengeId)
        let token = UUID().uuidString
        sessions[token] = record.username
        guard var user = users[record.username] else { throw StoreError.unauthorized }
        // Already holding `lock` — mutate in place. Do not call the locking inbox helper.
        if user.settings.alertPreferences.login {
            appendInboxLocked(
                user: &user,
                title: "New sign-in",
                body: "A sign-in to X Credit Union just completed on this device.",
                kind: "login"
            )
            users[record.username] = user
        }
        return (token, user.member)
    }

    /// Creates a new demo membership with a starter share.
    func enroll(fullName: String, username: String, password: String, eligibility: String) throws -> (challengeId: String, masked: String, demoCode: String) {
        lock.lock()
        defer { lock.unlock() }
        let key = username.lowercased()
        guard users[key] == nil else { throw StoreError.usernameTaken }
        var user = Self.starterUser(fullName: fullName, username: key, password: password, eligibility: eligibility)
        users[key] = user
        let code = Self.oneTimeCode()
        let id = UUID().uuidString
        mfa[id] = MFARecord(username: key, code: code, expires: Date().addingTimeInterval(300))
        return (id, user.member.phoneMasked, code)
    }

    /// Always succeeds; returns a demo reset code (do not do this in production).
    func forgot(username: String) -> String {
        lock.lock()
        defer { lock.unlock() }
        let code = Self.oneTimeCode()
        if let user = users[username.lowercased()] {
            let id = "forgot-\(UUID().uuidString)"
            mfa[id] = MFARecord(username: user.member.username.lowercased(), code: code, expires: Date().addingTimeInterval(300))
        }
        return code
    }

    func logout(token: String) {
        lock.lock()
        defer { lock.unlock() }
        sessions.removeValue(forKey: token)
    }

    func member(token: String) throws -> Member {
        try user(token: token).member
    }

    // MARK: - Reads

    func accounts(token: String) throws -> [Account] {
        try user(token: token).accounts.sorted { $0.sortIndex < $1.sortIndex }
    }

    func transactions(token: String, accountId: String) throws -> [Transaction] {
        let user = try user(token: token)
        return user.transactions.filter { $0.accountId == accountId }
    }

    func transfers(token: String) throws -> [TransferRecord] {
        try user(token: token).transfers.reversed()
    }

    func externalAccounts(token: String) throws -> [ExternalAccount] {
        try user(token: token).externals
    }

    func deposits(token: String) throws -> [CheckDeposit] {
        try user(token: token).deposits.reversed()
    }

    func payees(token: String) throws -> [Payee] {
        try user(token: token).payees
    }

    func bills(token: String) throws -> [BillPayment] {
        try user(token: token).bills.reversed()
    }

    func cards(token: String) throws -> [Card] {
        try user(token: token).cards
    }

    func inbox(token: String) throws -> [InboxItem] {
        try user(token: token).inbox
    }

    func documents(token: String) throws -> [MemberDocument] {
        try user(token: token).documents
    }

    func settings(token: String) throws -> MemberSettings {
        try user(token: token).settings
    }

    func applications(token: String) throws -> [ApplicationRecord] {
        try user(token: token).applications
    }

    func travelNotices(token: String) throws -> [TravelNotice] {
        try user(token: token).travel
    }

    func dailyDepositUsed(token: String) throws -> Int {
        let today = Self.today()
        return try user(token: token).deposits
            .filter { $0.createdOn.hasPrefix(today) && $0.status != .rejected }
            .reduce(0) { $0 + $1.amountCents }
    }

    // MARK: - Writes

    func reorderAccounts(token: String, ids: [String]) throws {
        try mutate(token: token) { user in
            for (index, id) in ids.enumerated() {
                if let i = user.accounts.firstIndex(where: { $0.id == id }) {
                    user.accounts[i].sortIndex = index
                }
            }
        }
    }

    func createTransfer(
        token: String,
        fromId: String,
        toAccountId: String?,
        toExternalId: String?,
        toMemberNumber: String?,
        amountCents: Int,
        memo: String?,
        scheduledOn: String?
    ) throws -> TransferRecord {
        let amount = Money(cents: amountCents)
        return try mutate(token: token) { user in
            guard let from = user.accounts.first(where: { $0.id == fromId }) else {
                throw StoreError.validation(TransferValidationError.missingDestination.rawValue)
            }
            let toInternal = toAccountId.flatMap { id in user.accounts.first(where: { $0.id == id }) }
            let toExternal = toExternalId.flatMap { id in user.externals.first(where: { $0.id == id }) }
            let request = TransferRequest(
                from: from,
                toInternal: toInternal,
                toExternal: toExternal,
                toMemberNumber: toMemberNumber ?? "",
                ownMemberNumber: user.member.memberNumber,
                amount: amount
            )
            if let error = TransferValidator.validate(request) {
                throw StoreError.validation(error.rawValue)
            }

            let scheduled = scheduledOn.flatMap { $0.isEmpty ? nil : $0 }
            let status: RailStatus = scheduled == nil ? .posted : .scheduled
            if scheduled == nil {
                Self.applyMovement(user: &user, fromId: fromId, toInternal: toInternal, amountCents: amountCents)
            }

            let toLabel: String
            if let toInternal {
                toLabel = toInternal.name
            } else if let toExternal {
                toLabel = toExternal.nickname
            } else {
                toLabel = "Member \(toMemberNumber ?? "")"
            }

            let record = TransferRecord(
                id: UUID().uuidString,
                fromLabel: from.name,
                toLabel: toLabel,
                amountCents: amountCents,
                status: status,
                confirmation: Self.confirmation(),
                createdOn: Self.nowStamp(),
                scheduledOn: scheduled,
                memo: memo
            )
            user.transfers.append(record)
            if user.settings.alertPreferences.transferStatus {
                let title = toInternal?.kind.isLoan == true ? "Loan payment sent" : "Transfer sent"
                appendInboxLocked(
                    user: &user,
                    title: title,
                    body: "\(Money(cents: amountCents).formatted()) to \(toLabel). Conf \(record.confirmation).",
                    kind: "transfer"
                )
            }
            if amountCents >= 500_00, user.settings.alertPreferences.largeTransaction {
                appendInboxLocked(
                    user: &user,
                    title: "Large transaction",
                    body: "A \(Money(cents: amountCents).formatted()) transfer posted from \(from.name).",
                    kind: "large"
                )
            }
            Self.maybeLowBalance(&user, accountId: fromId)
            return record
        }
    }

    func addExternal(token: String, nickname: String, routing: String, accountNumber: String, type: String) throws -> ExternalAccount {
        try mutate(token: token) { user in
            let a = Int.random(in: 12...48)
            let b = Int.random(in: 12...48)
            let ext = ExternalAccount(
                id: UUID().uuidString,
                nickname: nickname,
                routingMasked: "••••\(routing.suffix(4))",
                accountMasked: "••••\(accountNumber.suffix(4))",
                accountType: type,
                verified: false,
                demoMicroCents: [a, b]
            )
            user.externals.append(ext)
            return ext
        }
    }

    func verifyExternal(token: String, id: String, amount1: Int, amount2: Int) throws {
        try mutate(token: token) { user in
            guard let i = user.externals.firstIndex(where: { $0.id == id }) else {
                throw StoreError.validation("External account not found.")
            }
            let expected = user.externals[i].demoMicroCents ?? []
            guard expected.count == 2, Set(expected) == Set([amount1, amount2]) else {
                throw StoreError.validation("Those amounts do not match the micro-deposits.")
            }
            user.externals[i].verified = true
            user.externals[i].demoMicroCents = nil
        }
    }

    func createDeposit(token: String, accountId: String, amountCents: Int, hasFront: Bool, hasBack: Bool) throws -> CheckDeposit {
        try mutate(token: token) { user in
            guard hasFront, hasBack else {
                throw StoreError.validation("Front and back images are required.")
            }
            guard let account = user.accounts.first(where: { $0.id == accountId }), account.kind.allowsDeposit else {
                throw StoreError.validation("Choose a checking or savings account.")
            }
            let used = user.deposits
                .filter { $0.createdOn.hasPrefix(Self.today()) && $0.status != .rejected }
                .reduce(0) { $0 + $1.amountCents }
            if let message = TransferValidator.validateDeposit(
                amount: Money(cents: amountCents),
                dailyUsedCents: used,
                dailyLimitCents: dailyDepositLimitCents
            ) {
                throw StoreError.validation(message)
            }
            // Demo: reject obviously tiny checks as a teaching case.
            let rejected = amountCents < 100
            let deposit = CheckDeposit(
                id: UUID().uuidString,
                accountId: accountId,
                accountName: account.name,
                amountCents: amountCents,
                status: rejected ? .rejected : .pending,
                confirmation: Self.confirmation(),
                createdOn: Self.nowStamp(),
                rejectionReason: rejected ? "Amount below demo minimum of $1.00." : nil
            )
            user.deposits.append(deposit)
            if !rejected, let i = user.accounts.firstIndex(where: { $0.id == accountId }) {
                // Funds availability (demo): $200 immediate, rest next business day on the available line.
                let immediate = min(amountCents, 20_000)
                user.accounts[i].availableCents += immediate
                user.accounts[i].balanceCents += amountCents
            }
            if user.settings.alertPreferences.depositStatus {
                let title = rejected ? "Check deposit rejected" : "Check deposit received"
                appendInboxLocked(
                    user: &user,
                    title: title,
                    body: "\(Money(cents: amountCents).formatted()) to \(account.name). Conf \(deposit.confirmation).",
                    kind: "deposit"
                )
            }
            return deposit
        }
    }

    func addPayee(token: String, name: String, accountMasked: String) throws -> Payee {
        try mutate(token: token) { user in
            let payee = Payee(id: UUID().uuidString, name: name, accountMasked: accountMasked)
            user.payees.append(payee)
            return payee
        }
    }

    func payBill(token: String, payeeId: String, fromId: String, amountCents: Int, sendOn: String?) throws -> BillPayment {
        try mutate(token: token) { user in
            guard let payee = user.payees.first(where: { $0.id == payeeId }) else {
                throw StoreError.validation("Choose a payee.")
            }
            guard let from = user.accounts.first(where: { $0.id == fromId }) else {
                throw StoreError.validation("Choose an account.")
            }
            if let error = TransferValidator.validateBill(from: from, amount: Money(cents: amountCents)) {
                throw StoreError.validation(error.rawValue)
            }
            let scheduled = sendOn.flatMap { $0.isEmpty ? nil : $0 }
            if scheduled == nil, let i = user.accounts.firstIndex(where: { $0.id == fromId }) {
                user.accounts[i].availableCents -= amountCents
                user.accounts[i].balanceCents -= amountCents
            }
            let bill = BillPayment(
                id: UUID().uuidString,
                payeeName: payee.name,
                amountCents: amountCents,
                status: scheduled == nil ? .posted : .scheduled,
                confirmation: Self.confirmation(),
                sendOn: scheduled ?? Self.today()
            )
            user.bills.append(bill)
            if user.settings.alertPreferences.billDue {
                appendInboxLocked(
                    user: &user,
                    title: scheduled == nil ? "Bill paid" : "Bill scheduled",
                    body: "\(Money(cents: amountCents).formatted()) to \(payee.name).",
                    kind: "bill"
                )
            }
            return bill
        }
    }

    func setCardFrozen(token: String, cardId: String, frozen: Bool) throws -> Card {
        try mutate(token: token) { user in
            guard let i = user.cards.firstIndex(where: { $0.id == cardId }) else {
                throw StoreError.validation("Card not found.")
            }
            user.cards[i].frozen = frozen
            return user.cards[i]
        }
    }

    func replaceCard(token: String, cardId: String) throws -> Card {
        try mutate(token: token) { user in
            guard let i = user.cards.firstIndex(where: { $0.id == cardId }) else {
                throw StoreError.validation("Card not found.")
            }
            user.cards[i].frozen = true
            appendInboxLocked(
                user: &user,
                title: "Card replacement requested",
                body: "A new card ending \(user.cards[i].lastFour) will mail in this demo as 7–10 days.",
                kind: "card"
            )
            return user.cards[i]
        }
    }

    func addTravel(token: String, destinations: String, start: String, end: String, cardIds: [String]) throws -> TravelNotice {
        try mutate(token: token) { user in
            let notice = TravelNotice(
                id: UUID().uuidString,
                destinations: destinations,
                startDate: start,
                endDate: end,
                confirmation: Self.confirmation()
            )
            user.travel.append(notice)
            if user.settings.alertPreferences.travel {
                appendInboxLocked(
                    user: &user,
                    title: "Travel notice saved",
                    body: "\(destinations) from \(start) to \(end). \(cardIds.count) card(s) included.",
                    kind: "travel"
                )
            }
            return notice
        }
    }

    func markRead(token: String, id: String) throws {
        try mutate(token: token) { user in
            if let i = user.inbox.firstIndex(where: { $0.id == id }) {
                user.inbox[i].read = true
            }
        }
    }

    func documentPDF(token: String, id: String) throws -> (filename: String, data: Data) {
        let user = try user(token: token)
        guard let doc = user.documents.first(where: { $0.id == id }) else {
            throw StoreError.validation("Document not found.")
        }
        let data = Self.samplePDF(title: doc.title, member: user.member.fullName)
        return ("\(doc.title).pdf", data)
    }

    func sendMessage(token: String, subject: String, body: String) throws -> String {
        try mutate(token: token) { user in
            let conf = Self.confirmation()
            appendInboxLocked(
                user: &user,
                title: "Message sent",
                body: "\(subject) — we will reply in this demo inbox. Conf \(conf).",
                kind: "message"
            )
            return conf
        }
    }

    func submitApplication(token: String, kind: String, summary: String) throws -> ApplicationRecord {
        try mutate(token: token) { user in
            let record = ApplicationRecord(
                id: UUID().uuidString,
                kind: kind,
                confirmation: Self.confirmation(),
                submittedOn: Self.nowStamp(),
                summary: summary
            )
            user.applications.append(record)
            appendInboxLocked(
                user: &user,
                title: "Application submitted for review (demo)",
                body: "\(kind) — confirmation \(record.confirmation). No underwriting is performed.",
                kind: "application"
            )
            return record
        }
    }

    func patchSettings(token: String, hideBalances: Bool?, overdraft: Bool?, timeout: Int?, alerts: AlertPreferences?, faceID: Bool?) throws -> MemberSettings {
        try mutate(token: token) { user in
            if let hideBalances { user.settings.hideBalances = hideBalances }
            if let overdraft { user.settings.overdraftEnabled = overdraft }
            if let timeout { user.settings.sessionTimeoutSeconds = SessionRules.clampTimeout(timeout) }
            if let alerts { user.settings.alertPreferences = alerts }
            if let faceID { user.settings.faceIDEnabled = faceID }
            return user.settings
        }
    }

    func updateMemberName(token: String, fullName: String) throws -> Member {
        try mutate(token: token) { user in
            user.member.fullName = fullName
            return user.member
        }
    }

    // MARK: - Internals

    private func user(token: String) throws -> UserRecord {
        lock.lock()
        defer { lock.unlock() }
        guard let username = sessions[token], let user = users[username] else {
            throw StoreError.unauthorized
        }
        return user
    }

    @discardableResult
    private func mutate<T>(token: String, _ body: (inout UserRecord) throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        guard let username = sessions[token], var user = users[username] else {
            throw StoreError.unauthorized
        }
        let result = try body(&user)
        users[username] = user
        return result
    }

    private func appendInboxLocked(username: String, title: String, body: String, kind: String) {
        guard var user = users[username] else { return }
        appendInboxLocked(user: &user, title: title, body: body, kind: kind)
        users[username] = user
    }

    private func appendInboxLocked(user: inout UserRecord, title: String, body: String, kind: String) {
        let item = InboxItem(
            id: UUID().uuidString,
            title: title,
            body: body,
            createdOn: Self.nowStamp(),
            read: false,
            kind: kind
        )
        user.inbox.insert(item, at: 0)
    }

    private static func applyMovement(user: inout UserRecord, fromId: String, toInternal: Account?, amountCents: Int) {
        if let i = user.accounts.firstIndex(where: { $0.id == fromId }) {
            user.accounts[i].availableCents -= amountCents
            user.accounts[i].balanceCents -= amountCents
        }
        guard let toInternal, let j = user.accounts.firstIndex(where: { $0.id == toInternal.id }) else { return }
        if toInternal.kind.isLoan {
            user.accounts[j].balanceCents = max(0, user.accounts[j].balanceCents - amountCents)
            user.accounts[j].availableCents = user.accounts[j].balanceCents
        } else {
            user.accounts[j].availableCents += amountCents
            user.accounts[j].balanceCents += amountCents
        }
    }

    private static func maybeLowBalance(_ user: inout UserRecord, accountId: String) {
        guard user.settings.alertPreferences.lowBalance else { return }
        guard let account = user.accounts.first(where: { $0.id == accountId }) else { return }
        if account.kind.canSend, account.availableCents < 100_00 {
            let item = InboxItem(
                id: UUID().uuidString,
                title: "Low balance",
                body: "\(account.name) is below $100.00.",
                createdOn: nowStamp(),
                read: false,
                kind: "low"
            )
            user.inbox.insert(item, at: 0)
        }
    }

    private func seed() {
        users["arivera"] = Self.alexRivera()
    }

    private static func oneTimeCode() -> String {
        String(Int.random(in: 100000...999999))
    }

    static func confirmation() -> String {
        let hex = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(10)
        return "XCU\(hex)"
    }

    static func today() -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static func nowStamp() -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.string(from: Date())
    }

    /// Minimal one-page PDF so eDocuments have something to preview.
    static func samplePDF(title: String, member: String) -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        return renderer.pdfData { ctx in
            ctx.beginPage()
            let header = "X Credit Union — DEMO DOCUMENT"
            let body = "\(title)\nPrepared for \(member)\n\nThis is not a real statement.\nNot NCUA insured. Not a financial product.\nGenerated \(nowStamp())."
            header.draw(at: CGPoint(x: 48, y: 48), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 16)
            ])
            body.draw(in: CGRect(x: 48, y: 80, width: 516, height: 400), withAttributes: [
                .font: UIFont.systemFont(ofSize: 14)
            ])
        }
    }

    private static func starterUser(fullName: String, username: String, password: String, eligibility: String) -> UserRecord {
        let member = Member(
            id: UUID().uuidString,
            fullName: fullName,
            username: username,
            memberNumber: String(Int.random(in: 10000000...19999999)),
            phoneMasked: "•••-••-0101",
            eligibility: eligibility
        )
        let share = Account(
            id: UUID().uuidString,
            name: "Primary Share",
            kind: .savings,
            shareId: "S:0001",
            maskedNumber: "••••0101",
            balanceCents: 25_00,
            availableCents: 25_00,
            sortIndex: 0
        )
        return UserRecord(
            password: password,
            member: member,
            accounts: [share],
            transactions: [],
            transfers: [],
            externals: [],
            deposits: [],
            payees: [],
            bills: [],
            cards: [
                Card(id: UUID().uuidString, name: "Debit Card", lastFour: "0101", frozen: false)
            ],
            inbox: [],
            documents: [
                MemberDocument(id: UUID().uuidString, title: "Membership welcome (demo)", category: "Notices", postedOn: today())
            ],
            settings: MemberSettings(
                hideBalances: false,
                overdraftEnabled: false,
                sessionTimeoutSeconds: SessionRules.defaultTimeoutSeconds,
                alertPreferences: AlertPreferences(
                    login: true, lowBalance: true, largeTransaction: true,
                    transferStatus: true, depositStatus: true, billDue: true,
                    loanDue: true, docReady: true, travel: true
                ),
                faceIDEnabled: false
            ),
            applications: [],
            travel: []
        )
    }

    private static func alexRivera() -> UserRecord {
        let checking1 = Account(id: "acc-chk-9", name: "Power Checking", kind: .checking, shareId: "S:0009", maskedNumber: "••••1415", balanceCents: 284_762, availableCents: 284_762, sortIndex: 0)
        let checking2 = Account(id: "acc-chk-11", name: "Everyday Checking", kind: .checking, shareId: "S:0011", maskedNumber: "••••1415", balanceCents: 120_519, availableCents: 118_019, sortIndex: 1)
        let vacation = Account(id: "acc-sav-3", name: "Vacation", kind: .savings, shareId: "S:0003", maskedNumber: "••••1415", balanceCents: 850_00, availableCents: 850_00, sortIndex: 2)
        let share = Account(id: "acc-sav-1", name: "General Share", kind: .savings, shareId: "S:0001", maskedNumber: "••••1415", balanceCents: 342_155, availableCents: 342_155, sortIndex: 3)
        let cd = Account(id: "acc-cd-20", name: "12-Month Certificate", kind: .cd, shareId: "S:0020", maskedNumber: "••••1415", balanceCents: 500_000, availableCents: 500_000, sortIndex: 4)
        let auto = Account(id: "acc-loan-auto", name: "Auto Loan", kind: .autoLoan, shareId: "L:0104", maskedNumber: "••••8821", balanceCents: 1_824_000, availableCents: 1_824_000, sortIndex: 5)
        let personal = Account(id: "acc-loan-sig", name: "Signature Loan", kind: .personalLoan, shareId: "L:0108", maskedNumber: "••••3340", balanceCents: 410_000, availableCents: 410_000, sortIndex: 6)
        let mortgage = Account(id: "acc-loan-mtg", name: "Home Loan", kind: .mortgage, shareId: "L:0201", maskedNumber: "••••1102", balanceCents: 18_750_000, availableCents: 18_750_000, sortIndex: 7)
        let invest = Account(id: "acc-inv-1", name: "X Invest Brokerage", kind: .investment, shareId: "I:0001", maskedNumber: "••••6704", balanceCents: 234_018, availableCents: 234_018, sortIndex: 8)

        let tx: [Transaction] = [
            Transaction(id: "t1", accountId: checking1.id, postedOn: "2026-08-17", amountCents: -1845, name: "City Fuel", pending: false, type: "debit"),
            Transaction(id: "t2", accountId: checking1.id, postedOn: "2026-08-16", amountCents: 210_000, name: "Payroll — KC Fire", pending: false, type: "credit"),
            Transaction(id: "t3", accountId: checking1.id, postedOn: "2026-08-15", amountCents: -5620, name: "Grocery Market", pending: false, type: "debit"),
            Transaction(id: "t4", accountId: checking2.id, postedOn: "2026-08-14", amountCents: -2500, name: "Pending ACH", pending: true, type: "debit"),
            Transaction(id: "t5", accountId: vacation.id, postedOn: "2026-08-01", amountCents: 10_000, name: "Transfer from checking", pending: false, type: "credit"),
            Transaction(id: "t6", accountId: auto.id, postedOn: "2026-08-05", amountCents: -42_500, name: "Loan payment", pending: false, type: "credit"),
            Transaction(id: "t7", accountId: invest.id, postedOn: "2026-08-10", amountCents: 20_000, name: "Contribution", pending: false, type: "credit")
        ]

        let member = Member(
            id: "mem-alex",
            fullName: "Alex Rivera",
            username: "arivera",
            memberNumber: "10004218",
            phoneMasked: "•••-••-1234",
            eligibility: "fire"
        )

        return UserRecord(
            password: "Demo-2026",
            member: member,
            accounts: [checking1, checking2, vacation, share, cd, auto, personal, mortgage, invest],
            transactions: tx,
            transfers: [
                TransferRecord(id: "tr1", fromLabel: "Power Checking", toLabel: "Vacation", amountCents: 10_000, status: .posted, confirmation: "XCUAB12CD34EF", createdOn: "2026-08-01 09:12", scheduledOn: nil, memo: "Beach fund")
            ],
            externals: [
                ExternalAccount(id: "ext-1", nickname: "City Bank Checking", routingMasked: "••••0021", accountMasked: "••••9910", accountType: "checking", verified: true, demoMicroCents: nil)
            ],
            deposits: [
                CheckDeposit(id: "dep-1", accountId: checking1.id, accountName: "Power Checking", amountCents: 15_000, status: .posted, confirmation: "XCUDEP111AAA", createdOn: "2026-08-08 11:40", rejectionReason: nil)
            ],
            payees: [
                Payee(id: "pay-1", name: "Evergy", accountMasked: "••••4402"),
                Payee(id: "pay-2", name: "Water Dept", accountMasked: "••••1188")
            ],
            bills: [
                BillPayment(id: "bill-1", payeeName: "Evergy", amountCents: 12_840, status: .posted, confirmation: "XCUBILL01", sendOn: "2026-08-10")
            ],
            cards: [
                Card(id: "card-debit", name: "Power Checking Debit", lastFour: "1415", frozen: false),
                Card(id: "card-credit", name: "X CU Visa", lastFour: "7742", frozen: false)
            ],
            inbox: [
                InboxItem(id: "in-1", title: "Statement ready", body: "July 2026 eStatement is in Documents.", createdOn: "2026-08-02 08:00", read: false, kind: "doc"),
                InboxItem(id: "in-2", title: "Loan payment due", body: "Auto Loan payment of $425.00 is due Aug 28.", createdOn: "2026-08-18 07:00", read: false, kind: "loan")
            ],
            documents: [
                MemberDocument(id: "doc-1", title: "July 2026 eStatement", category: "Statements", postedOn: "2026-08-02"),
                MemberDocument(id: "doc-2", title: "2025 1099-INT (demo)", category: "Tax", postedOn: "2026-01-31"),
                MemberDocument(id: "doc-3", title: "Privacy notice", category: "Notices", postedOn: "2026-01-15")
            ],
            settings: MemberSettings(
                hideBalances: false,
                overdraftEnabled: true,
                sessionTimeoutSeconds: SessionRules.defaultTimeoutSeconds,
                alertPreferences: AlertPreferences(
                    login: true, lowBalance: true, largeTransaction: true,
                    transferStatus: true, depositStatus: true, billDue: true,
                    loanDue: true, docReady: true, travel: true
                ),
                faceIDEnabled: false
            ),
            applications: [],
            travel: []
        )
    }

    enum StoreError: Error {
        case invalidCredentials
        case invalidCode
        case unauthorized
        case usernameTaken
        case validation(String)
    }

    private struct MFARecord {
        let username: String
        let code: String
        let expires: Date
    }

    struct UserRecord {
        var password: String
        var member: Member
        var accounts: [Account]
        var transactions: [Transaction]
        var transfers: [TransferRecord]
        var externals: [ExternalAccount]
        var deposits: [CheckDeposit]
        var payees: [Payee]
        var bills: [BillPayment]
        var cards: [Card]
        var inbox: [InboxItem]
        var documents: [MemberDocument]
        var settings: MemberSettings
        var applications: [ApplicationRecord]
        var travel: [TravelNotice]
    }
}
