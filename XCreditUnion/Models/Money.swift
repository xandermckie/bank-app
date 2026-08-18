/// X Credit Union — integer-cent money helpers.
/// Floating-point dollars cause rounding bugs in transfers; cents are the source of truth.
import Foundation

/// An amount stored as signed integer cents (USD for this prototype).
struct Money: Hashable, Codable, Sendable {
    /// Signed amount in cents. Negative means a debit from the member’s perspective.
    let cents: Int

    /// Creates a money value from whole cents.
    init(cents: Int) {
        self.cents = cents
    }

    /// Parses a member-typed dollar string such as `50`, `50.5`, or `1,205.19`.
    /// Returns nil when the text is empty or not a valid amount.
    static func parse(_ raw: String) -> Money? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
        guard !trimmed.isEmpty else { return nil }
        guard let value = Decimal(string: trimmed, locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        let centsDecimal = value * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, centsDecimal, 0, .plain)
        let cents = NSDecimalNumber(decimal: rounded).intValue
        return Money(cents: cents)
    }

    /// True when the amount is strictly greater than zero.
    var isPositive: Bool { cents > 0 }

    /// Formats with a currency symbol and two decimal places, using tabular-friendly grouping.
    func formatted() -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.locale = Locale(identifier: "en_US")
        let dollars = NSDecimalNumber(value: cents).dividing(by: 100)
        return formatter.string(from: dollars) ?? "$0.00"
    }
}

extension Money {
    static func + (lhs: Money, rhs: Money) -> Money {
        Money(cents: lhs.cents + rhs.cents)
    }

    static func - (lhs: Money, rhs: Money) -> Money {
        Money(cents: lhs.cents - rhs.cents)
    }
}
