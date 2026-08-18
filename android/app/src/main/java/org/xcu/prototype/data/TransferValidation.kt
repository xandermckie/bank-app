package org.xcu.prototype.data

/** Why a transfer cannot be submitted. Messages are member-facing. */
enum class TransferValidationError(val message: String) {
    AmountNotPositive("Enter an amount greater than \$0.00."),
    SameAccount("Choose two different accounts."),
    InsufficientFunds("Available balance is too low for this amount."),
    SourceCannotSend("This account cannot send transfers."),
    ExternalUnverified("Verify the external account with micro-deposits first."),
    MissingDestination("Choose where the money should go."),
    MemberNumberInvalid("Member number must be 8 digits."),
    CannotPaySelf("You cannot send a member-to-member transfer to your own number."),
}

data class TransferRequest(
    val from: Account?,
    val toInternal: Account?,
    val toExternal: ExternalAccount?,
    val toMemberNumber: String,
    val ownMemberNumber: String,
    val amount: Money?,
)

/** Pure functions for transfer rails. No networking. */
object TransferValidator {
    fun validate(request: TransferRequest): TransferValidationError? {
        val amount = request.amount
        if (amount == null || !amount.isPositive) return TransferValidationError.AmountNotPositive
        val from = request.from ?: return TransferValidationError.MissingDestination
        if (!from.kind.canSend()) return TransferValidationError.SourceCannotSend
        if (amount.cents > from.availableCents) return TransferValidationError.InsufficientFunds

        request.toInternal?.let { to ->
            if (to.id == from.id) return TransferValidationError.SameAccount
            return null
        }

        request.toExternal?.let { external ->
            if (!external.verified) return TransferValidationError.ExternalUnverified
            return null
        }

        val member = request.toMemberNumber.trim()
        if (member.isNotEmpty()) {
            val digits = member.filter { it.isDigit() }
            if (digits.length != 8) return TransferValidationError.MemberNumberInvalid
            if (digits == request.ownMemberNumber) return TransferValidationError.CannotPaySelf
            return null
        }

        return TransferValidationError.MissingDestination
    }

    fun validateDeposit(amount: Money?, dailyUsedCents: Int, dailyLimitCents: Int): String? {
        if (amount == null || !amount.isPositive) return "Enter the check amount."
        if (amount.cents + dailyUsedCents > dailyLimitCents) {
            return "This check would exceed the demo daily deposit limit of ${Money(dailyLimitCents).formatted()}."
        }
        return null
    }
}

/** Session idle lock rules. Default 2 minutes per the pitch spec. */
object SessionRules {
    const val DEFAULT_TIMEOUT_SECONDS: Int = 120
    const val MINIMUM_TIMEOUT_SECONDS: Int = 60
    const val MAXIMUM_TIMEOUT_SECONDS: Int = 600

    fun clampTimeout(seconds: Int): Int =
        seconds.coerceIn(MINIMUM_TIMEOUT_SECONDS, MAXIMUM_TIMEOUT_SECONDS)

    fun shouldLock(idleSeconds: Long, timeoutSeconds: Int): Boolean =
        idleSeconds >= timeoutSeconds
}

/** PIN format rules. Stored as a salted hash, never as the PIN itself. */
object PinRules {
    fun isValid(pin: String): Boolean = pin.length == 6 && pin.all { it.isDigit() }
}
