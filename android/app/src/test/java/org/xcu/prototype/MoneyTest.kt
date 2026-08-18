package org.xcu.prototype

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.xcu.prototype.data.Money

class MoneyTest {
    @Test
    fun parseDollarsAndCents() {
        assertEquals(5000, Money.parse("50")?.cents)
        assertEquals(5050, Money.parse("50.5")?.cents)
        assertEquals(120_519, Money.parse("1,205.19")?.cents)
        assertEquals(2694, Money.parse("$26.94")?.cents)
        assertNull(Money.parse(""))
        assertNull(Money.parse("abc"))
    }

    @Test
    fun positiveAndFormat() {
        assertFalse(Money(0).isPositive)
        assertTrue(Money(1).isPositive)
        assertEquals("$2,847.62", Money(284_762).formatted())
    }

    @Test
    fun addition() {
        assertEquals(150, (Money(100) + Money(50)).cents)
    }
}
