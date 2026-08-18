package org.xcu.prototype.ui

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.clickable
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
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.AddCircle
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CreditCard
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.Flight
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Phone
import androidx.compose.material.icons.filled.Place
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.ShowChart
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material.icons.filled.AccountBalanceWallet
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.xcu.prototype.data.RailStatus
import org.xcu.prototype.data.canSend
import org.xcu.prototype.data.formatMoney
import org.xcu.prototype.ui.theme.XcuThemeColors

private enum class MenuPage {
    Home, Profile, Share, Loan, Invest, Bills, Cards, Travel, Docs, Contact, Atm, Overdraft, Security, Alerts, Scheduled
}

private data class MenuItemSpec(
    val label: String,
    val page: MenuPage,
    val icon: ImageVector,
)

@Composable
fun MenuScreen(viewModel: BankViewModel, revision: Int) {
    @Suppress("UNUSED_VARIABLE")
    val tick = revision
    var page by remember { mutableStateOf(MenuPage.Home) }
    val open = remember {
        mutableStateMapOf(
            "ACCOUNTS" to true,
            "INVESTMENTS" to true,
            "TRANSFERS & PAYMENTS" to true,
            "BILL PAY" to true,
            "CARDS" to true,
            "DOCUMENTS" to true,
            "SERVICES" to true,
            "SECURITY" to true,
        )
    }
    var confirmSignOff by remember { mutableStateOf(false) }

    if (page != MenuPage.Home) {
        MenuFlow(viewModel, page) { page = MenuPage.Home }
        return
    }

    val name = viewModel.member?.username.orEmpty()
    val masked = if (name.length > 3) "*".repeat(name.length - 3) + name.takeLast(3) else "*****"
    val groups = listOf(
        "ACCOUNTS" to listOf(
            MenuItemSpec("Accounts Overview", MenuPage.Profile, Icons.Filled.AccountBalanceWallet),
            MenuItemSpec("Open New Share", MenuPage.Share, Icons.Filled.AddCircle),
        ),
        "INVESTMENTS" to listOf(MenuItemSpec("X Invest", MenuPage.Invest, Icons.Filled.ShowChart)),
        "TRANSFERS & PAYMENTS" to listOf(
            MenuItemSpec("Make a Transfer", MenuPage.Home, Icons.Filled.SwapHoriz),
            MenuItemSpec("Scheduled Transfers", MenuPage.Scheduled, Icons.Filled.CalendarMonth),
            MenuItemSpec("Pay a Loan / Apply", MenuPage.Loan, Icons.Filled.Description),
        ),
        "BILL PAY" to listOf(MenuItemSpec("Bill Pay", MenuPage.Bills, Icons.Filled.AccountBalance)),
        "CARDS" to listOf(
            MenuItemSpec("Card controls", MenuPage.Cards, Icons.Filled.CreditCard),
            MenuItemSpec("Travel notifications", MenuPage.Travel, Icons.Filled.Flight),
        ),
        "DOCUMENTS" to listOf(MenuItemSpec("eDocuments", MenuPage.Docs, Icons.Filled.Description)),
        "SERVICES" to listOf(
            MenuItemSpec("Contact X Credit Union", MenuPage.Contact, Icons.Filled.Phone),
            MenuItemSpec("ATM & branches", MenuPage.Atm, Icons.Filled.Place),
            MenuItemSpec("Overdraft", MenuPage.Overdraft, Icons.Filled.Warning),
        ),
        "SECURITY" to listOf(
            MenuItemSpec("Security settings", MenuPage.Security, Icons.Filled.Lock),
            MenuItemSpec("Alert preferences", MenuPage.Alerts, Icons.Filled.Notifications),
        ),
    )

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().height(56.dp).padding(horizontal = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconButton(
                onClick = { page = MenuPage.Security },
                modifier = Modifier.size(48.dp).semantics { contentDescription = "Settings" },
            ) {
                Icon(Icons.Filled.Settings, contentDescription = "Settings", tint = XcuThemeColors.navy)
            }
            Text("Menu", fontSize = 18.sp, modifier = Modifier.weight(1f), color = XcuThemeColors.foreground)
            Spacer(Modifier.size(48.dp))
        }
        DemoBanner(compact = true)
        Column(Modifier.verticalScroll(rememberScrollState())) {
            Row(
                Modifier.fillMaxWidth().padding(16.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(Modifier.weight(1f)) {
                    Text(masked, color = XcuThemeColors.foreground)
                    Text(viewModel.member?.fullName.orEmpty(), color = XcuThemeColors.muted)
                }
                TextButton(onClick = { confirmSignOff = true }) { Text("Sign off") }
            }
            groups.forEach { (title, items) ->
                val expanded = open[title] != false
                Row(
                    Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .clickable { open[title] = !expanded }
                        .padding(horizontal = 16.dp)
                        .semantics { contentDescription = "$title section" },
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(title, color = XcuThemeColors.muted, fontSize = 12.sp, modifier = Modifier.weight(1f))
                    Icon(
                        if (expanded) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore,
                        contentDescription = if (expanded) "Collapse" else "Expand",
                    )
                }
                if (expanded) {
                    items.forEach { item ->
                        Row(
                            Modifier
                                .fillMaxWidth()
                                .height(48.dp)
                                .clickable {
                                    if (item.label == "Make a Transfer") viewModel.setTab(MainTab.Transfer)
                                    else page = item.page
                                }
                                .padding(horizontal = 16.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Icon(item.icon, contentDescription = null, tint = XcuThemeColors.navy, modifier = Modifier.size(20.dp))
                            Spacer(Modifier.size(12.dp))
                            Text(item.label, color = XcuThemeColors.foreground)
                        }
                    }
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
    if (confirmSignOff) {
        AlertDialog(
            onDismissRequest = { confirmSignOff = false },
            title = { Text("Sign off?") },
            text = { Text("You will need biometrics, PIN, or your password to return.") },
            confirmButton = {
                TextButton(onClick = {
                    confirmSignOff = false
                    viewModel.signOut()
                }) { Text("Sign off") }
            },
            dismissButton = {
                TextButton(onClick = { confirmSignOff = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun MenuFlow(viewModel: BankViewModel, page: MenuPage, onBack: () -> Unit) {
    var msg by remember { mutableStateOf("") }
    var amount by remember { mutableStateOf("200") }
    var text by remember { mutableStateOf("") }
    var attest by remember { mutableStateOf(false) }
    val context = LocalContext.current
    val title = when (page) {
        MenuPage.Profile -> "Profile"
        MenuPage.Share -> "Open share"
        MenuPage.Loan -> "Loan apply"
        MenuPage.Invest -> "X Invest"
        MenuPage.Bills -> "Bill Pay"
        MenuPage.Cards -> "Cards"
        MenuPage.Travel -> "Travel"
        MenuPage.Docs -> "eDocuments"
        MenuPage.Contact -> "Contact"
        MenuPage.Atm -> "ATM & branches"
        MenuPage.Overdraft -> "Overdraft"
        MenuPage.Security -> "Security"
        MenuPage.Alerts -> "Alerts"
        MenuPage.Scheduled -> "Scheduled"
        MenuPage.Home -> "Menu"
    }

    Column(Modifier.fillMaxSize()) {
        NavBar(title, onBack = onBack)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            when (page) {
                MenuPage.Profile -> {
                    Text("Name: ${viewModel.member?.fullName}")
                    Text("Member number: ${viewModel.member?.memberNumber}")
                    Text("Mobile: ${viewModel.member?.phoneMasked}")
                    Text("Eligibility: ${viewModel.member?.eligibility}")
                }
                MenuPage.Share, MenuPage.Loan, MenuPage.Invest -> {
                    Text(
                        "Submitted for review (demo). No underwriting." +
                            if (page == MenuPage.Invest) " Investments are not NCUA insured and can lose principal." else "",
                        color = XcuThemeColors.muted,
                    )
                    if (page == MenuPage.Invest) {
                        Text("Suggested demo mix: 60% US stock ETF, 30% bond ETF, 10% cash. $200 minimum.")
                    }
                    FieldLabel("Amount or notes") {
                        XcuTextField(amount, { amount = it }, "Amount or notes")
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Checkbox(checked = attest, onCheckedChange = { attest = it })
                        Text("I understand this is a demo")
                    }
                    PrimaryButton(
                        title = "Submit for review (demo)",
                        enabled = attest,
                        onClick = {
                            msg = viewModel.store.apply(page.name.lowercase(), amount)
                            viewModel.refresh()
                        },
                    )
                }
                MenuPage.Bills -> BillBlock(viewModel)
                MenuPage.Cards -> {
                    viewModel.snapshot.cards.forEach { card ->
                        ScreenCard(Modifier.padding(bottom = 8.dp)) {
                            Text(card.name)
                            Text(
                                "•••• ${card.lastFour} · ${if (card.frozen) "Frozen" else "Active"}",
                                color = XcuThemeColors.muted,
                            )
                            TextButton(onClick = {
                                viewModel.store.freezeCard(card.id, !card.frozen)
                                viewModel.refresh()
                            }) { Text(if (card.frozen) "Unfreeze" else "Freeze") }
                            TextButton(onClick = {
                                viewModel.store.replaceCard(card.id)
                                viewModel.refresh()
                            }) { Text("Replace card") }
                        }
                    }
                }
                MenuPage.Travel -> {
                    FieldLabel("Destinations") {
                        XcuTextField(text, { text = it }, "Destinations")
                    }
                    PrimaryButton("Save travel notice", onClick = {
                        try {
                            msg = viewModel.store.travel(text, "2026-08-20", "2026-08-30")
                            viewModel.refresh()
                        } catch (err: IllegalArgumentException) {
                            msg = err.message ?: "Failed"
                        }
                    })
                }
                MenuPage.Docs -> {
                    viewModel.snapshot.documents.forEach { doc ->
                        ScreenCard(Modifier.padding(bottom = 8.dp)) {
                            Text(doc.title)
                            Text("${doc.category} · ${doc.postedOn}", color = XcuThemeColors.muted, fontSize = 13.sp)
                        }
                    }
                }
                MenuPage.Contact -> {
                    Text("Member service hours (demo): Mon–Fri 8:00 a.m.–6:00 p.m. CT")
                    PrimaryButton("Call (555) 010-0199", onClick = {
                        val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:5550100199"))
                        context.startActivity(intent)
                    })
                    FieldLabel("Subject") {
                        XcuTextField(text, { text = it }, "Subject")
                    }
                    PrimaryButton("Send message", onClick = {
                        try {
                            msg = viewModel.store.message(text.ifBlank { "Help" }, "Demo message")
                            viewModel.refresh()
                        } catch (err: IllegalArgumentException) {
                            msg = err.message ?: "Failed"
                        }
                    })
                }
                MenuPage.Atm -> {
                    ScreenCard(Modifier.padding(bottom = 8.dp)) { Text("HQ Branch · 100 Public Safety Way · Mon–Fri 9–5") }
                    ScreenCard(Modifier.padding(bottom = 8.dp)) { Text("North ATM · 800 Patrol Ave · 24 hours") }
                    ScreenCard { Text("Hospital kiosk ATM · 12 Mercy Plaza · 24 hours") }
                }
                MenuPage.Overdraft -> {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Checkbox(
                            checked = viewModel.snapshot.overdraftEnabled,
                            onCheckedChange = {
                                viewModel.store.setOverdraftEnabled(it)
                                viewModel.refresh()
                            },
                        )
                        Text("Courtesy pay / overdraft (demo)")
                    }
                }
                MenuPage.Security -> {
                    Text(
                        "PIN is a salted SHA-256 hash in EncryptedSharedPreferences. Biometrics use Android BiometricPrompt. This prototype does not call a real credit-union core.",
                        color = XcuThemeColors.muted,
                    )
                }
                MenuPage.Alerts -> {
                    Text(
                        "Login, low balance, transfer, deposit, bill, loan, document, and travel alerts are delivered to the in-app inbox in this demo.",
                        color = XcuThemeColors.muted,
                    )
                }
                MenuPage.Scheduled -> {
                    val scheduled = viewModel.snapshot.transfers.filter { it.status == RailStatus.Scheduled }
                    if (scheduled.isEmpty()) {
                        Text("No scheduled transfers. Schedule one from Transfer.", color = XcuThemeColors.muted)
                    } else {
                        scheduled.forEach { t ->
                            ScreenCard(Modifier.padding(bottom = 8.dp)) {
                                Text("${t.fromLabel} → ${t.toLabel} · ${formatMoney(t.amountCents)}")
                            }
                        }
                    }
                }
                MenuPage.Home -> Unit
            }
            SuccessText(if (msg.isNotBlank()) "Confirmation $msg" else "")
        }
    }
}

@Composable
private fun BillBlock(viewModel: BankViewModel) {
    val senders = viewModel.snapshot.accounts.filter { it.kind.canSend() }
    var payeeId by remember { mutableStateOf(viewModel.snapshot.payees.firstOrNull()?.id.orEmpty()) }
    var fromId by remember { mutableStateOf(senders.firstOrNull()?.id.orEmpty()) }
    var amount by remember { mutableStateOf("") }
    var name by remember { mutableStateOf("") }
    var msg by remember { mutableStateOf("") }

    viewModel.snapshot.payees.forEach { payee ->
        ScreenCard(Modifier.padding(bottom = 8.dp)) { Text(payee.name) }
    }
    FieldLabel("New payee") { XcuTextField(name, { name = it }, "New payee") }
    TextButton(onClick = {
        try {
            viewModel.store.addPayee(name)
            name = ""
            viewModel.refresh()
        } catch (err: IllegalArgumentException) {
            msg = err.message ?: "Failed"
        }
    }) { Text("Add payee") }
    XcuDropdown(
        label = "Payee",
        selected = viewModel.snapshot.payees.find { it.id == payeeId },
        options = viewModel.snapshot.payees,
        optionLabel = { it.name },
        onSelect = { payeeId = it.id },
    )
    XcuDropdown(
        label = "From",
        selected = senders.find { it.id == fromId },
        options = senders,
        optionLabel = { it.name },
        onSelect = { fromId = it.id },
    )
    FieldLabel("Amount") {
        XcuTextField(amount, { amount = it }, "Amount", KeyboardType.Decimal)
    }
    PrimaryButton("Pay bill", onClick = {
        try {
            val bill = viewModel.store.payBill(payeeId, fromId, amount, null)
            msg = bill.confirmation
            viewModel.refresh()
        } catch (err: IllegalArgumentException) {
            msg = err.message ?: "Failed"
        }
    })
    if (msg.isNotBlank()) SuccessText(msg)
    viewModel.snapshot.bills.forEach { bill ->
        ScreenCard(Modifier.padding(bottom = 8.dp)) {
            Text("${bill.payeeName} · ${formatMoney(bill.amountCents)} · ${bill.status}")
        }
    }
}
