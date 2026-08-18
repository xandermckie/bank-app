/// X Credit Union — Menu accordion and deep service flows.
/// Labels follow the current CU menu; EasyVest is replaced with original “X Invest”.
import SwiftUI
import PDFKit

enum MenuRoute: Hashable {
    case profile, openShare, loanApply, invest, transfer, activity, externals, scheduled
    case bills, cards, travel, documents, contact, atm, overdraft, security, alerts
}

struct MenuView: View {
    @Environment(AppState.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var path = NavigationPath()
    @State private var confirmSignOff = false
    @State private var open: Set<String> = [
        "ACCOUNTS", "INVESTMENTS", "TRANSFERS & PAYMENTS", "BILL PAY", "CARDS", "DOCUMENTS", "SERVICES", "SECURITY"
    ]

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DemoBanner(compact: true)
                    header
                    group("ACCOUNTS", [
                        ("Accounts Overview", "wallet.pass", MenuRoute.profile),
                        ("Open New Share", "plus.circle", MenuRoute.openShare)
                    ])
                    group("INVESTMENTS", [
                        ("X Invest", "chart.line.uptrend.xyaxis", MenuRoute.invest)
                    ])
                    group("TRANSFERS & PAYMENTS", [
                        ("Make a Transfer", "arrow.up.arrow.down", MenuRoute.transfer),
                        ("Transfer Activity", "clock.arrow.circlepath", MenuRoute.activity),
                        ("External Transfers", "building.columns", MenuRoute.externals),
                        ("Scheduled Transfers", "calendar", MenuRoute.scheduled),
                        ("Pay a Loan / Apply", "doc.text", MenuRoute.loanApply)
                    ])
                    group("BILL PAY", [
                        ("Bill Pay", "dollarsign.circle", MenuRoute.bills)
                    ])
                    group("CARDS", [
                        ("Card controls", "creditcard", MenuRoute.cards),
                        ("Travel notifications", "airplane", MenuRoute.travel)
                    ])
                    group("DOCUMENTS", [
                        ("eDocuments", "doc.richtext", MenuRoute.documents)
                    ])
                    group("SERVICES", [
                        ("Contact X Credit Union", "phone", MenuRoute.contact),
                        ("ATM & branches", "mappin.and.ellipse", MenuRoute.atm),
                        ("Overdraft", "exclamationmark.triangle", MenuRoute.overdraft)
                    ])
                    group("SECURITY", [
                        ("Security settings", "lock.shield", MenuRoute.security),
                        ("Alert preferences", "bell", MenuRoute.alerts)
                    ])
                }
            }
            .background(XCUTheme.background.ignoresSafeArea())
            .navigationTitle("Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { path.append(MenuRoute.security) } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .navigationDestination(for: MenuRoute.self) { route in
                switch route {
                case .profile: ProfileView()
                case .openShare: OpenShareView()
                case .loanApply: LoanApplyView()
                case .invest: InvestView()
                case .transfer: TransferView()
                case .activity: TransferActivityView()
                case .externals: ExternalAccountsView(onPick: nil)
                case .scheduled: ScheduledTransfersView()
                case .bills: BillPayView()
                case .cards: CardsView()
                case .travel: TravelNoticeView()
                case .documents: DocumentsView()
                case .contact: ContactView()
                case .atm: ATMListView()
                case .overdraft: OverdraftView()
                case .security: SecuritySettingsView()
                case .alerts: AlertPreferencesView()
                }
            }
            .confirmationDialog("Sign off?", isPresented: $confirmSignOff, titleVisibility: .visible) {
                Button("Sign off", role: .destructive) {
                    Task { await app.signOut() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will need Face ID, PIN, or your password to return.")
            }
        }
        .onAppear { app.ping() }
    }

    private var header: some View {
        HStack {
            Image(systemName: "person.crop.circle")
                .font(.title)
                .foregroundStyle(XCUTheme.primary)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(maskedUsername)
                    .font(.headline)
                Text(app.member?.fullName ?? "")
                    .font(.caption)
                    .foregroundStyle(XCUTheme.muted)
            }
            Spacer()
            Button("Sign off") { confirmSignOff = true }
                .font(.headline)
                .foregroundStyle(XCUTheme.primary)
                .frame(minHeight: 44)
        }
        .padding()
        .accessibilityElement(children: .contain)
    }

    private var maskedUsername: String {
        let name = app.member?.username ?? ""
        guard name.count > 3 else { return "*****" }
        return String(repeating: "*", count: name.count - 3) + name.suffix(3)
    }

    private func group(_ title: String, _ items: [(String, String, MenuRoute)]) -> some View {
        let isOpen = open.contains(title)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                if isOpen { open.remove(title) } else { open.insert(title) }
            } label: {
                HStack {
                    SectionLabel(text: title)
                    Spacer()
                    Image(systemName: "chevron.up")
                        .rotationEffect(.degrees(isOpen ? 0 : 180))
                        .animation(XCUMotion.standard(reduceMotion), value: isOpen)
                        .foregroundStyle(XCUTheme.muted)
                }
                .padding(.horizontal)
                .frame(minHeight: 44)
            }
            .accessibilityLabel(title)
            .accessibilityValue(isOpen ? "expanded" : "collapsed")
            if isOpen {
                ForEach(items, id: \.0) { item in
                    Button { path.append(item.2) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.1)
                                .foregroundStyle(XCUTheme.primary)
                                .frame(width: 28)
                                .accessibilityHidden(true)
                            Text(item.0)
                                .font(.headline)
                                .foregroundStyle(XCUTheme.primary)
                            Spacer()
                        }
                        .padding(.horizontal)
                        .frame(minHeight: 52)
                    }
                    Divider().padding(.leading, 56)
                }
            }
            Divider()
        }
        .background(XCUTheme.surface)
    }
}

struct ProfileView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        List {
            LabeledContent("Name", value: app.member?.fullName ?? "")
            LabeledContent("Username", value: app.member?.username ?? "")
            LabeledContent("Member number", value: app.member?.memberNumber ?? "")
            LabeledContent("Mobile", value: app.member?.phoneMasked ?? "")
            LabeledContent("Eligibility", value: app.member?.eligibility.capitalized ?? "")
            Text("Contact-info changes are submitted for review in this demo and are not sent to a core processor.")
                .font(.footnote)
                .foregroundStyle(XCUTheme.muted)
        }
        .navigationTitle("Account info")
    }
}

struct OpenShareView: View {
    @Environment(AppState.self) private var app
    @State private var step = 1
    @State private var product = "Savings"
    @State private var nickname = ""
    @State private var fundingId = ""
    @State private var amount = "25.00"
    @State private var attest = false
    @State private var confirmation: String?

    var body: some View {
        applicationChrome(title: "Open New Share", step: step, total: 3, confirmation: confirmation) {
            switch step {
            case 1:
                Picker("Product", selection: $product) {
                    Text("Savings").tag("Savings")
                    Text("Checking").tag("Checking")
                    Text("Certificate (CD)").tag("CD")
                }
                TextField("Nickname (optional)", text: $nickname)
                PrimaryButton(title: "Continue") { step = 2 }
            case 2:
                Picker("Fund from", selection: $fundingId) {
                    ForEach(app.accounts.filter { $0.kind.canSend }) { a in
                        Text(a.name).tag(a.id)
                    }
                }
                AmountField(text: $amount)
                PrimaryButton(title: "Continue", enabled: Money.parse(amount) != nil) { step = 3 }
            default:
                Toggle("I understand this is a demo application and not a real account opening", isOn: $attest)
                PrimaryButton(title: "Submit for review (demo)", enabled: attest) {
                    Task { await submit() }
                }
            }
        }
        .onAppear { fundingId = app.accounts.first(where: { $0.kind.canSend })?.id ?? "" }
    }

    private func submit() async {
        let summary = "\(product) funded \(amount) from \(fundingId) nickname \(nickname)"
        if let response = try? await app.api.apply(token: app.requireToken(), kind: "share", summary: summary) {
            confirmation = response.confirmation
            try? await app.refreshAll()
        }
    }
}

struct LoanApplyView: View {
    @Environment(AppState.self) private var app
    @State private var step = 1
    @State private var kind = "Auto"
    @State private var amount = "15000"
    @State private var purpose = ""
    @State private var attest = false
    @State private var confirmation: String?

    var body: some View {
        applicationChrome(title: "Loan application", step: step, total: 3, confirmation: confirmation) {
            switch step {
            case 1:
                Picker("Loan type", selection: $kind) {
                    Text("Auto").tag("Auto")
                    Text("Personal").tag("Personal")
                    Text("Mortgage").tag("Mortgage")
                }
                AmountField(text: $amount)
                PrimaryButton(title: "Continue") { step = 2 }
            case 2:
                TextField("Purpose", text: $purpose)
                Text("No credit pull is performed. This cannot become a real loan.")
                    .font(.footnote)
                    .foregroundStyle(XCUTheme.muted)
                PrimaryButton(title: "Continue") { step = 3 }
            default:
                Toggle("I understand this is a demo and not underwriting", isOn: $attest)
                PrimaryButton(title: "Submit for review (demo)", enabled: attest) {
                    Task {
                        let summary = "\(kind) \(amount) \(purpose)"
                        confirmation = try? await app.api.apply(token: app.requireToken(), kind: "loan", summary: summary).confirmation
                    }
                }
            }
        }
    }
}

struct InvestView: View {
    @Environment(AppState.self) private var app
    @State private var step = 1
    @State private var horizon = "10+ years"
    @State private var risk = "Moderate"
    @State private var amount = "200"
    @State private var attest = false
    @State private var confirmation: String?

    var body: some View {
        applicationChrome(title: "X Invest", step: step, total: 4, confirmation: confirmation) {
            switch step {
            case 1:
                Text("X Invest is a simulated robo-advisor. It is not EasyVest. Securities are not NCUA insured and can lose principal. This demo does not open a real brokerage account.")
                    .font(.footnote)
                PrimaryButton(title: "Continue") { step = 2 }
            case 2:
                Picker("Time horizon", selection: $horizon) {
                    Text("0–3 years").tag("0–3 years")
                    Text("3–10 years").tag("3–10 years")
                    Text("10+ years").tag("10+ years")
                }
                Picker("Risk", selection: $risk) {
                    Text("Conservative").tag("Conservative")
                    Text("Moderate").tag("Moderate")
                    Text("Aggressive").tag("Aggressive")
                }
                PrimaryButton(title: "See allocation") { step = 3 }
            case 3:
                Text("Suggested demo mix for \(risk): 60% US stock ETF, 30% bond ETF, 10% cash.")
                AmountField(text: $amount)
                Text("$200.00 minimum in a real product; this demo accepts any amount ≥ $200.")
                    .font(.footnote)
                    .foregroundStyle(XCUTheme.muted)
                PrimaryButton(title: "Continue", enabled: (Money.parse(amount)?.cents ?? 0) >= 20_000) { step = 4 }
            default:
                Toggle("I know investments are not deposits and are not NCUA insured", isOn: $attest)
                PrimaryButton(title: "Submit for review (demo)", enabled: attest) {
                    Task {
                        confirmation = try? await app.api.apply(
                            token: app.requireToken(),
                            kind: "invest",
                            summary: "\(risk) \(horizon) \(amount)"
                        ).confirmation
                    }
                }
            }
        }
    }
}

struct BillPayView: View {
    @Environment(AppState.self) private var app
    @State private var payees: [Payee] = []
    @State private var bills: [BillPayment] = []
    @State private var payeeId = ""
    @State private var fromId = ""
    @State private var amount = ""
    @State private var sendNow = true
    @State private var date = Date()
    @State private var newName = ""
    @State private var error: String?
    @State private var confirmation: String?

    var body: some View {
        Form {
            if let confirmation {
                Text("Paid — confirmation \(confirmation)")
                    .foregroundStyle(XCUTheme.success)
            }
            Section("Payees") {
                ForEach(payees) { p in
                    Button(p.name) { payeeId = p.id }
                    .foregroundStyle(payeeId == p.id ? XCUTheme.primary : XCUTheme.foreground)
                }
                TextField("New payee name", text: $newName)
                Button("Add payee") {
                    Task {
                        _ = try? await app.api.addPayee(token: app.requireToken(), name: newName, masked: "••••demo")
                        newName = ""
                        await load()
                    }
                }
            }
            Section("Pay a bill") {
                Picker("From", selection: $fromId) {
                    ForEach(app.accounts.filter { $0.kind.canSend }) { a in
                        Text(a.name).tag(a.id)
                    }
                }
                AmountField(text: $amount)
                Toggle("Send now", isOn: $sendNow)
                if !sendNow { DatePicker("Send on", selection: $date, displayedComponents: .date) }
                ErrorText(message: error)
                PrimaryButton(title: "Review and pay") {
                    Task { await pay() }
                }
                .listRowBackground(Color.clear)
            }
            Section("History") {
                ForEach(bills) { bill in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(bill.payeeName)
                            StatusChip(status: bill.status)
                        }
                        Spacer()
                        Text(Money(cents: bill.amountCents).formatted()).monospacedDigit()
                    }
                }
            }
        }
        .navigationTitle("Bill Pay")
        .task { await load() }
    }

    private func load() async {
        payees = (try? await app.api.payees(token: app.requireToken())) ?? []
        bills = (try? await app.api.bills(token: app.requireToken())) ?? []
        if fromId.isEmpty { fromId = app.accounts.first(where: { $0.kind.canSend })?.id ?? "" }
        if payeeId.isEmpty { payeeId = payees.first?.id ?? "" }
    }

    private func pay() async {
        let from = app.accounts.first { $0.id == fromId }
        if let err = TransferValidator.validateBill(from: from, amount: Money.parse(amount)) {
            error = err.rawValue
            return
        }
        do {
            let response = try await app.api.payBill(
                token: app.requireToken(),
                payeeId: payeeId,
                fromId: fromId,
                amountCents: Money.parse(amount)?.cents ?? 0,
                sendOn: sendNow ? nil : ISODate.string(date)
            )
            confirmation = response.confirmation
            try? await app.refreshAll()
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct CardsView: View {
    @Environment(AppState.self) private var app
    @State private var cards: [Card] = []
    @State private var message: String?

    var body: some View {
        List {
            if let message { Text(message).foregroundStyle(XCUTheme.success) }
            ForEach(cards) { card in
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.name).font(.headline)
                    Text("•••• \(card.lastFour)")
                    Label(card.frozen ? "Frozen" : "Active", systemImage: card.frozen ? "snowflake" : "checkmark.circle")
                    HStack {
                        Button(card.frozen ? "Unfreeze" : "Freeze") {
                            Task {
                                _ = try? await app.api.freezeCard(token: app.requireToken(), id: card.id, frozen: !card.frozen)
                                await load()
                            }
                        }
                        .frame(minHeight: 44)
                        Button("Replace card", role: .destructive) {
                            Task {
                                _ = try? await app.api.replaceCard(token: app.requireToken(), id: card.id)
                                message = "Replacement requested (demo)."
                                await load()
                            }
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
        }
        .navigationTitle("Cards")
        .task { await load() }
    }

    private func load() async {
        cards = (try? await app.api.cards(token: app.requireToken())) ?? []
    }
}

struct TravelNoticeView: View {
    @Environment(AppState.self) private var app
    @State private var destinations = ""
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(86400 * 7)
    @State private var selected: Set<String> = []
    @State private var cards: [Card] = []
    @State private var confirmation: String?
    @State private var error: String?

    var body: some View {
        Form {
            if let confirmation {
                Text("Travel notice saved. Confirmation \(confirmation)")
            }
            TextField("Destinations (city or country)", text: $destinations)
            DatePicker("Start", selection: $start, displayedComponents: .date)
            DatePicker("End", selection: $end, displayedComponents: .date)
            Section("Cards to include") {
                ForEach(cards) { card in
                    Toggle("\(card.name) •••• \(card.lastFour)", isOn: Binding(
                        get: { selected.contains(card.id) },
                        set: { on in
                            if on { selected.insert(card.id) } else { selected.remove(card.id) }
                        }
                    ))
                }
            }
            ErrorText(message: error)
            PrimaryButton(title: "Save travel notice") {
                Task {
                    guard !destinations.isEmpty else {
                        error = "Enter a destination."
                        return
                    }
                    do {
                        let response = try await app.api.travel(
                            token: app.requireToken(),
                            destinations: destinations,
                            start: ISODate.string(start),
                            end: ISODate.string(end),
                            cardIds: Array(selected)
                        )
                        confirmation = response.confirmation
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
            }
            .listRowBackground(Color.clear)
        }
        .navigationTitle("Travel notifications")
        .task {
            cards = (try? await app.api.cards(token: app.requireToken())) ?? []
            selected = Set(cards.map(\.id))
        }
    }
}

struct DocumentsView: View {
    @Environment(AppState.self) private var app
    @State private var docs: [MemberDocument] = []
    @State private var pdf: Data?
    @State private var title = ""

    var body: some View {
        List(docs) { doc in
            Button {
                Task {
                    if let file = try? await app.api.documentFile(token: app.requireToken(), id: doc.id),
                       let data = Data(base64Encoded: file.pdfBase64) {
                        pdf = data
                        title = doc.title
                    }
                }
            } label: {
                VStack(alignment: .leading) {
                    Text(doc.title)
                    Text("\(doc.category) · \(doc.postedOn)")
                        .font(.caption)
                        .foregroundStyle(XCUTheme.muted)
                }
            }
        }
        .navigationTitle("eDocuments")
        .sheet(isPresented: Binding(get: { pdf != nil }, set: { if !$0 { pdf = nil } })) {
            NavigationStack {
                PDFKitView(data: pdf ?? Data())
                    .navigationTitle(title)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { pdf = nil } } }
            }
        }
        .task { docs = (try? await app.api.documents(token: app.requireToken())) ?? [] }
    }
}

struct ContactView: View {
    @Environment(AppState.self) private var app
    @State private var subject = ""
    @State private var body = ""
    @State private var confirmation: String?

    var body: some View {
        Form {
            Section("Call") {
                Link("Call (555) 010-0199", destination: URL(string: "tel:5550100199")!)
                    .frame(minHeight: 44)
                Text("Member service hours (demo): Mon–Fri 8:00 a.m.–6:00 p.m. CT")
            }
            Section("Secure message") {
                TextField("Subject", text: $subject)
                TextField("Message", text: $body, axis: .vertical)
                    .lineLimit(4...8)
                if let confirmation { Text("Sent. Confirmation \(confirmation)") }
                PrimaryButton(title: "Send message", enabled: !subject.isEmpty && !body.isEmpty) {
                    Task {
                        confirmation = try? await app.api.sendMessage(token: app.requireToken(), subject: subject, body: body).confirmation
                    }
                }
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Contact")
    }
}

struct ATMListView: View {
    private let rows: [LocationRow] = [
        LocationRow(id: "1", name: "HQ Branch", address: "100 Public Safety Way, Kansas City, KS", hours: "Mon–Fri 9–5", kind: "Branch", phone: "(555) 010-0199"),
        LocationRow(id: "2", name: "North ATM", address: "800 Patrol Ave", hours: "24 hours", kind: "ATM", phone: nil),
        LocationRow(id: "3", name: "Hospital kiosk ATM", address: "12 Mercy Plaza", hours: "24 hours", kind: "ATM", phone: nil)
    ]

    var body: some View {
        List(rows) { row in
            VStack(alignment: .leading, spacing: 4) {
                Text(row.name).font(.headline)
                Text(row.kind).font(.caption).foregroundStyle(XCUTheme.muted)
                Text(row.address)
                Text(row.hours)
                if let phone = row.phone, let url = URL(string: "tel:\(phone.filter(\.isNumber))") {
                    Link(phone, destination: url).frame(minHeight: 44)
                }
            }
        }
        .navigationTitle("ATM & branches")
    }
}

struct OverdraftView: View {
    @Environment(AppState.self) private var app
    @State private var enabled = false

    var body: some View {
        Form {
            Toggle("Courtesy pay / overdraft (demo)", isOn: $enabled)
                .onChange(of: enabled) { _, value in
                    Task { _ = try? await app.api.patchSettings(token: app.requireToken(), body: ["overdraftEnabled": value]) }
                }
            Text("This toggle only updates the mock profile. It is not a Reg E opt-in with a real processor.")
                .font(.footnote)
                .foregroundStyle(XCUTheme.muted)
        }
        .navigationTitle("Overdraft")
        .onAppear { enabled = app.settings?.overdraftEnabled ?? false }
    }
}

struct SecuritySettingsView: View {
    @Environment(AppState.self) private var app
    @State private var timeout: Double = 120
    @State private var newPIN = ""

    var body: some View {
        Form {
            Section("Unlock") {
                Text(app.biometricEnabled() ? "\(BiometricAuth.biometryTitle()) is on" : "\(BiometricAuth.biometryTitle()) is off")
                Button("Enable \(BiometricAuth.biometryTitle())") {
                    Task { await app.enableBiometrics(true) }
                }
                .frame(minHeight: 44)
                SecureField("Replace PIN (6 digits)", text: $newPIN)
                    .keyboardType(.numberPad)
                Button("Save new PIN") {
                    if PINRules.isValid(newPIN) { app.savePIN(newPIN); newPIN = "" }
                }
                .frame(minHeight: 44)
            }
            Section("Session") {
                Slider(value: $timeout, in: 60...600, step: 30) {
                    Text("Auto-lock")
                }
                Text("Auto-lock after \(Int(timeout)) seconds")
                Button("Save timeout") {
                    Task {
                        app.settings = try? await app.api.patchSettings(
                            token: app.requireToken(),
                            body: ["sessionTimeoutSeconds": Int(timeout)]
                        )
                    }
                }
            }
            Section("This device") {
                Text("Demo device · iPhone · last sign-in just now")
            }
        }
        .navigationTitle("Security")
        .onAppear { timeout = Double(app.timeoutSeconds) }
    }
}

struct AlertPreferencesView: View {
    @Environment(AppState.self) private var app
    @State private var prefs = AlertPreferences(
        login: true, lowBalance: true, largeTransaction: true,
        transferStatus: true, depositStatus: true, billDue: true,
        loanDue: true, docReady: true, travel: true
    )

    var body: some View {
        Form {
            Toggle("New sign-in", isOn: $prefs.login)
            Toggle("Low balance", isOn: $prefs.lowBalance)
            Toggle("Large transaction", isOn: $prefs.largeTransaction)
            Toggle("Transfer status", isOn: $prefs.transferStatus)
            Toggle("Check deposit status", isOn: $prefs.depositStatus)
            Toggle("Bill due / paid", isOn: $prefs.billDue)
            Toggle("Loan due", isOn: $prefs.loanDue)
            Toggle("eDocument ready", isOn: $prefs.docReady)
            Toggle("Travel notice", isOn: $prefs.travel)
            Button("Save") {
                Task {
                    app.settings = try? await app.api.patchSettings(
                        token: app.requireToken(),
                        body: [
                            "alertPreferences": [
                                "login": prefs.login,
                                "lowBalance": prefs.lowBalance,
                                "largeTransaction": prefs.largeTransaction,
                                "transferStatus": prefs.transferStatus,
                                "depositStatus": prefs.depositStatus,
                                "billDue": prefs.billDue,
                                "loanDue": prefs.loanDue,
                                "docReady": prefs.docReady,
                                "travel": prefs.travel
                            ]
                        ]
                    )
                }
            }
            .frame(minHeight: 44)
        }
        .navigationTitle("Alert preferences")
        .onAppear { if let p = app.settings?.alertPreferences { prefs = p } }
    }
}

/// Shared multi-step application wrapper.
private func applicationChrome<Content: View>(
    title: String,
    step: Int,
    total: Int,
    confirmation: String?,
    @ViewBuilder content: () -> Content
) -> some View {
    Form {
        if let confirmation {
            Text("Submitted for review (demo). Confirmation \(confirmation)")
                .foregroundStyle(XCUTheme.success)
        } else {
            ProgressView(value: Double(step), total: Double(total))
                .accessibilityLabel("Step \(step) of \(total)")
            content()
        }
    }
    .navigationTitle(title)
}

private enum ISODate {
    static func string(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

/// Thin PDF preview using PDFKit.
struct PDFKitView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(data: data)
        view.accessibilityLabel = "Document preview"
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(data: data)
    }
}
