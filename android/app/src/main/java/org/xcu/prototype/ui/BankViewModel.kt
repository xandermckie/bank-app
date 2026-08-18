package org.xcu.prototype.ui

import android.app.Application
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import org.xcu.prototype.data.AppSnapshot
import org.xcu.prototype.data.BankStore
import org.xcu.prototype.data.DEMO_USER
import org.xcu.prototype.data.Member
import org.xcu.prototype.data.PinHasher
import org.xcu.prototype.data.PinRules
import org.xcu.prototype.data.SecurePrefs

enum class Phase { Login, Mfa, Pin, Bio, Lock, Ready }

enum class MainTab { Accounts, Transfer, Deposit, Menu }

class BankViewModel(application: Application) : AndroidViewModel(application) {
    val store = BankStore()
    private val prefs = SecurePrefs(application)

    var phase by mutableStateOf(Phase.Login)
        private set
    var tab by mutableStateOf(MainTab.Accounts)
    var member by mutableStateOf<Member?>(null)
        private set
    var error by mutableStateOf("")
        private set
    var busy by mutableStateOf(false)
        private set
    var mfaCode by mutableStateOf("")
        private set
    var mfaMasked by mutableStateOf("")
        private set
    var username by mutableStateOf(prefs.rememberedUsername() ?: DEMO_USER)
    var remember by mutableStateOf(true)
    var revision by mutableIntStateOf(0)
        private set

    val snapshot: AppSnapshot get() = store.state
    val hideBalances: Boolean get() = store.state.hideBalances
    val unread: Int get() = store.state.inbox.count { !it.read }
    val biometricEnabled: Boolean get() = prefs.biometricEnabled()

    fun refresh() {
        revision += 1
    }

    fun setTab(value: MainTab) {
        tab = value
    }

    fun signIn(password: String) {
        run {
            val (masked, code) = store.login(username, password)
            mfaCode = code
            mfaMasked = masked
            prefs.setRememberedUsername(if (remember) username else null)
            phase = Phase.Mfa
        }
    }

    fun verifyMfa(code: String) {
        run {
            member = store.verifyMfa(code)
            refresh()
            phase = when {
                prefs.pinHash() == null -> Phase.Pin
                !prefs.biometricEnabled() -> Phase.Bio
                else -> Phase.Ready
            }
        }
    }

    fun savePin(pin: String) {
        run {
            if (!PinRules.isValid(pin)) throw IllegalArgumentException("PIN must be 6 digits.")
            val salt = PinHasher.makeSalt()
            prefs.setPinHash(PinHasher.hash(pin, salt))
            phase = Phase.Bio
        }
    }

    fun skipPin() {
        phase = Phase.Bio
    }

    fun enableBio(on: Boolean) {
        prefs.setBiometricEnabled(on)
        phase = Phase.Ready
    }

    fun unlockPin(pin: String) {
        val stored = prefs.pinHash()
        if (stored != null && PinHasher.verify(pin, stored)) {
            error = ""
            phase = Phase.Ready
        } else {
            error = "That PIN does not match."
        }
    }

    fun onBiometricSuccess() {
        error = ""
        if (phase == Phase.Login || phase == Phase.Lock) {
            if (prefs.biometricEnabled()) phase = Phase.Ready
            else error = "Turn on biometrics during setup, or use your PIN."
        }
    }

    fun signOut() {
        member = null
        tab = MainTab.Accounts
        phase = Phase.Login
        error = ""
    }

    fun lock() {
        if (phase == Phase.Ready) phase = Phase.Lock
    }

    fun setError(message: String) {
        error = message
    }

    fun clearError() {
        error = ""
    }

    private fun run(work: () -> Unit) {
        busy = true
        error = ""
        try {
            work()
        } catch (err: IllegalArgumentException) {
            error = err.message ?: "Something went wrong."
        } finally {
            busy = false
            refresh()
        }
    }
}
