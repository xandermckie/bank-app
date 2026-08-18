/// Money parsing and formatting checks. Fails if cents math regresses.
import XCTest
@testable import XCreditUnion

final class MoneyTests: XCTestCase {
    func testParseDollarsAndCents() {
        XCTAssertEqual(Money.parse("50")?.cents, 5000)
        XCTAssertEqual(Money.parse("50.5")?.cents, 5050)
        XCTAssertEqual(Money.parse("1,205.19")?.cents, 120_519)
        XCTAssertEqual(Money.parse("$26.94")?.cents, 2694)
        XCTAssertNil(Money.parse(""))
        XCTAssertNil(Money.parse("abc"))
    }

    func testPositiveAndFormat() {
        XCTAssertFalse(Money(cents: 0).isPositive)
        XCTAssertTrue(Money(cents: 1).isPositive)
        XCTAssertEqual(Money(cents: 284_762).formatted(), "$2,847.62")
    }

    func testAddition() {
        XCTAssertEqual((Money(cents: 100) + Money(cents: 50)).cents, 150)
    }
}
