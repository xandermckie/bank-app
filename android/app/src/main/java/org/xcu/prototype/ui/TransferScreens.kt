package org.xcu.prototype.ui

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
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
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.xcu.prototype.data.canSend
import org.xcu.prototype.data.formatMoney
import org.xcu.prototype.data.isLoan
import org.xcu.prototype.ui.theme.XcuThemeColors

private enum class Rail { Internal, Loan, External, Member }

@Composable
fun TransferScreen(viewModel: BankViewModel, revision: Int) {
    @Suppress("UNUSED_VARIABLE")
    val tick = revision
    val senders = viewModel.snapshot.accounts.filter { it.kind.canSend() }
    var fromId by remember { mutableStateOf(senders.firstOrNull()?.id.orEmpty()) }
    var rail by remember { mutableStateOf(Rail.Internal) }
    var toId by remember { mutableStateOf("") }
    var externalId by remember { mutableStateOf(viewModel.snapshot.externals.firstOrNull()?.id.orEmpty()) }
    var memberNumber by remember { mutableStateOf("") }
    var amount by remember { mutableStateOf("") }
    var memo by remember { mutableStateOf("") }
    var sendNow by remember { mutableStateOf(true) }
    var schedule by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    var review by remember { mutableStateOf(false) }
    var conf by remember { mutableStateOf("") }
    var activity by remember { mutableStateOf(false) }
    var manageExt by remember { mutableStateOf(false) }

    val internals = viewModel.snapshot.accounts.filter { it.id != fromId && !it.kind.isLoan() }
    val loans = viewModel.snapshot.accounts.filter { it.kind.isLoan() }

    if (activity) {
        Column(Modifier.fillMaxSize()) {
            NavBar("Transfer activity", onBack = { activity = false })
            Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
                viewModel.snapshot.transfers.forEach { t ->
                    ScreenCard(Modifier.padding(bottom = 8.dp)) {
                        Text("${t.fromLabel} → ${t.toLabel}")
                        MonoText(formatMoney(t.amountCents))
                        Text("${t.status} · ${t.confirmation}", color = XcuThemeColors.muted, fontSize = 13.sp)
                    }
                }
            }
        }
        return
    }
    if (manageExt) {
        ExternalForm(viewModel, onBack = { manageExt = false })
        return
    }
    if (conf.isNotBlank()) {
        Column(Modifier.fillMaxSize().padding(16.dp)) {
            Text("Transfer submitted", fontSize = 24.sp)
            Text("This is a demo. No real funds moved.", color = XcuThemeColors.muted)
            MonoText("Confirmation $conf")
            Spacer(Modifier.height(16.dp))
            PrimaryButton("Done", onClick = {
                conf = ""
                amount = ""
            })
        }
        return
    }

    Column(Modifier.fillMaxSize()) {
        NavBar("Transfer", trailing = {
            TextButton(onClick = { activity = true }) { Text("Activity") }
        })
        DemoBanner(compact = true)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            XcuDropdown(
                label = "From",
                selected = senders.find { it.id == fromId },
                options = senders,
                optionLabel = { "${it.name} · ${formatMoney(it.availableCents)}" },
                onSelect = { fromId = it.id },
            )
            XcuDropdown(
                label = "Destination type",
                selected = rail,
                options = Rail.entries,
                optionLabel = {
                    when (it) {
                        Rail.Internal -> "X CU account"
                        Rail.Loan -> "Pay a loan"
                        Rail.External -> "External bank (ACH)"
                        Rail.Member -> "Member-to-member"
                    }
                },
                onSelect = { rail = it },
            )
            if (rail == Rail.Internal || rail == Rail.Loan) {
                val options = if (rail == Rail.Loan) loans else internals
                XcuDropdown(
                    label = "To",
                    selected = options.find { it.id == toId },
                    options = options,
                    optionLabel = { "${it.name} · ${it.shareId}" },
                    onSelect = { toId = it.id },
                    placeholder = "Select",
                )
            }
            if (rail == Rail.External) {
                XcuDropdown(
                    label = "External",
                    selected = viewModel.snapshot.externals.find { it.id == externalId },
                    options = viewModel.snapshot.externals,
                    optionLabel = { "${it.nickname}${if (it.verified) "" else " (unverified)"}" },
                    onSelect = { externalId = it.id },
                )
                TextButton(onClick = { manageExt = true }) { Text("Manage external accounts") }
            }
            if (rail == Rail.Member) {
                FieldLabel("Member number") {
                    XcuTextField(
                        value = memberNumber,
                        onValueChange = { memberNumber = it.filter { ch -> ch.isDigit() }.take(8) },
                        contentDescription = "Member number",
                        keyboardType = KeyboardType.Number,
                    )
                }
            }
            FieldLabel("Amount") {
                XcuTextField(
                    value = amount,
                    onValueChange = { amount = it },
                    contentDescription = "Amount in dollars",
                    keyboardType = KeyboardType.Decimal,
                )
            }
            FieldLabel("Memo (optional)") {
                XcuTextField(value = memo, onValueChange = { memo = it }, contentDescription = "Memo")
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(checked = sendNow, onCheckedChange = { sendNow = it })
                Text("Send now")
            }
            if (!sendNow) {
                FieldLabel("Send on (YYYY-MM-DD)") {
                    XcuTextField(
                        value = schedule,
                        onValueChange = { schedule = it },
                        contentDescription = "Send on date",
                    )
                }
            }
            ErrorText(error)
            PrimaryButton("Review", onClick = {
                error = ""
                review = true
            })
        }
    }
    if (review) {
        AlertDialog(
            onDismissRequest = { review = false },
            title = { Text("Review") },
            text = {
                Column {
                    Text("From ${senders.find { it.id == fromId }?.name}")
                    Text("Amount $amount")
                    Text(
                        "Confirm this demo transfer. No real ACH.",
                        color = XcuThemeColors.muted,
                    )
                }
            },
            confirmButton = {
                PrimaryButton("Confirm transfer", onClick = {
                    try {
                        val rec = viewModel.store.transfer(
                            fromId = fromId,
                            toAccountId = if (rail == Rail.Internal || rail == Rail.Loan) toId.ifBlank { null } else null,
                            toExternalId = if (rail == Rail.External) externalId.ifBlank { null } else null,
                            toMemberNumber = if (rail == Rail.Member) memberNumber else null,
                            amountText = amount,
                            memo = memo,
                            scheduledOn = if (sendNow) null else schedule.ifBlank { null },
                        )
                        review = false
                        conf = rec.confirmation
                        viewModel.refresh()
                    } catch (err: IllegalArgumentException) {
                        review = false
                        error = err.message ?: "Transfer failed"
                    }
                })
            },
            dismissButton = {
                TextButton(onClick = { review = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun ExternalForm(viewModel: BankViewModel, onBack: () -> Unit) {
    var nickname by remember { mutableStateOf("") }
    var routing by remember { mutableStateOf("") }
    var number by remember { mutableStateOf("") }
    var pendingId by remember { mutableStateOf("") }
    var m1 by remember { mutableStateOf("") }
    var m2 by remember { mutableStateOf("") }
    var msg by remember { mutableStateOf("") }
    val pending = viewModel.snapshot.externals.find { it.id == pendingId }

    Column(Modifier.fillMaxSize()) {
        NavBar("External accounts", onBack = onBack)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            viewModel.snapshot.externals.forEach { ext ->
                ScreenCard(Modifier.padding(bottom = 8.dp)) {
                    Text("${ext.nickname} · ${if (ext.verified) "Verified" else "Needs verification"}")
                }
            }
            FieldLabel("Nickname") {
                XcuTextField(nickname, { nickname = it }, "Nickname")
            }
            FieldLabel("Routing number") {
                XcuTextField(routing, { routing = it.filter { ch -> ch.isDigit() }.take(9) }, "Routing number", KeyboardType.Number)
            }
            FieldLabel("Account number") {
                XcuTextField(number, { number = it }, "Account number")
            }
            PrimaryButton("Add and send micro-deposits", onClick = {
                try {
                    val ext = viewModel.store.addExternal(nickname, routing, number, "checking")
                    pendingId = ext.id
                    val micros = ext.demoMicroCents?.joinToString(" and ") { formatMoney(it) }
                    msg = "Demo micro-deposits: $micros"
                    viewModel.refresh()
                } catch (err: IllegalArgumentException) {
                    msg = err.message ?: "Failed"
                }
            })
            if (pending != null && !pending.verified) {
                Text(msg, color = XcuThemeColors.muted)
                FieldLabel("First amount") { XcuTextField(m1, { m1 = it }, "First amount", KeyboardType.Decimal) }
                FieldLabel("Second amount") { XcuTextField(m2, { m2 = it }, "Second amount", KeyboardType.Decimal) }
                PrimaryButton("Verify", onClick = {
                    try {
                        viewModel.store.verifyExternal(pending.id, m1, m2)
                        msg = "Account verified."
                        viewModel.refresh()
                    } catch (err: IllegalArgumentException) {
                        msg = err.message ?: "Failed"
                    }
                })
            } else {
                Text(msg, color = XcuThemeColors.muted)
            }
        }
    }
}
