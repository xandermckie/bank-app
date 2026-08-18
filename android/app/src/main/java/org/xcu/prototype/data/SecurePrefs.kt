package org.xcu.prototype.data

import android.content.Context
import android.content.SharedPreferences
import android.util.Base64
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKeys

/** PIN hash and remembered username. Never stores the raw PIN or password. */
class SecurePrefs(context: Context) {
    private val prefs: SharedPreferences = try {
        EncryptedSharedPreferences.create(
            "xcu_secure",
            MasterKeys.getOrCreate(MasterKeys.AES256_GCM_SPEC),
            context,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM,
        )
    } catch (_: Exception) {
        // Emulators without a working AndroidKeyStore still need a local demo.
        context.getSharedPreferences("xcu_secure_fallback", Context.MODE_PRIVATE)
    }

    fun rememberedUsername(): String? = prefs.getString(KEY_USER, null)

    fun setRememberedUsername(username: String?) {
        prefs.edit().putString(KEY_USER, username).apply()
    }

    fun pinHash(): ByteArray? {
        val encoded = prefs.getString(KEY_PIN, null) ?: return null
        return Base64.decode(encoded, Base64.NO_WRAP)
    }

    fun setPinHash(blob: ByteArray?) {
        val editor = prefs.edit()
        if (blob == null) editor.remove(KEY_PIN)
        else editor.putString(KEY_PIN, Base64.encodeToString(blob, Base64.NO_WRAP))
        editor.apply()
    }

    fun biometricEnabled(): Boolean = prefs.getBoolean(KEY_BIO, false)

    fun setBiometricEnabled(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_BIO, enabled).apply()
    }

    companion object {
        private const val KEY_USER = "remembered_username"
        private const val KEY_PIN = "pin_hash"
        private const val KEY_BIO = "biometric_enabled"
    }
}
