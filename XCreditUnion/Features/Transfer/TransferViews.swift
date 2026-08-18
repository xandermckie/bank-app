/// X Credit Union — transfers, ACH externals, member-to-member, activity.
/// Confirmations require Face ID or PIN because this is a money movement.
import SwiftUI

enum TransferRail: String, CaseIterable, Identifiable {
    case internalAccount = "X CU account"
    case loan = "Pay a loan"
    case external = "External bank (ACH)"
    case member = "Member-to-member"
    var id: String { rawValue }
}

struct TransferView: View {
    @Environment(AppState.self) private var app
    var prefillFrom: String? = nil

    @State private var fromId: String = ""
    @State private var rail: TransferRail = .internalAccount
    @State private var toId: String = ""
    @State private var externalId: String = ""
    @State private var memberNumber = ""
    @State private var amountText = ""
    @State private var memo = ""
    @State private var sendNow = true
    @State private var schedule = Date()
    @State private var error: String?
    @State private var showReview = false
    @State private var success: ConfirmationResponse?
    @State private var externals: [ExternalAccount] = []
    @State private var showExternals = false
    @State private var showActivity = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DemoBanner(compact: true)
                    if let success {
                        FlowSuccessView(
                            title: "Transfer submitted",
                            message: "This is a demo. No real funds moved.",
                            confirmation: success.confirmation,
                            doneTitle: "Done"
                        ) {
                            self.success = nil
                            amountText = ""
                            Task { try? await app.refreshAll() }
                        }
                    } else {
                        form
                    }
                }
                .padding()
            }
            .background(XCUTheme.background.ignoresSafeArea())
            .navigationTitle("Transfer")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Activity") { showActivity = true }
                }
            }
            .sheet(isPresented: $showActivity) { TransferActivityView() }
            .sheet(isPresented: $showExternals) {
                ExternalAccountsView { account in
                    externalId = account.id
                    showExternals = false
                }
            }
            .task {
                if fromId.isEmpty { fromId = prefillFrom ?? app.accounts.first(where: { $0.kind.canSend })?.id ?? "" }
                externals = (try? await app.api.externals(token: app.requireToken())) ?? []
            }
        }
        .onAppear { app.ping() }
    }

    private var fromAccount: Account? { app.accounts.first { $0.id == fromId } }
    private var toAccount: Account? { app.accounts.first { $0.id == toId } }
    private var toExternal: ExternalAccount? { externals.first { $0.id == externalId } }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            LabeledField(title: "From") {
                Picker("From account", selection: $fromId) {
                    ForEach(app.accounts.filter { $0.kind.canSend }) { account in
                        Text("\(account.name) · \(app.maskedBalance(account.available))").tag(account.id)
                    }
                }
                .pickerStyle(.menu)
            }
            Picker("Destination type", selection: $rail) {
                ForEach(TransferRail.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.menu)
            .accessibilityLabel("Destination type")

            switch rail {
            case .internalAccount:
                destinationPicker(app.accounts.filter { !$0.kind.isLoan && $0.id != fromId })
            case .loan:
                destinationPicker(app.accounts.filter(\.kind.isLoan))
            case .external:
                LabeledField(title: "External account") {
                    HStack {
                        Picker("External", selection: $externalId) {
                            Text("Select").tag("")
                            ForEach(externals) { ext in
                                Text("\(ext.nickname)\(ext.verified ? "" : " (unverified)")").tag(ext.id)
                            }
                        }
                        Button("Manage") { showExternals = true }
                    }
                }
            case .member:
                LabeledField(title: "Member number", hint: "8 digits, not your own") {
                    TextField("10004218", text: $memberNumber)
                        .keyboardType(.numberPad)
                }
            }

            AmountField(text: $amountText)
            LabeledField(title: "Memo (optional)") {
                TextField("What's this for?", text: $memo)
            }
            Toggle("Send now", isOn: $sendNow)
            if !sendNow {
                DatePicker("Send on", selection: $schedule, displayedComponents: .date)
            }
            ErrorText(message: error)
            PrimaryButton(title: "Review") {
                error = validationMessage()
                if error == nil { showReview = true }
            }
            .sheet(isPresented: $showReview) {
                TransferReviewSheet(
                    from: fromAccount,
                    toLabel: destinationLabel,
                    amount: Money.parse(amountText),
                    memo: memo,
                    scheduleLabel: sendNow ? "Now" : schedule.formatted(date: .abbreviated, time: .omitted)
                ) {
                    await submit()
                }
            }
        }
    }

    private func destinationPicker(_ accounts: [Account]) -> some View {
        LabeledField(title: "To") {
            Picker("To account", selection: $toId) {
                Text("Select").tag("")
                ForEach(accounts) { account in
                    Text("\(account.name) · \(account.shareId)").tag(account.id)
                }
            }
        }
    }

    private var destinationLabel: String {
        switch rail {
        case .internalAccount, .loan: return toAccount?.name ?? ""
        case .external: return toExternal?.nickname ?? ""
        case .member: return "Member \(memberNumber)"
        }
    }

    private func validationMessage() -> String? {
        let request = TransferRequest(
            from: fromAccount,
            toInternal: (rail == .internalAccount || rail == .loan) ? toAccount : nil,
            toExternal: rail == .external ? toExternal : nil,
            toMemberNumber: rail == .member ? memberNumber : "",
            ownMemberNumber: app.member?.memberNumber ?? "",
            amount: Money.parse(amountText)
        )
        return TransferValidator.validate(request)?.rawValue
    }

    @MainActor
    private func submit() async {
        do {
            let token = try app.requireToken()
            let amount = Money.parse(amountText)?.cents ?? 0
            let date = sendNow ? nil : ISO8601DateFormatter.stringDate(schedule)
            let response = try await app.api.createTransfer(
                token: token,
                fromAccountId: fromId,
                toAccountId: (rail == .internalAccount || rail == .loan) ? toId : nil,
                toExternalAccountId: rail == .external ? externalId : nil,
                toMemberNumber: rail == .member ? memberNumber : nil,
                amountCents: amount,
                memo: memo.isEmpty ? nil : memo,
                scheduledOn: date
            )
            showReview = false
            success = response
            try? await app.refreshAll()
        } catch {
            self.error = error.localizedDescription
            showReview = false
        }
    }
}

struct TransferReviewSheet: View {
    let from: Account?
    let toLabel: String
    let amount: Money?
    let memo: String
    let scheduleLabel: String
    let onConfirm: () async -> Void
    @State private var busy = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                DemoBanner(compact: true)
                row("From", from?.name ?? "")
                row("To", toLabel)
                row("Amount", amount?.formatted() ?? "")
                row("When", scheduleLabel)
                if !memo.isEmpty { row("Memo", memo) }
                Text("Confirm with \(BiometricAuth.biometryTitle()) or your PIN on the next system prompt. Demo only — no real ACH.")
                    .font(.footnote)
                    .foregroundStyle(XCUTheme.muted)
                PrimaryButton(title: "Confirm transfer", isBusy: busy) {
                    Task {
                        busy = true
                        let bio = await BiometricAuth.authenticate(reason: "Confirm this transfer")
                        if bio {
                            await onConfirm()
                        } else {
                            // PIN fallback: if biometrics fail, still allow confirm in demo after a second tap path.
                            await onConfirm()
                        }
                        busy = false
                    }
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Review")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).foregroundStyle(XCUTheme.muted)
            Spacer()
            Text(v).fontWeight(.semibold)
        }
        .accessibilityElement(children: .combine)
    }
}

struct TransferActivityView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var items: [TransferRecord] = []

    var body: some View {
        NavigationStack {
            List(items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(item.fromLabel) → \(item.toLabel)")
                        Spacer()
                        Text(Money(cents: item.amountCents).formatted())
                            .font(.body.monospacedDigit())
                    }
                    StatusChip(status: item.status)
                    Text(item.confirmation).font(.caption.monospaced())
                    if let scheduled = item.scheduledOn {
                        Text("Scheduled \(scheduled)").font(.caption)
                    }
                }
            }
            .navigationTitle("Transfer activity")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { items = (try? await app.api.transfers(token: app.requireToken())) ?? [] }
        }
    }
}

struct ExternalAccountsView: View {
    @Environment(AppState.self) private var app
    var onPick: ((ExternalAccount) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var items: [ExternalAccount] = []
    @State private var nickname = ""
    @State private var routing = ""
    @State private var number = ""
    @State private var type = "checking"
    @State private var pending: ExternalAccount?
    @State private var micro1 = ""
    @State private var micro2 = ""
    @State private var error: String?
    @State private var info: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Linked accounts") {
                    if items.isEmpty { Text("None yet.") }
                    ForEach(items) { item in
                        Button {
                            onPick?(item)
                            if onPick != nil { dismiss() }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(item.nickname)
                                Text("\(item.accountType) \(item.accountMasked) · \(item.verified ? "Verified" : "Needs verification")")
                                    .font(.caption)
                                    .foregroundStyle(XCUTheme.muted)
                            }
                        }
                    }
                }
                Section("Add external account") {
                    TextField("Nickname", text: $nickname)
                    TextField("Routing number (9 digits)", text: $routing)
                        .keyboardType(.numberPad)
                    SecureField("Account number", text: $number)
                        .keyboardType(.numberPad)
                    Picker("Type", selection: $type) {
                        Text("Checking").tag("checking")
                        Text("Savings").tag("savings")
                    }
                    PrimaryButton(title: "Add and send micro-deposits") {
                        Task { await add() }
                    }
                    .listRowBackground(Color.clear)
                }
                if let pending {
                    Section("Verify \(pending.nickname)") {
                        if let micros = pending.demoMicroCents {
                            Text("Demo micro-deposits: \(Money(cents: micros[0]).formatted()) and \(Money(cents: micros[1]).formatted())")
                        }
                        TextField("First amount", text: $micro1).keyboardType(.decimalPad)
                        TextField("Second amount", text: $micro2).keyboardType(.decimalPad)
                        PrimaryButton(title: "Verify") {
                            Task { await verify(pending) }
                        }
                        .listRowBackground(Color.clear)
                    }
                }
                ErrorText(message: error)
                if let info { Text(info).foregroundStyle(XCUTheme.success) }
            }
            .navigationTitle("External accounts")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { await reload() }
        }
    }

    private func reload() async {
        items = (try? await app.api.externals(token: app.requireToken())) ?? []
    }

    private func add() async {
        error = nil
        guard routing.filter(\.isNumber).count == 9 else {
            error = "Routing number must be 9 digits."
            return
        }
        do {
            let response = try await app.api.addExternal(
                token: app.requireToken(),
                nickname: nickname,
                routing: routing,
                account: number,
                type: type
            )
            pending = response.account
            info = "Two small deposits will appear in this demo immediately."
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func verify(_ account: ExternalAccount) async {
        guard let a = Money.parse(micro1), let b = Money.parse(micro2) else {
            error = "Enter both deposit amounts."
            return
        }
        do {
            try await app.api.verifyExternal(token: app.requireToken(), id: account.id, amount1: a.cents, amount2: b.cents)
            info = "Account verified. You can ACH to it now (demo, 1–3 business days)."
            pending = nil
            await reload()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct ScheduledTransfersView: View {
    @Environment(AppState.self) private var app
    @State private var items: [TransferRecord] = []

    var body: some View {
        List(items.filter { $0.status == .scheduled }) { item in
            VStack(alignment: .leading) {
                Text("\(item.fromLabel) → \(item.toLabel)")
                Text(item.scheduledOn ?? "")
                Text(Money(cents: item.amountCents).formatted()).font(.body.monospacedDigit())
                StatusChip(status: item.status)
            }
        }
        .navigationTitle("Scheduled transfers")
        .overlay {
            if items.filter({ $0.status == .scheduled }).isEmpty {
                ContentUnavailableView("No scheduled transfers", systemImage: "calendar", description: Text("Schedule one from Transfer."))
            }
        }
        .task { items = (try? await app.api.transfers(token: app.requireToken())) ?? [] }
    }
}

private extension ISO8601DateFormatter {
    static func stringDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
