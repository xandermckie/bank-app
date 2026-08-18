/// Transfer and session rule checks. These must fail if a money path ships without validation.
import XCTest
@testable import XCreditUnion

final class TransferValidationTests: XCTestCase {
    private func checking(_ available: Int) -> Account {
        Account(id: "a", name: "Checking", kind: .checking, shareId: "S:0009", maskedNumber: "••••1415", balanceCents: available, availableCents: available, sortIndex: 0)
    }

    private func loan() -> Account {
        Account(id: "l", name: "Auto", kind: .autoLoan, shareId: "L:0104", maskedNumber: "••••1", balanceCents: 100_000, availableCents: 100_000, sortIndex: 1)
    }

    func testRejectsZeroAndSameAccount() {
        let from = checking(10_000)
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: from, toExternal: nil, toMemberNumber: "", ownMemberNumber: "10004218", amount: Money(cents: 0))),
            .amountNotPositive
        )
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: from, toExternal: nil, toMemberNumber: "", ownMemberNumber: "10004218", amount: Money(cents: 100))),
            .sameAccount
        )
    }

    func testInsufficientFunds() {
        let from = checking(100)
        let to = Account(id: "b", name: "Sav", kind: .savings, shareId: "S:1", maskedNumber: "••••", balanceCents: 0, availableCents: 0, sortIndex: 1)
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: to, toExternal: nil, toMemberNumber: "", ownMemberNumber: "10004218", amount: Money(cents: 101))),
            .insufficientFunds
        )
    }

    func testLoanPaymentFromChecking() {
        let from = checking(50_000)
        XCTAssertNil(
            TransferValidator.validate(TransferRequest(from: from, toInternal: loan(), toExternal: nil, toMemberNumber: "", ownMemberNumber: "10004218", amount: Money(cents: 42500)))
        )
    }

    func testUnverifiedExternal() {
        let from = checking(50_000)
        let ext = ExternalAccount(id: "e", nickname: "Other", routingMasked: "••••", accountMasked: "••••", accountType: "checking", verified: false, demoMicroCents: [1, 2])
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: nil, toExternal: ext, toMemberNumber: "", ownMemberNumber: "10004218", amount: Money(cents: 100))),
            .externalUnverified
        )
    }

    func testMemberToMember() {
        let from = checking(50_000)
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: nil, toExternal: nil, toMemberNumber: "10004218", ownMemberNumber: "10004218", amount: Money(cents: 100))),
            .cannotPaySelf
        )
        XCTAssertEqual(
            TransferValidator.validate(TransferRequest(from: from, toInternal: nil, toExternal: nil, toMemberNumber: "12", ownMemberNumber: "10004218", amount: Money(cents: 100))),
            .memberNumberInvalid
        )
        XCTAssertNil(
            TransferValidator.validate(TransferRequest(from: from, toInternal: nil, toExternal: nil, toMemberNumber: "10009999", ownMemberNumber: "10004218", amount: Money(cents: 100)))
        )
    }

    func testDepositLimit() {
        XCTAssertNotNil(TransferValidator.validateDeposit(amount: Money(cents: 100), dailyUsedCents: 4_999_50, dailyLimitCents: 5_000_00))
        XCTAssertNil(TransferValidator.validateDeposit(amount: Money(cents: 50), dailyUsedCents: 0, dailyLimitCents: 5_000_00))
    }
}

final class PINHasherTests: XCTestCase {
    func testHashRoundTrip() {
        let salt = PINHasher.makeSalt()
        let stored = PINHasher.hash(pin: "123456", salt: salt)
        XCTAssertTrue(PINHasher.verify(pin: "123456", stored: stored))
        XCTAssertFalse(PINHasher.verify(pin: "000000", stored: stored))
        XCTAssertFalse(PINHasher.verify(pin: "123456", stored: Data([1, 2, 3])))
    }

    func testPINRules() {
        XCTAssertTrue(PINRules.isValid("123456"))
        XCTAssertFalse(PINRules.isValid("12345"))
        XCTAssertFalse(PINRules.isValid("12345a"))
    }
}

final class SessionRulesTests: XCTestCase {
    func testClampAndLock() {
        XCTAssertEqual(SessionRules.clampTimeout(10), 60)
        XCTAssertEqual(SessionRules.clampTimeout(9999), 600)
        XCTAssertEqual(SessionRules.clampTimeout(120), 120)
        XCTAssertTrue(SessionRules.shouldLock(idleSeconds: 120, timeoutSeconds: 120))
        XCTAssertFalse(SessionRules.shouldLock(idleSeconds: 119, timeoutSeconds: 120))
    }
}
