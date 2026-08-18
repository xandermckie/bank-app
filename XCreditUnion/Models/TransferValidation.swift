/// X Credit Union — transfer and bill-pay validation.
/// Keep money rules out of SwiftUI so they can be unit-tested.
import Foundation

/// Why a transfer cannot be submitted. Messages are member-facing.
enum TransferValidationError: String, Error, Equatable {
    case amountNotPositive = "Enter an amount greater than $0.00."
    case sameAccount = "Choose two different accounts."
    case insufficientFunds = "Available balance is too low for this amount."
    case sourceCannotSend = "This account cannot send transfers."
    case loanSourceInvalid = "Pay loans from a checking or savings account."
    case loanTargetInvalid = "That destination is not a loan."
    case externalUnverified = "Verify the external account with micro-deposits first."
    case missingDestination = "Choose where the money should go."
    case memberNumberRequired = "Enter the other member’s 8-digit member number."
    case memberNumberInvalid = "Member number must be 8 digits."
    case cannotPaySelf = "You cannot send a member-to-member transfer to your own number."
}

/// Inputs needed to decide if a transfer is allowed.
struct TransferRequest: Equatable {
    var from: Account?
    var toInternal: Account?
    var toExternal: ExternalAccount?
    var toMemberNumber: String
    var ownMemberNumber: String
    var amount: Money?
}

/// Pure functions for transfer rails. No networking.
enum TransferValidator {
    /// Validates an internal, loan, ACH, or member-to-member request.
    static func validate(_ request: TransferRequest) -> TransferValidationError? {
        guard let amount = request.amount, amount.isPositive else {
            return .amountNotPositive
        }
        guard let from = request.from else {
            return .missingDestination
        }
        guard from.kind.canSend else {
            return .sourceCannotSend
        }
        if amount.cents > from.availableCents {
            return .insufficientFunds
        }

        if let to = request.toInternal {
            if to.id == from.id { return .sameAccount }
            if to.kind.isLoan {
                return nil
            }
            return nil
        }

        if let external = request.toExternal {
            if !external.verified { return .externalUnverified }
            return nil
        }

        let member = request.toMemberNumber.trimmingCharacters(in: .whitespaces)
        if !member.isEmpty {
            let digits = member.filter(\.isNumber)
            guard digits.count == 8 else { return .memberNumberInvalid }
            if digits == request.ownMemberNumber { return .cannotPaySelf }
            return nil
        }

        return .missingDestination
    }

    /// Validates a bill payment from a deposit account.
    static func validateBill(from: Account?, amount: Money?) -> TransferValidationError? {
        guard let amount, amount.isPositive else { return .amountNotPositive }
        guard let from else { return .missingDestination }
        guard from.kind.canSend else { return .sourceCannotSend }
        if amount.cents > from.availableCents { return .insufficientFunds }
        return nil
    }

    /// Validates a mobile check deposit amount against demo daily limit.
    static func validateDeposit(amount: Money?, dailyUsedCents: Int, dailyLimitCents: Int) -> String? {
        guard let amount, amount.isPositive else {
            return "Enter the check amount."
        }
        if amount.cents + dailyUsedCents > dailyLimitCents {
            return "This check would exceed the demo daily deposit limit of \(Money(cents: dailyLimitCents).formatted())."
        }
        return nil
    }
}

/// Session idle lock rules. Default 2 minutes per the pitch spec.
enum SessionRules {
    static let defaultTimeoutSeconds = 120
    static let minimumTimeoutSeconds = 60
    static let maximumTimeoutSeconds = 600

    /// Clamps a member-chosen timeout into the allowed window.
    static func clampTimeout(_ seconds: Int) -> Int {
        min(max(seconds, minimumTimeoutSeconds), maximumTimeoutSeconds)
    }

    /// True when idle time has met or passed the timeout.
    static func shouldLock(idleSeconds: TimeInterval, timeoutSeconds: Int) -> Bool {
        idleSeconds >= TimeInterval(timeoutSeconds)
    }
}

/// PIN format rules. Stored as a salted hash, never as the PIN itself.
enum PINRules {
    /// Six digits, no more, no less — matches typical CU app PINs.
    static func isValid(_ pin: String) -> Bool {
        pin.count == 6 && pin.allSatisfy(\.isNumber)
    }
}
