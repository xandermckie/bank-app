/// X Credit Union — REST DTO wrappers and session configuration.
/// Certificate pinning would attach on the URLSessionDelegate when a real host is used.
import Foundation

enum APIConfig {
    static let host = "api.xcu.test"
    static let baseURL = URL(string: "https://api.xcu.test")!

    /// Session that never leaves the device: mock protocol intercepts this host.
    static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        config.timeoutIntervalForRequest = 8
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }
}

struct LoginResponse: Codable {
    let challengeId: String
    let maskedDestination: String
    /// Demo-only so the pitch can continue without SMS. Strip this field on a real API.
    let demoCode: String
}

struct SessionResponse: Codable {
    let token: String
    let member: Member
}

struct AccountsResponse: Codable { let accounts: [Account] }
struct TransactionsResponse: Codable { let transactions: [Transaction] }
struct TransfersResponse: Codable { let transfers: [TransferRecord] }
struct ExternalsResponse: Codable { let accounts: [ExternalAccount] }
struct DepositsResponse: Codable { let deposits: [CheckDeposit] }
struct PayeesResponse: Codable { let payees: [Payee] }
struct BillsResponse: Codable { let bills: [BillPayment] }
struct CardsResponse: Codable { let cards: [Card] }
struct InboxResponse: Codable { let items: [InboxItem] }
struct DocumentsResponse: Codable { let documents: [MemberDocument] }
struct ConfirmationResponse: Codable {
    let confirmation: String
    var status: String? = nil
    var transfer: TransferRecord? = nil
    var deposit: CheckDeposit? = nil
    var bill: BillPayment? = nil
    var notice: TravelNotice? = nil
    var application: ApplicationRecord? = nil
    var account: ExternalAccount? = nil
    var card: Card? = nil
    var demoMicroCents: [Int]? = nil
    var demoCode: String? = nil
}
struct DocumentFileResponse: Codable { let filename: String; let pdfBase64: String }
struct ForgotResponse: Codable {
    let ok: Bool
    let demoCode: String
}

struct SettingsResponse: Codable { let settings: MemberSettings }
struct MemberResponse: Codable { let member: Member }
