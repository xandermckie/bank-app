package org.xcu.prototype.data

import java.security.MessageDigest
import java.security.SecureRandom

/**
 * Salted PIN hashing.
 * Why hash: a stolen prefs dump of a 6-digit PIN in plaintext is enough to unlock the app.
 */
object PinHasher {
    fun makeSalt(): ByteArray {
        val bytes = ByteArray(16)
        SecureRandom().nextBytes(bytes)
        return bytes
    }

    /** Returns salt (16 bytes) + SHA-256(salt || utf8(pin)). */
    fun hash(pin: String, salt: ByteArray): ByteArray {
        val digest = MessageDigest.getInstance("SHA-256")
        digest.update(salt)
        digest.update(pin.toByteArray(Charsets.UTF_8))
        return salt + digest.digest()
    }

    fun verify(pin: String, stored: ByteArray): Boolean {
        if (stored.size != 48) return false
        val salt = stored.copyOfRange(0, 16)
        val expected = hash(pin, salt)
        return secureEqual(expected, stored)
    }

    /** Avoids early-exit compare that could leak PIN timing. */
    private fun secureEqual(a: ByteArray, b: ByteArray): Boolean {
        if (a.size != b.size) return false
        var result = 0
        for (i in a.indices) {
            result = result or (a[i].toInt() xor b[i].toInt())
        }
        return result == 0
    }
}
