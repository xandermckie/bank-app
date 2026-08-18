/// X Credit Union — in-process HTTP interceptor for `api.xcu.test`.
/// Swap-later: delete this class from the session config and point at a vendor sandbox.
import Foundation

final class MockURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == APIConfig.host
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            fail(code: 400, error: "bad_request")
            return
        }
        let path = url.path
        let method = request.httpMethod ?? "GET"
        let token = bearerToken()
        let body = request.httpBody ?? httpBodyFromStream()

        do {
            let (status, data) = try route(method: method, path: path, token: token, body: body)
            let response = HTTPURLResponse(
                url: url,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch MockStore.StoreError.unauthorized {
            fail(code: 401, error: "unauthorized")
        } catch MockStore.StoreError.invalidCredentials {
            fail(code: 401, error: "invalid_credentials")
        } catch MockStore.StoreError.invalidCode {
            fail(code: 401, error: "invalid_code")
        } catch MockStore.StoreError.usernameTaken {
            fail(code: 409, error: "username_taken")
        } catch MockStore.StoreError.validation(let message) {
            fail(code: 400, error: message)
        } catch {
            fail(code: 500, error: "server_error")
        }
    }

    override func stopLoading() {}

    private func route(method: String, path: String, token: String?, body: Data?) throws -> (Int, Data) {
        let store = MockStore.shared
        let json = body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]

        switch (method, path) {
        case ("POST", "/auth/login"):
            let username = json["username"] as? String ?? ""
            let password = json["password"] as? String ?? ""
            let result = try store.login(username: username, password: password)
            return try ok(LoginResponse(challengeId: result.challengeId, maskedDestination: result.masked, demoCode: result.demoCode))

        case ("POST", "/auth/mfa"):
            let id = json["challengeId"] as? String ?? ""
            let code = json["code"] as? String ?? ""
            let result = try store.verifyMFA(challengeId: id, code: code)
            return try ok(SessionResponse(token: result.token, member: result.member))

        case ("POST", "/auth/enroll"):
            let result = try store.enroll(
                fullName: json["fullName"] as? String ?? "",
                username: json["username"] as? String ?? "",
                password: json["password"] as? String ?? "",
                eligibility: json["eligibility"] as? String ?? "family"
            )
            return try ok(LoginResponse(challengeId: result.challengeId, maskedDestination: result.masked, demoCode: result.demoCode))

        case ("POST", "/auth/forgot"):
            let username = json["username"] as? String ?? ""
            let code = store.forgot(username: username)
            return try ok(["ok": true, "demoCode": code])

        case ("POST", "/auth/logout"):
            if let token { store.logout(token: token) }
            return (204, Data())

        case ("GET", "/member"):
            return try ok(MemberResponse(member: try store.member(token: require(token))))

        case ("GET", "/accounts"):
            return try ok(AccountsResponse(accounts: try store.accounts(token: require(token))))

        case ("PATCH", "/accounts/order"):
            let ids = json["ids"] as? [String] ?? []
            try store.reorderAccounts(token: require(token), ids: ids)
            return try ok(["ok": true])

        case ("GET", "/transfers"):
            return try ok(TransfersResponse(transfers: try store.transfers(token: require(token))))

        case ("POST", "/transfers"):
            let record = try store.createTransfer(
                token: require(token),
                fromId: json["fromAccountId"] as? String ?? "",
                toAccountId: json["toAccountId"] as? String,
                toExternalId: json["toExternalAccountId"] as? String,
                toMemberNumber: json["toMemberNumber"] as? String,
                amountCents: int(json, "amountCents"),
                memo: json["memo"] as? String,
                scheduledOn: json["scheduledOn"] as? String
            )
            return try ok(ConfirmationResponse(confirmation: record.confirmation, status: record.status.rawValue, transfer: record))

        case ("GET", "/external-accounts"):
            return try ok(ExternalsResponse(accounts: try store.externalAccounts(token: require(token))))

        case ("POST", "/external-accounts"):
            let ext = try store.addExternal(
                token: require(token),
                nickname: json["nickname"] as? String ?? "External",
                routing: json["routingNumber"] as? String ?? "",
                accountNumber: json["accountNumber"] as? String ?? "",
                type: json["accountType"] as? String ?? "checking"
            )
            return try ok(ConfirmationResponse(confirmation: ext.id, account: ext, demoMicroCents: ext.demoMicroCents))

        case ("GET", "/deposits"):
            return try ok(DepositsResponse(deposits: try store.deposits(token: require(token))))

        case ("POST", "/deposits"):
            let front = json["frontImageBase64"] as? String ?? ""
            let back = json["backImageBase64"] as? String ?? ""
            let dep = try store.createDeposit(
                token: require(token),
                accountId: json["accountId"] as? String ?? "",
                amountCents: int(json, "amountCents"),
                hasFront: !front.isEmpty,
                hasBack: !back.isEmpty
            )
            return try ok(ConfirmationResponse(confirmation: dep.confirmation, status: dep.status.rawValue, deposit: dep))

        case ("GET", "/payees"):
            return try ok(PayeesResponse(payees: try store.payees(token: require(token))))

        case ("POST", "/payees"):
            let payee = try store.addPayee(
                token: require(token),
                name: json["name"] as? String ?? "",
                accountMasked: json["accountMasked"] as? String ?? "••••"
            )
            return try ok(payee)

        case ("GET", "/bills"):
            return try ok(BillsResponse(bills: try store.bills(token: require(token))))

        case ("POST", "/bills"):
            let bill = try store.payBill(
                token: require(token),
                payeeId: json["payeeId"] as? String ?? "",
                fromId: json["fromAccountId"] as? String ?? "",
                amountCents: int(json, "amountCents"),
                sendOn: json["sendOn"] as? String
            )
            return try ok(ConfirmationResponse(confirmation: bill.confirmation, status: bill.status.rawValue, bill: bill))

        case ("GET", "/cards"):
            return try ok(CardsResponse(cards: try store.cards(token: require(token))))

        case ("GET", "/inbox"):
            return try ok(InboxResponse(items: try store.inbox(token: require(token))))

        case ("GET", "/documents"):
            return try ok(DocumentsResponse(documents: try store.documents(token: require(token))))

        case ("GET", "/settings"):
            return try ok(SettingsResponse(settings: try store.settings(token: require(token))))

        case ("PATCH", "/settings"):
            let alerts: AlertPreferences? = {
                guard let raw = json["alertPreferences"] as? [String: Any] else { return nil }
                return AlertPreferences(
                    login: nsBool(raw, "login", true),
                    lowBalance: nsBool(raw, "lowBalance", true),
                    largeTransaction: nsBool(raw, "largeTransaction", true),
                    transferStatus: nsBool(raw, "transferStatus", true),
                    depositStatus: nsBool(raw, "depositStatus", true),
                    billDue: nsBool(raw, "billDue", true),
                    loanDue: nsBool(raw, "loanDue", true),
                    docReady: nsBool(raw, "docReady", true),
                    travel: nsBool(raw, "travel", true)
                )
            }()
            let settings = try store.patchSettings(
                token: require(token),
                hideBalances: json["hideBalances"] == nil ? nil : bool(json, "hideBalances"),
                overdraft: json["overdraftEnabled"] == nil ? nil : bool(json, "overdraftEnabled"),
                timeout: json["sessionTimeoutSeconds"] as? Int ?? (json["sessionTimeoutSeconds"] as? NSNumber)?.intValue,
                alerts: alerts,
                faceID: json["faceIDEnabled"] == nil ? nil : bool(json, "faceIDEnabled")
            )
            return try ok(SettingsResponse(settings: settings))

        case ("POST", "/messages"):
            let conf = try store.sendMessage(
                token: require(token),
                subject: json["subject"] as? String ?? "",
                body: json["body"] as? String ?? ""
            )
            return try ok(ConfirmationResponse(confirmation: conf))

        case ("POST", "/travel-notices"):
            let ids = json["cardIds"] as? [String] ?? []
            let notice = try store.addTravel(
                token: require(token),
                destinations: json["destinations"] as? String ?? "",
                start: json["startDate"] as? String ?? "",
                end: json["endDate"] as? String ?? "",
                cardIds: ids
            )
            return try ok(ConfirmationResponse(confirmation: notice.confirmation, notice: notice))

        case ("POST", "/applications/share"),
             ("POST", "/applications/loan"),
             ("POST", "/applications/invest"):
            let kind = path.split(separator: "/").last.map(String.init) ?? "application"
            let record = try store.submitApplication(
                token: require(token),
                kind: kind,
                summary: json["summary"] as? String ?? kind
            )
            return try ok(ConfirmationResponse(confirmation: record.confirmation, status: record.status, application: record))

        default:
            return try nested(method: method, path: path, token: token, json: json, store: store)
        }
    }

    private func nested(method: String, path: String, token: String?, json: [String: Any], store: MockStore) throws -> (Int, Data) {
        let parts = path.split(separator: "/").map(String.init)
        if method == "GET", parts.count == 3, parts[0] == "accounts", parts[2] == "transactions" {
            return try ok(TransactionsResponse(transactions: try store.transactions(token: require(token), accountId: parts[1])))
        }
        if method == "POST", parts.count == 3, parts[0] == "external-accounts", parts[2] == "verify" {
            try store.verifyExternal(
                token: require(token),
                id: parts[1],
                amount1: int(json, "amount1Cents"),
                amount2: int(json, "amount2Cents")
            )
            return try ok(["ok": true])
        }
        if method == "POST", parts.count == 3, parts[0] == "cards", parts[2] == "freeze" {
            let card = try store.setCardFrozen(
                token: require(token),
                cardId: parts[1],
                frozen: bool(json, "frozen")
            )
            return try ok(ConfirmationResponse(confirmation: card.id, card: card))
        }
        if method == "POST", parts.count == 3, parts[0] == "cards", parts[2] == "replace" {
            let card = try store.replaceCard(token: require(token), cardId: parts[1])
            return try ok(ConfirmationResponse(confirmation: card.id, card: card))
        }
        if method == "POST", parts.count == 3, parts[0] == "inbox", parts[2] == "read" {
            try store.markRead(token: require(token), id: parts[1])
            return try ok(["ok": true])
        }
        if method == "GET", parts.count == 2, parts[0] == "documents" {
            let file = try store.documentPDF(token: require(token), id: parts[1])
            return try ok(DocumentFileResponse(filename: file.filename, pdfBase64: file.data.base64EncodedString()))
        }
        throw MockStore.StoreError.validation("not_found")
    }

    private func bearerToken() -> String? {
        guard let header = request.value(forHTTPHeaderField: "Authorization"),
              header.hasPrefix("Bearer ") else { return nil }
        return String(header.dropFirst(7))
    }

    private func httpBodyFromStream() -> Data? {
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufSize = 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufSize)
            if read > 0 { data.append(buffer, count: read) } else { break }
        }
        return data
    }

    /// JSONSerialization boxes numbers as NSNumber, which does not cast to Int with `as?`.
    private func int(_ json: [String: Any], _ key: String) -> Int {
        if let i = json[key] as? Int { return i }
        if let n = json[key] as? NSNumber { return n.intValue }
        if let s = json[key] as? String, let i = Int(s) { return i }
        return 0
    }

    private func nsBool(_ json: [String: Any], _ key: String, _ fallback: Bool) -> Bool {
        if json[key] == nil { return fallback }
        if let b = json[key] as? Bool { return b }
        if let n = json[key] as? NSNumber { return n.boolValue }
        return fallback
    }
    private func bool(_ json: [String: Any], _ key: String) -> Bool {
        if let b = json[key] as? Bool { return b }
        if let n = json[key] as? NSNumber { return n.boolValue }
        return false
    }

    private func require(_ token: String?) throws -> String {
        guard let token, !token.isEmpty else { throw MockStore.StoreError.unauthorized }
        return token
    }

    private func ok<T: Encodable>(_ value: T) throws -> (Int, Data) {
        let data = try JSONEncoder().encode(value)
        return (200, data)
    }

    private func ok(_ dict: [String: Any]) throws -> (Int, Data) {
        (200, try JSONSerialization.data(withJSONObject: dict))
    }

    private func fail(code: Int, error: String) {
        let url = request.url ?? APIConfig.baseURL
        let data = try? JSONEncoder().encode(APIErrorBody(error: error))
        let response = HTTPURLResponse(
            url: url,
            statusCode: code,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        if let data { client?.urlProtocol(self, didLoad: data) }
        client?.urlProtocolDidFinishLoading(self)
    }
}

private extension ApplicationRecord {
    var status: String { "submitted_demo" }
}
