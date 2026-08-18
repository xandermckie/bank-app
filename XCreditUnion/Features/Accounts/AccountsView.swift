/// X Credit Union — Accounts tab, detail, inbox, organize.
/// Groups loans and investing on the home list so they are not hidden below the fold.
import SwiftUI

struct AccountsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded: Set<AccountGroup> = Set(AccountGroup.allCasesForUI)
    @State private var showInbox = false
    @State private var showOrganize = false
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DemoBanner(compact: true)
                    summaryCard
                    hideRow
                    ForEach(AccountGroup.allCasesForUI, id: \.self) { group in
                        groupSection(group)
                    }
                }
                .padding()
            }
            .background(XCUTheme.background.ignoresSafeArea())
            .navigationTitle("Accounts")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showInbox = true } label: {
                        Image(systemName: app.unreadCount > 0 ? "bell.badge" : "bell")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(app.unreadCount > 0 ? XCUTheme.brandRed : XCUTheme.primary, XCUTheme.primary)
                    }
                    .accessibilityLabel("Inbox, \(app.unreadCount) unread")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showOrganize = true } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel("Organize accounts")
                }
            }
            .navigationDestination(for: Account.self) { account in
                AccountDetailView(account: account)
            }
            .sheet(isPresented: $showInbox) { InboxView() }
            .sheet(isPresented: $showOrganize) { OrganizeAccountsView() }
            .refreshable { try? await app.refreshAll() }
        }
        .onAppear { app.ping() }
    }

    private var depositTotal: Money {
        let cents = app.accounts.filter { !$0.kind.isLoan && $0.kind != .investment }.reduce(0) { $0 + $1.availableCents }
        return Money(cents: cents)
    }

    private var summaryCard: some View {
        XCUCard {
            HStack {
                Image(systemName: "rectangle.stack")
                    .foregroundStyle(XCUTheme.primary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text("All deposit accounts")
                        .font(.headline)
                    Text(app.maskedBalance(depositTotal))
                        .font(.title.monospacedDigit().weight(.bold))
                        .privacySensitive()
                    Text("Available")
                        .font(.caption)
                        .foregroundStyle(XCUTheme.muted)
                }
                Spacer()
                Text("\(app.accounts.count)")
                    .font(.headline)
                    .foregroundStyle(XCUTheme.onPrimary)
                    .frame(width: 36, height: 36)
                    .background(XCUTheme.primaryFill)
                    .clipShape(Circle())
                    .accessibilityLabel("\(app.accounts.count) accounts")
            }
        }
    }

    private var hideRow: some View {
        Button {
            Task {
                if app.hideBalances {
                    if app.biometricEnabled() {
                        let ok = await BiometricAuth.authenticate(reason: "Show balances")
                        if ok { await app.setHideBalances(false) }
                    } else {
                        await app.setHideBalances(false)
                    }
                } else {
                    await app.setHideBalances(true)
                }
            }
        } label: {
            Label(app.hideBalances ? "Show balances" : "Hide balances", systemImage: app.hideBalances ? "eye" : "eye.slash")
                .frame(minHeight: 44)
        }
        .accessibilityValue(app.hideBalances ? "hidden" : "visible")
    }

    private func groupSection(_ group: AccountGroup) -> some View {
        let items = app.accounts.filter { $0.group == group }
        guard !items.isEmpty else { return AnyView(EmptyView()) }
        let open = expanded.contains(group)
        let total = Money(cents: items.reduce(0) { $0 + $1.balanceCents })
        return AnyView(
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    if open { expanded.remove(group) } else { expanded.insert(group) }
                } label: {
                    HStack {
                        SectionLabel(text: group.rawValue)
                        Spacer()
                        Text(app.maskedBalance(total))
                            .font(.subheadline.monospacedDigit())
                            .privacySensitive()
                        Image(systemName: "chevron.up")
                            .rotationEffect(.degrees(open ? 0 : 180))
                            .animation(XCUMotion.standard(reduceMotion), value: open)
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityLabel(group.rawValue)
                .accessibilityValue(open ? "expanded" : "collapsed")
                .accessibilityHint("Double tap to \(open ? "collapse" : "expand")")
                if open {
                    ForEach(items) { account in
                        Button { path.append(account) } label: {
                            accountRow(account)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        )
    }

    private func accountRow(_ account: Account) -> some View {
        XCUCard {
            HStack(spacing: 12) {
                Image(systemName: account.kind.systemImage)
                    .foregroundStyle(XCUTheme.primary)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.name)
                        .font(.headline)
                        .foregroundStyle(XCUTheme.foreground)
                    Text("\(account.maskedNumber)  \(account.shareId)")
                        .font(.caption)
                        .foregroundStyle(XCUTheme.muted)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(app.maskedBalance(account.money))
                        .font(.headline.monospacedDigit())
                        .privacySensitive()
                    if account.kind.canSend, account.availableCents != account.balanceCents {
                        Text("Avail \(app.maskedBalance(account.available))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(XCUTheme.muted)
                    }
                    if account.kind.isLoan {
                        Text("Principal remaining")
                            .font(.caption2)
                            .foregroundStyle(XCUTheme.muted)
                    }
                }
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(XCUTheme.muted)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(account.name), \(account.shareId), \(app.hideBalances ? "balance hidden" : account.money.formatted())")
        .accessibilityAddTraits(.isButton)
    }
}

struct AccountDetailView: View {
    @Environment(AppState.self) private var app
    let account: Account
    @State private var txs: [Transaction] = []
    @State private var error: String?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(app.maskedBalance(account.money))
                        .font(.largeTitle.monospacedDigit().weight(.bold))
                        .privacySensitive()
                    Text("Available \(app.maskedBalance(account.available))")
                    Text("\(account.maskedNumber) · \(account.shareId)")
                        .foregroundStyle(XCUTheme.muted)
                }
                NavigationLink("Move money") { TransferView(prefillFrom: account.id) }
            }
            Section("Activity") {
                if txs.isEmpty {
                    Text("No transactions yet.")
                        .foregroundStyle(XCUTheme.muted)
                }
                ForEach(txs) { tx in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(tx.name)
                            Text(tx.postedOn)
                                .font(.caption)
                                .foregroundStyle(XCUTheme.muted)
                            if tx.pending {
                                Label("Pending", systemImage: "clock")
                                    .font(.caption2)
                            }
                        }
                        Spacer()
                        Text(Money(cents: tx.amountCents).formatted())
                            .font(.body.monospacedDigit())
                            .foregroundStyle(tx.amountCents < 0 ? XCUTheme.foreground : XCUTheme.success)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle(account.name)
        .task {
            do {
                txs = try await app.api.transactions(token: app.requireToken(), accountId: account.id)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

struct InboxView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if app.inbox.isEmpty {
                    Text("No alerts yet.")
                        .foregroundStyle(XCUTheme.muted)
                }
                ForEach(app.inbox) { item in
                    Button {
                        Task {
                            try? await app.api.markRead(token: app.requireToken(), id: item.id)
                            try? await app.refreshAll()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.title).font(.headline)
                                if !item.read {
                                    Circle().fill(XCUTheme.brandRed).frame(width: 8, height: 8)
                                        .accessibilityLabel("Unread")
                                }
                            }
                            Text(item.body).font(.subheadline).foregroundStyle(XCUTheme.muted)
                            Text(item.createdOn).font(.caption2).foregroundStyle(XCUTheme.muted)
                        }
                    }
                }
            }
            .navigationTitle("Inbox")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct OrganizeAccountsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var ids: [String] = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(ids, id: \.self) { id in
                    if let account = app.accounts.first(where: { $0.id == id }) {
                        Text("\(account.name)  \(account.shareId)")
                    }
                }
                .onMove { from, to in
                    ids.move(fromOffsets: from, toOffset: to)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Reorder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            try? await app.api.reorder(token: app.requireToken(), ids: ids)
                            try? await app.refreshAll()
                            dismiss()
                        }
                    }
                }
            }
            .onAppear { ids = app.accounts.map(\.id) }
        }
    }
}

extension AccountGroup {
    static var allCasesForUI: [AccountGroup] {
        [.checkingShares, .savingsCDs, .loans, .investing]
    }
}
