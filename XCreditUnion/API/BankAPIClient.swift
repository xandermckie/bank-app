/// X Credit Union — URLSession client matching API.md.
/// Views talk to AppState, not this type, so HTTP stays in one place.
import Foundation

enum APIClientError: LocalizedError {
    case http(String)
    case decoding
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .http(let message): return message
        case .decoding: return "Something went wrong reading the response. Try again."
        case .unauthorized: return "Your session expired. Sign in again."
        }
    }
}

final class BankAPIClient: Sendable {
    private let session: URLSession

    init(session: URLSession = APIConfig.makeSession()) {
        self.session = session
    }

    func login(username: String, password: String) async throws -> LoginResponse {
        try await post("/auth/login", body: ["username": username, "password": password], token: nil)
    }

    func verifyMFA(challengeId: String, code: String) async throws -> SessionResponse {
        try await post("/auth/mfa", body: ["challengeId": challengeId, "code": code], token: nil)
    }

    func enroll(fullName: String, username: String, password: String, eligibility: String) async throws -> LoginResponse {
        try await post("/auth/enroll", body: [
            "fullName": fullName,
            "username": username,
            "password": password,
            "eligibility": eligibility
        ], token: nil)
    }

    func forgot(username: String) async throws -> ForgotResponse {
        try await post("/auth/forgot", body: ["username": username], token: nil)
    }

    func logout(token: String) async {
        _ = try? await send(path: "/auth/logout", method: "POST", token: token, body: nil as [String: String]?)
    }

    func member(token: String) async throws -> Member {
        try await get("/member", token: token, as: MemberResponse.self).member
    }

    func accounts(token: String) async throws -> [Account] {
        try await get("/accounts", token: token, as: AccountsResponse.self).accounts
    }

    func transactions(token: String, accountId: String) async throws -> [Transaction] {
        try await get("/accounts/\(accountId)/transactions", token: token, as: TransactionsResponse.self).transactions
    }

    func reorder(token: String, ids: [String]) async throws {
        let _: [String: Bool] = try await send(path: "/accounts/order", method: "PATCH", token: token, body: ["ids": ids])
    }

    func transfers(token: String) async throws -> [TransferRecord] {
        try await get("/transfers", token: token, as: TransfersResponse.self).transfers
    }

    func createTransfer(
        token: String,
        fromAccountId: String,
        toAccountId: String?,
        toExternalAccountId: String?,
        toMemberNumber: String?,
        amountCents: Int,
        memo: String?,
        scheduledOn: String?
    ) async throws -> ConfirmationResponse {
        var body: [String: Any] = [
            "fromAccountId": fromAccountId,
            "amountCents": amountCents
        ]
        if let toAccountId { body["toAccountId"] = toAccountId }
        if let toExternalAccountId { body["toExternalAccountId"] = toExternalAccountId }
        if let toMemberNumber { body["toMemberNumber"] = toMemberNumber }
        if let memo { body["memo"] = memo }
        if let scheduledOn { body["scheduledOn"] = scheduledOn }
        return try await send(path: "/transfers", method: "POST", token: token, body: body)
    }

    func externals(token: String) async throws -> [ExternalAccount] {
        try await get("/external-accounts", token: token, as: ExternalsResponse.self).accounts
    }

    func addExternal(token: String, nickname: String, routing: String, account: String, type: String) async throws -> ConfirmationResponse {
        try await send(path: "/external-accounts", method: "POST", token: token, body: [
            "nickname": nickname,
            "routingNumber": routing,
            "accountNumber": account,
            "accountType": type
        ])
    }

    func verifyExternal(token: String, id: String, amount1: Int, amount2: Int) async throws {
        let _: [String: Bool] = try await send(
            path: "/external-accounts/\(id)/verify",
            method: "POST",
            token: token,
            body: ["amount1Cents": amount1, "amount2Cents": amount2]
        )
    }

    func deposits(token: String) async throws -> [CheckDeposit] {
        try await get("/deposits", token: token, as: DepositsResponse.self).deposits
    }

    func createDeposit(token: String, accountId: String, amountCents: Int, front: Data, back: Data) async throws -> ConfirmationResponse {
        try await send(path: "/deposits", method: "POST", token: token, body: [
            "accountId": accountId,
            "amountCents": amountCents,
            "frontImageBase64": front.base64EncodedString(),
            "backImageBase64": back.base64EncodedString()
        ])
    }

    func payees(token: String) async throws -> [Payee] {
        try await get("/payees", token: token, as: PayeesResponse.self).payees
    }

    func addPayee(token: String, name: String, masked: String) async throws -> Payee {
        try await send(path: "/payees", method: "POST", token: token, body: [
            "name": name,
            "accountMasked": masked
        ])
    }

    func bills(token: String) async throws -> [BillPayment] {
        try await get("/bills", token: token, as: BillsResponse.self).bills
    }

    func payBill(token: String, payeeId: String, fromId: String, amountCents: Int, sendOn: String?) async throws -> ConfirmationResponse {
        var body: [String: Any] = [
            "payeeId": payeeId,
            "fromAccountId": fromId,
            "amountCents": amountCents
        ]
        if let sendOn { body["sendOn"] = sendOn }
        return try await send(path: "/bills", method: "POST", token: token, body: body)
    }

    func cards(token: String) async throws -> [Card] {
        try await get("/cards", token: token, as: CardsResponse.self).cards
    }

    func freezeCard(token: String, id: String, frozen: Bool) async throws -> ConfirmationResponse {
        try await send(path: "/cards/\(id)/freeze", method: "POST", token: token, body: ["frozen": frozen])
    }

    func replaceCard(token: String, id: String) async throws -> ConfirmationResponse {
        try await send(path: "/cards/\(id)/replace", method: "POST", token: token, body: [String: String]())
    }

    func inbox(token: String) async throws -> [InboxItem] {
        try await get("/inbox", token: token, as: InboxResponse.self).items
    }

    func markRead(token: String, id: String) async throws {
        let _: [String: Bool] = try await send(path: "/inbox/\(id)/read", method: "POST", token: token, body: [String: String]())
    }

    func documents(token: String) async throws -> [MemberDocument] {
        try await get("/documents", token: token, as: DocumentsResponse.self).documents
    }

    func documentFile(token: String, id: String) async throws -> DocumentFileResponse {
        try await get("/documents/\(id)", token: token, as: DocumentFileResponse.self)
    }

    func settings(token: String) async throws -> MemberSettings {
        try await get("/settings", token: token, as: SettingsResponse.self).settings
    }

    func patchSettings(token: String, body: [String: Any]) async throws -> MemberSettings {
        try await send(path: "/settings", method: "PATCH", token: token, body: body, as: SettingsResponse.self).settings
    }

    func sendMessage(token: String, subject: String, body: String) async throws -> ConfirmationResponse {
        try await send(path: "/messages", method: "POST", token: token, body: ["subject": subject, "body": body])
    }

    func travel(token: String, destinations: String, start: String, end: String, cardIds: [String]) async throws -> ConfirmationResponse {
        try await send(path: "/travel-notices", method: "POST", token: token, body: [
            "destinations": destinations,
            "startDate": start,
            "endDate": end,
            "cardIds": cardIds
        ])
    }

    func apply(token: String, kind: String, summary: String) async throws -> ConfirmationResponse {
        try await send(path: "/applications/\(kind)", method: "POST", token: token, body: ["summary": summary])
    }

    private func get<T: Decodable>(_ path: String, token: String?, as type: T.Type) async throws -> T {
        try await send(path: path, method: "GET", token: token, body: nil as [String: String]?, as: type)
    }

    private func post<T: Decodable>(_ path: String, body: [String: Any], token: String?) async throws -> T {
        try await send(path: path, method: "POST", token: token, body: body, as: T.self)
    }

    private func send<T: Decodable, B>(path: String, method: String, token: String?, body: B?, as type: T.Type = T.self) async throws -> T {
        let data = try await send(path: path, method: method, token: token, body: body)
        if data.isEmpty, T.self == ConfirmationResponse.self {
            // Should not happen for 200 JSON; 204 logout is not decoded here.
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            if let err = try? JSONDecoder().decode(APIErrorBody.self, from: data) {
                throw APIClientError.http(err.error)
            }
            throw APIClientError.decoding
        }
    }

    private func send<B>(path: String, method: String, token: String?, body: B?) async throws -> Data {
        var components = URLComponents(url: APIConfig.baseURL, resolvingAgainstBaseURL: false)!
        components.path = path.hasPrefix("/") ? path : "/\(path)"
        var request = URLRequest(url: components.url!)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if let dict = body as? [String: Any] {
                request.httpBody = try JSONSerialization.data(withJSONObject: dict)
            } else {
                request.httpBody = try JSONSerialization.data(withJSONObject: body)
            }
        }
        let (data, response) = try await session.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if code == 204 { return data }
        if code == 401 { throw APIClientError.unauthorized }
        if code >= 400 {
            let message = (try? JSONDecoder().decode(APIErrorBody.self, from: data))?.error ?? "Request failed."
            throw APIClientError.http(readable(message))
        }
        return data
    }

    /// Maps API snake tokens to member-facing sentences.
    private func readable(_ error: String) -> String {
        switch error {
        case "invalid_credentials": return "Username or password is incorrect."
        case "invalid_code": return "That code does not match. Try again."
        case "username_taken": return "That username is already in use."
        case "unauthorized": return "Your session expired. Sign in again."
        default: return error
        }
    }
}
