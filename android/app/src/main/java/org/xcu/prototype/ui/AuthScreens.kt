package org.xcu.prototype.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Fingerprint
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.fragment.app.FragmentActivity
import org.xcu.prototype.data.DEMO_PASS
import org.xcu.prototype.data.DEMO_USER
import org.xcu.prototype.ui.theme.XcuThemeColors

@Composable
fun LoginScreen(viewModel: BankViewModel) {
    val colors = XcuThemeColors
    val activity = LocalContext.current as FragmentActivity
    var password by remember { mutableStateOf("") }
    var showPassword by remember { mutableStateOf(false) }
    var info by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(colors.background)
            .verticalScroll(rememberScrollState()),
    ) {
        Box {
            HeroHeader()
            IconButton(
                onClick = { info = true },
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .padding(8.dp)
                    .size(48.dp)
                    .semantics { contentDescription = "Demo information" },
            ) {
                Icon(Icons.Filled.Info, contentDescription = "Demo information", tint = colors.onPrimary)
            }
        }
        Column(Modifier.padding(16.dp)) {
            DemoBanner(compact = true)
            Spacer(Modifier.height(12.dp))
            FieldLabel("Username") {
                XcuTextField(
                    value = viewModel.username,
                    onValueChange = { viewModel.username = it },
                    contentDescription = "Username",
                    trailing = {
                        IconButton(
                            onClick = { viewModel.username = DEMO_USER },
                            modifier = Modifier.semantics { contentDescription = "Use saved demo username" },
                        ) {
                            Icon(Icons.Filled.Person, contentDescription = "Use saved demo username")
                        }
                    },
                )
            }
            FieldLabel("Password") {
                XcuTextField(
                    value = password,
                    onValueChange = { password = it },
                    contentDescription = "Password",
                    keyboardType = KeyboardType.Password,
                    visualTransformation = if (showPassword) VisualTransformation.None else PasswordVisualTransformation(),
                    trailing = {
                        IconButton(
                            onClick = { showPassword = !showPassword },
                            modifier = Modifier.semantics {
                                contentDescription = if (showPassword) "Hide password" else "Show password"
                            },
                        ) {
                            Icon(
                                if (showPassword) Icons.Filled.VisibilityOff else Icons.Filled.Visibility,
                                contentDescription = if (showPassword) "Hide password" else "Show password",
                            )
                        }
                    },
                )
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(checked = viewModel.remember, onCheckedChange = { viewModel.remember = it })
                Text("Remember username on this device", color = colors.foreground)
            }
            ErrorText(viewModel.error)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.weight(1f)) {
                    PrimaryButton(
                        title = "Sign in",
                        onClick = { viewModel.signIn(password) },
                        enabled = viewModel.username.isNotBlank() && password.isNotBlank(),
                        busy = viewModel.busy,
                    )
                }
                IconButton(
                    onClick = {
                        if (canUseBiometrics(activity) && viewModel.biometricEnabled) {
                            promptBiometric(activity, onSuccess = { viewModel.onBiometricSuccess() }, onError = viewModel::setError)
                        } else {
                            viewModel.onBiometricSuccess()
                        }
                    },
                    modifier = Modifier
                        .size(52.dp)
                        .semantics { contentDescription = "Sign in with biometrics" },
                ) {
                    Icon(Icons.Filled.Fingerprint, contentDescription = "Sign in with biometrics", tint = colors.navy)
                }
            }
            GhostButton("Forgot username/password?") {
                viewModel.setError("If this username exists, a reset SMS was sent. Demo code for $DEMO_USER: 123456")
            }
            Text(
                "Don't have an account? Enrollment is a demo form only — use $DEMO_USER.",
                color = colors.muted,
                fontSize = 13.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
            )
            Text(
                "Demo routing number: 000000000\nPrototype — not a real credit union. Not NCUA insured.",
                color = colors.muted,
                fontSize = 13.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
            )
        }
    }
    if (info) {
        AlertDialog(
            onDismissRequest = { info = false },
            title = { Text("Pitch demo login") },
            text = {
                Text("Username: $DEMO_USER\nPassword: $DEMO_PASS\n\nAfter password, a 6-digit SMS code appears on the next screen. Do not use real credentials.")
            },
            confirmButton = {
                PrimaryButton(title = "Close", onClick = { info = false })
            },
        )
    }
}

@Composable
fun MfaScreen(viewModel: BankViewModel) {
    var code by remember { mutableStateOf("") }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
    ) {
        DemoBanner()
        Spacer(Modifier.height(16.dp))
        Text("Verify it's you", fontSize = 24.sp, color = XcuThemeColors.foreground)
        Text("Enter the 6-digit code we texted to ${viewModel.mfaMasked}.", color = XcuThemeColors.muted)
        Spacer(Modifier.height(12.dp))
        ScreenCard {
            MonoText("Demo SMS code: ${viewModel.mfaCode}")
        }
        Spacer(Modifier.height(12.dp))
        FieldLabel("One-time code") {
            XcuTextField(
                value = code,
                onValueChange = { code = it.filter { ch -> ch.isDigit() }.take(6) },
                contentDescription = "One-time code",
                keyboardType = KeyboardType.Number,
            )
        }
        ErrorText(viewModel.error)
        PrimaryButton(
            title = "Verify",
            onClick = { viewModel.verifyMfa(code) },
            enabled = code.length == 6,
            busy = viewModel.busy,
        )
        GhostButton("Back to sign in", onClick = viewModel::signOut)
    }
}

@Composable
fun PinSetupScreen(viewModel: BankViewModel) {
    var pin by remember { mutableStateOf("") }
    var confirm by remember { mutableStateOf("") }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
    ) {
        DemoBanner()
        Spacer(Modifier.height(16.dp))
        Text("App PIN", fontSize = 24.sp, color = XcuThemeColors.foreground)
        Text(
            "Create a 6-digit PIN. It is stored as a salted hash in EncryptedSharedPreferences — never as the PIN itself.",
            color = XcuThemeColors.muted,
        )
        Spacer(Modifier.height(12.dp))
        FieldLabel("PIN") {
            XcuTextField(
                value = pin,
                onValueChange = { pin = it.filter { ch -> ch.isDigit() }.take(6) },
                contentDescription = "PIN",
                keyboardType = KeyboardType.NumberPassword,
                visualTransformation = PasswordVisualTransformation(),
            )
        }
        FieldLabel("Confirm PIN") {
            XcuTextField(
                value = confirm,
                onValueChange = { confirm = it.filter { ch -> ch.isDigit() }.take(6) },
                contentDescription = "Confirm PIN",
                keyboardType = KeyboardType.NumberPassword,
                visualTransformation = PasswordVisualTransformation(),
            )
        }
        ErrorText(viewModel.error)
        PrimaryButton(
            title = "Save PIN",
            onClick = { viewModel.savePin(pin) },
            enabled = pin.length == 6 && pin == confirm,
        )
        GhostButton("Skip for now", onClick = viewModel::skipPin)
    }
}

@Composable
fun BioSetupScreen(viewModel: BankViewModel) {
    val activity = LocalContext.current as FragmentActivity
    val available = canUseBiometrics(activity)
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
    ) {
        DemoBanner()
        Spacer(Modifier.height(16.dp))
        Text("Quick unlock", fontSize = 24.sp, color = XcuThemeColors.foreground)
        Text(
            if (available) {
                "Use fingerprint or face unlock on this device. On the emulator, enroll a fingerprint in Extended controls."
            } else {
                "No biometric hardware is enrolled. You can skip and unlock with PIN, or enroll a fingerprint in the emulator Extended controls."
            },
            color = XcuThemeColors.muted,
        )
        Spacer(Modifier.height(16.dp))
        PrimaryButton(
            title = "Enable biometrics",
            onClick = {
                if (!available) {
                    viewModel.setError("Enroll a fingerprint or face first, then try again.")
                    return@PrimaryButton
                }
                promptBiometric(
                    activity,
                    onSuccess = { viewModel.enableBio(true) },
                    onError = viewModel::setError,
                )
            },
        )
        ErrorText(viewModel.error)
        GhostButton("Not now") { viewModel.enableBio(false) }
    }
}

@Composable
fun LockScreen(viewModel: BankViewModel) {
    val activity = LocalContext.current as FragmentActivity
    var pin by remember { mutableStateOf("") }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Spacer(Modifier.height(24.dp))
        XMark(darkOnLight = true)
        Spacer(Modifier.height(12.dp))
        Text("Session locked", fontSize = 24.sp, color = XcuThemeColors.foreground)
        Spacer(Modifier.height(12.dp))
        DemoBanner()
        Spacer(Modifier.height(16.dp))
        PrimaryButton(
            title = "Unlock with biometrics",
            onClick = {
                if (canUseBiometrics(activity) && viewModel.biometricEnabled) {
                    promptBiometric(activity, onSuccess = { viewModel.onBiometricSuccess() }, onError = viewModel::setError)
                } else {
                    viewModel.onBiometricSuccess()
                }
            },
        )
        Spacer(Modifier.height(12.dp))
        FieldLabel("PIN") {
            XcuTextField(
                value = pin,
                onValueChange = { pin = it.filter { ch -> ch.isDigit() }.take(6) },
                contentDescription = "PIN",
                keyboardType = KeyboardType.NumberPassword,
                visualTransformation = PasswordVisualTransformation(),
            )
        }
        ErrorText(viewModel.error)
        PrimaryButton(
            title = "Unlock with PIN",
            onClick = { viewModel.unlockPin(pin) },
            enabled = pin.length == 6,
        )
        GhostButton("Sign off", onClick = viewModel::signOut)
    }
}
