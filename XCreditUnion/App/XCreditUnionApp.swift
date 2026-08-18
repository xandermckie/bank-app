/// X Credit Union iOS prototype.
/// Not a real financial institution. Not NCUA insured. Fake member data only.
import SwiftUI

@main
struct XCreditUnionApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .preferredColorScheme(nil)
        }
    }
}
