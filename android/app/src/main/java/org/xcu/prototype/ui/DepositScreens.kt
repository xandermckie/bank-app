package org.xcu.prototype.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.xcu.prototype.data.DAILY_DEPOSIT_LIMIT_CENTS
import org.xcu.prototype.data.allowsDeposit
import org.xcu.prototype.data.formatMoney
import org.xcu.prototype.ui.theme.XcuThemeColors

@Composable
fun DepositScreen(viewModel: BankViewModel, revision: Int) {
    @Suppress("UNUSED_VARIABLE")
    val tick = revision
    val accounts = viewModel.snapshot.accounts.filter { it.kind.allowsDeposit() }
    var accountId by remember { mutableStateOf(accounts.firstOrNull()?.id.orEmpty()) }
    var amount by remember { mutableStateOf("") }
    var endorsed by remember { mutableStateOf(false) }
    var front by remember { mutableStateOf(false) }
    var back by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf("") }
    var conf by remember { mutableStateOf("") }
    var rejected by remember { mutableStateOf("") }
    var history by remember { mutableStateOf(false) }
    val used = viewModel.store.dailyDepositUsed()

    val pickFront = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) front = true
    }
    val pickBack = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) back = true
    }

    if (history) {
        Column(Modifier.fillMaxSize()) {
            NavBar("Deposit history", onBack = { history = false })
            Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
                viewModel.snapshot.deposits.forEach { d ->
                    ScreenCard(Modifier.padding(bottom = 8.dp)) {
                        Text("${d.accountName} · ${formatMoney(d.amountCents)}")
                        Text("${d.status} · ${d.confirmation}", color = XcuThemeColors.muted, fontSize = 13.sp)
                        d.rejectionReason?.let { ErrorText(it) }
                    }
                }
            }
        }
        return
    }
    if (conf.isNotBlank()) {
        Column(Modifier.fillMaxSize().padding(16.dp)) {
            Text(if (rejected.isNotBlank()) "Deposit rejected" else "Check submitted", fontSize = 24.sp)
            Text(
                rejected.ifBlank {
                    "Funds availability in this demo: up to $200.00 immediately; remainder next business day. Not a real Reg CC disclosure."
                },
                color = XcuThemeColors.muted,
            )
            MonoText("Confirmation $conf")
            Spacer(Modifier.height(16.dp))
            PrimaryButton("Done", onClick = {
                conf = ""
                amount = ""
                front = false
                back = false
                endorsed = false
                rejected = ""
            })
        }
        return
    }

    Column(Modifier.fillMaxSize()) {
        NavBar("Deposit", trailing = {
            TextButton(onClick = { history = true }) { Text("History") }
        })
        DemoBanner(compact = true)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            XcuDropdown(
                label = "Deposit to",
                selected = accounts.find { it.id == accountId },
                options = accounts,
                optionLabel = { "${it.name} · ${it.shareId}" },
                onSelect = { accountId = it.id },
            )
            FieldLabel("Amount") {
                XcuTextField(
                    value = amount,
                    onValueChange = { amount = it },
                    contentDescription = "Amount in dollars",
                    keyboardType = KeyboardType.Decimal,
                )
            }
            Text(
                "Endorse the back: your signature and “For mobile deposit only to X Credit Union”.",
                color = XcuThemeColors.muted,
                fontSize = 13.sp,
            )
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(
                    checked = endorsed,
                    onCheckedChange = { endorsed = it },
                    modifier = Modifier.semantics { contentDescription = "I endorsed the check" },
                )
                Text("I endorsed the check")
            }
            PrimaryButton(
                title = if (front) "Front captured — retake" else "Capture front of check",
                onClick = { pickFront.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
            )
            Spacer(Modifier.height(8.dp))
            PrimaryButton(
                title = if (back) "Back captured — retake" else "Capture back of check",
                onClick = { pickBack.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
            )
            Spacer(Modifier.height(12.dp))
            ScreenCard {
                Text("Demo limits")
                Text(
                    "Daily limit ${formatMoney(DAILY_DEPOSIT_LIMIT_CENTS)}. Used today ${formatMoney(used)}.",
                    color = XcuThemeColors.muted,
                    fontSize = 13.sp,
                )
            }
            ErrorText(error)
            PrimaryButton(
                title = "Submit check",
                enabled = endorsed,
                onClick = {
                    try {
                        val row = viewModel.store.deposit(accountId, amount, front, back, endorsed)
                        conf = row.confirmation
                        rejected = row.rejectionReason.orEmpty()
                        viewModel.refresh()
                        error = ""
                    } catch (err: IllegalArgumentException) {
                        error = err.message ?: "Deposit failed"
                    }
                },
            )
        }
    }
}
