/// X Credit Union — domain models used by the mock API and UI.
/// Prototype only: all identifiers and balances are fake.
import Foundation

/// Product family used to group the Accounts tab.
enum AccountKind: String, Codable, CaseIterable, Sendable {
    case checking
    case savings
    case cd
    case autoLoan
    case personalLoan
    case mortgage
    case investment
}

/// High-level grouping shown as accordion sections on Accounts.
enum AccountGroup: String, Codable, Sendable {
    case checkingShares = "Checking & Shares"
    case savingsCDs = "Savings & CDs"
    case loans = "Loans"
    case investing = "Investing"
}

extension AccountKind {
    /// Maps a product to its Accounts-tab group.
    var group: AccountGroup {
        switch self {
        case .checking: return .checkingShares
        case .savings, .cd: return .savingsCDs
        case .autoLoan, .personalLoan, .mortgage: return .loans
        case .investment: return .investing
        }
    }

    /// SF Symbol name for this product. Icons, not emoji, so they scale with Dynamic Type.
    var systemImage: String {
        switch self {
        case .checking: return "wallet.pass"
        case .savings: return "banknote"
        case .cd: return "lock.rectangle"
        case .autoLoan: return "car"
        case .personalLoan: return "person.text.rectangle"
        case .mortgage: return "house"
        case .investment: return "chart.line.uptrend.xyaxis"
        }
    }

    /// True when this product can receive a mobile check deposit.
    var allowsDeposit: Bool {
        self == .checking || self == .savings
    }

    /// True when this product is a loan that can be paid from a deposit account.
    var isLoan: Bool {
        self == .autoLoan || self == .personalLoan || self == .mortgage
    }

    /// True when funds can leave this account via transfer.
    var canSend: Bool {
        self == .checking || self == .savings
    }
}

/// Signed-in member profile. PII is obviously fake for the pitch.
struct Member: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var fullName: String
    var username: String
    let memberNumber: String
    let phoneMasked: String
    var eligibility: String
}

/// A share, loan, or investment the member can see on Accounts.
struct Account: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var name: String
    let kind: AccountKind
    let shareId: String
    let maskedNumber: String
    var balanceCents: Int
    var availableCents: Int
    var sortIndex: Int

    var group: AccountGroup { kind.group }
    var money: Money { Money(cents: balanceCents) }
    var available: Money { Money(cents: availableCents) }
}

/// A posted or pending ledger line.
struct Transaction: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let accountId: String
    let postedOn: String
    let amountCents: Int
    let name: String
    let pending: Bool
    let type: String
}

/// Status of a transfer, bill, or deposit. Always pair with visible text, not color alone.
enum RailStatus: String, Codable, Sendable {
    case pending
    case scheduled
    case posted
    case rejected
    case cancelled
}

/// Internal, ACH, loan, or member-to-member movement.
struct TransferRecord: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let fromLabel: String
    let toLabel: String
    let amountCents: Int
    var status: RailStatus
    let confirmation: String
    let createdOn: String
    var scheduledOn: String?
    let memo: String?
}

/// Linked account at another institution.
struct ExternalAccount: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var nickname: String
    let routingMasked: String
    let accountMasked: String
    let accountType: String
    var verified: Bool
    /// Demo-only micro-deposit amounts. Never persist these on a real processor.
    var demoMicroCents: [Int]?
}

/// Remote deposit capture attempt.
struct CheckDeposit: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let accountId: String
    let accountName: String
    let amountCents: Int
    var status: RailStatus
    let confirmation: String
    let createdOn: String
    let rejectionReason: String?
}

/// Bill-pay merchant or person.
struct Payee: Codable, Identifiable, Hashable, Sendable {
    let id: String
    var name: String
    var accountMasked: String
}

/// A bill payment the member sent or scheduled.
struct BillPayment: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let payeeName: String
    let amountCents: Int
    var status: RailStatus
    let confirmation: String
    let sendOn: String
}

/// Debit or credit card on the membership.
struct Card: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let lastFour: String
    var frozen: Bool
}

/// In-app inbox row (local mock; not APNs).
struct InboxItem: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let body: String
    let createdOn: String
    var read: Bool
    let kind: String
}

/// eDocument metadata. PDF bytes are fetched separately.
struct MemberDocument: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let category: String
    let postedOn: String
}

/// Travel notice on file.
struct TravelNotice: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let destinations: String
    let startDate: String
    let endDate: String
    let confirmation: String
}

/// ATM or branch row (list only; no MapKit in pass 1).
struct LocationRow: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let address: String
    let hours: String
    let kind: String
    let phone: String?
}

/// Member-facing settings stored in the mock profile.
struct MemberSettings: Codable, Hashable, Sendable {
    var hideBalances: Bool
    var overdraftEnabled: Bool
    var sessionTimeoutSeconds: Int
    var alertPreferences: AlertPreferences
    var faceIDEnabled: Bool
}

/// Which in-app alerts the member asked for.
struct AlertPreferences: Codable, Hashable, Sendable {
    var login: Bool
    var lowBalance: Bool
    var largeTransaction: Bool
    var transferStatus: Bool
    var depositStatus: Bool
    var billDue: Bool
    var loanDue: Bool
    var docReady: Bool
    var travel: Bool
}

/// Application the member submitted (always demo / not underwritten).
struct ApplicationRecord: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let kind: String
    let confirmation: String
    let submittedOn: String
    let summary: String
}

/// API error payload.
struct APIErrorBody: Codable, Sendable {
    let error: String
}
