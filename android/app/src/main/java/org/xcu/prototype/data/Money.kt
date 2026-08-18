package org.xcu.prototype.data

import java.math.BigDecimal
import java.math.RoundingMode
import java.text.NumberFormat
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID

/** Integer-cent money. Floats round incorrectly on transfers. */
data class Money(val cents: Int) {
    val isPositive: Boolean get() = cents > 0

    fun formatted(): String {
        val format = NumberFormat.getCurrencyInstance(Locale.US)
        return format.format(cents / 100.0)
    }

    operator fun plus(other: Money): Money = Money(cents + other.cents)

    companion object {
        /** Parses member-typed dollars into cents. Null when empty or not a number. */
        fun parse(raw: String): Money? {
            val trimmed = raw.trim().replace("$", "").replace(",", "")
            if (trimmed.isEmpty()) return null
            return try {
                val cents = BigDecimal(trimmed)
                    .multiply(BigDecimal(100))
                    .setScale(0, RoundingMode.HALF_UP)
                    .intValueExact()
                Money(cents)
            } catch (_: NumberFormatException) {
                null
            } catch (_: ArithmeticException) {
                null
            }
        }
    }
}

fun formatMoney(cents: Int): String = Money(cents).formatted()

fun confirmation(): String {
    val token = UUID.randomUUID().toString().replace("-", "").take(10).uppercase(Locale.US)
    return "XCU$token"
}

fun nowStamp(): String =
    LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm"))

fun today(): String =
    LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd"))

const val DAILY_DEPOSIT_LIMIT_CENTS: Int = 500_000
