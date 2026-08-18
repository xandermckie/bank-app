package org.xcu.prototype

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.xcu.prototype.data.Account
import org.xcu.prototype.data.AccountKind
import org.xcu.prototype.data.ExternalAccount
import org.xcu.prototype.data.Money
import org.xcu.prototype.data.PinHasher
import org.xcu.prototype.data.PinRules
import org.xcu.prototype.data.SessionRules
import org.xcu.prototype.data.TransferRequest
import org.xcu.prototype.data.TransferValidationError
import org.xcu.prototype.data.TransferValidator

class TransferValidationTest {
    private fun checking(available: Int): Account = Account(
        id = "a",
        name = "Checking",
        kind = AccountKind.Checking,
        shareId = "S:0009",
        maskedNumber = "••••1415",
        balanceCents = available,
        availableCents = available,
    )

    private fun loan(): Account = Account(
        id = "l",
        name = "Auto",
        kind = AccountKind.AutoLoan,
        shareId = "L:0104",
        maskedNumber = "••••1",
        balanceCents = 100_000,
        availableCents = 100_000,
    )

    @Test
    fun rejectsZeroAndSameAccount() {
        val from = checking(10_000)
        assertEquals(
            TransferValidationError.AmountNotPositive,
            TransferValidator.validate(
                TransferRequest(from, from, null, "", "10004218", Money(0)),
            ),
        )
        assertEquals(
            TransferValidationError.SameAccount,
            TransferValidator.validate(
                TransferRequest(from, from, null, "", "10004218", Money(100)),
            ),
        )
    }

    @Test
    fun insufficientFunds() {
        val from = checking(100)
        val to = Account("b", "Sav", AccountKind.Savings, "S:1", "••••", 0, 0)
        assertEquals(
            TransferValidationError.InsufficientFunds,
            TransferValidator.validate(
                TransferRequest(from, to, null, "", "10004218", Money(101)),
            ),
        )
    }

    @Test
    fun loanPaymentFromChecking() {
        val from = checking(50_000)
        assertNull(
            TransferValidator.validate(
                TransferRequest(from, loan(), null, "", "10004218", Money(42_500)),
            ),
        )
    }

    @Test
    fun unverifiedExternal() {
        val from = checking(50_000)
        val ext = ExternalAccount("e", "Other", "••••", "••••", "checking", false, listOf(1, 2))
        assertEquals(
            TransferValidationError.ExternalUnverified,
            TransferValidator.validate(
                TransferRequest(from, null, ext, "", "10004218", Money(100)),
            ),
        )
    }

    @Test
    fun memberToMember() {
        val from = checking(50_000)
        assertEquals(
            TransferValidationError.CannotPaySelf,
            TransferValidator.validate(
                TransferRequest(from, null, null, "10004218", "10004218", Money(100)),
            ),
        )
        assertEquals(
            TransferValidationError.MemberNumberInvalid,
            TransferValidator.validate(
                TransferRequest(from, null, null, "12", "10004218", Money(100)),
            ),
        )
        assertNull(
            TransferValidator.validate(
                TransferRequest(from, null, null, "10009999", "10004218", Money(100)),
            ),
        )
    }

    @Test
    fun depositLimit() {
        assertNotNull(TransferValidator.validateDeposit(Money(100), 499_950, 500_000))
        assertNull(TransferValidator.validateDeposit(Money(50), 0, 500_000))
    }
}

class PinHasherTest {
    @Test
    fun hashRoundTrip() {
        val salt = PinHasher.makeSalt()
        val stored = PinHasher.hash(pin = "123456", salt = salt)
        assertTrue(PinHasher.verify(pin = "123456", stored = stored))
        assertFalse(PinHasher.verify(pin = "000000", stored = stored))
        assertFalse(PinHasher.verify(pin = "123456", stored = byteArrayOf(1, 2, 3)))
    }

    @Test
    fun pinRules() {
        assertTrue(PinRules.isValid("123456"))
        assertFalse(PinRules.isValid("12345"))
        assertFalse(PinRules.isValid("12345a"))
    }
}

class SessionRulesTest {
    @Test
    fun clampAndLock() {
        assertEquals(60, SessionRules.clampTimeout(10))
        assertEquals(600, SessionRules.clampTimeout(9999))
        assertEquals(120, SessionRules.clampTimeout(120))
        assertTrue(SessionRules.shouldLock(idleSeconds = 120, timeoutSeconds = 120))
        assertFalse(SessionRules.shouldLock(idleSeconds = 119, timeoutSeconds = 120))
    }
}
