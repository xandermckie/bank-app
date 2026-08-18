/// X Credit Union — four-tab shell matching the current CU app: Accounts, Transfer, Deposit, Menu.
import SwiftUI

struct MainTabView: View {
    @Environment(AppState.self) private var app
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            AccountsView()
                .tabItem { Label("Accounts", systemImage: "wallet.pass") }
                .tag(0)
                .accessibilityLabel("Accounts")
            TransferView()
                .tabItem { Label("Transfer", systemImage: "arrow.up.arrow.down") }
                .tag(1)
            DepositView()
                .tabItem { Label("Deposit", systemImage: "camera") }
                .tag(2)
            MenuView()
                .tabItem { Label("Menu", systemImage: "square.grid.2x2") }
                .tag(3)
        }
        .tint(XCUTheme.primaryFill)
        .onChange(of: tab) { _, _ in app.ping() }
    }
}
