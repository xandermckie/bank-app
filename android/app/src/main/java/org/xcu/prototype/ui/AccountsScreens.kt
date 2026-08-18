package org.xcu.prototype.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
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
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Tune
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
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
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.xcu.prototype.data.Account
import org.xcu.prototype.data.AccountGroup
import org.xcu.prototype.data.formatMoney
import org.xcu.prototype.data.group
import org.xcu.prototype.data.isLoan
import org.xcu.prototype.ui.theme.XcuThemeColors

@Composable
fun AccountsScreen(viewModel: BankViewModel, revision: Int) {
    var detail by remember { mutableStateOf<Account?>(null) }
    var inbox by remember { mutableStateOf(false) }
    val open = remember {
        mutableStateMapOf(
            AccountGroup.CheckingShares to true,
            AccountGroup.SavingsCds to true,
            AccountGroup.Loans to true,
            AccountGroup.Investing to true,
        )
    }
    @Suppress("UNUSED_VARIABLE")
    val tick = revision

    if (inbox) {
        InboxScreen(viewModel) { inbox = false }
        return
    }
    val selected = detail
    if (selected != null) {
        val live = viewModel.snapshot.accounts.find { it.id == selected.id } ?: selected
        AccountDetailScreen(viewModel, live, onBack = { detail = null })
        return
    }

    val deposits = viewModel.snapshot.accounts.filter { !it.kind.isLoan() && it.kind != org.xcu.prototype.data.AccountKind.Investment }
    val depositTotal = deposits.sumOf { it.availableCents }
    fun money(cents: Int): String = if (viewModel.hideBalances) "••••••" else formatMoney(cents)

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().height(56.dp).padding(horizontal = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            BadgedBox(badge = {
                if (viewModel.unread > 0) Badge { Text("${viewModel.unread}") }
            }) {
                IconButton(
                    onClick = { inbox = true },
                    modifier = Modifier.size(48.dp).semantics { contentDescription = "Inbox, ${viewModel.unread} unread" },
                ) {
                    Icon(Icons.Filled.Notifications, contentDescription = "Inbox, ${viewModel.unread} unread", tint = XcuThemeColors.navy)
                }
            }
            Text("Accounts", fontSize = 18.sp, color = XcuThemeColors.foreground)
            IconButton(
                onClick = { },
                modifier = Modifier.size(48.dp).semantics { contentDescription = "Organize accounts" },
            ) {
                Icon(Icons.Filled.Tune, contentDescription = "Organize accounts", tint = XcuThemeColors.navy)
            }
        }
        DemoBanner(compact = true)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            ScreenCard {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Column(Modifier.weight(1f)) {
                        Text("All deposit accounts", color = XcuThemeColors.foreground)
                        MonoText(money(depositTotal), fontSize = 28)
                        Text("Available", color = XcuThemeColors.muted, fontSize = 13.sp)
                    }
                    Badge { Text("${viewModel.snapshot.accounts.size}") }
                }
            }
            TextButton(
                onClick = {
                    viewModel.store.toggleHideBalances()
                    viewModel.refresh()
                },
                modifier = Modifier.semantics {
                    contentDescription = if (viewModel.hideBalances) "Show balances" else "Hide balances"
                },
            ) {
                Icon(
                    if (viewModel.hideBalances) Icons.Filled.Visibility else Icons.Filled.VisibilityOff,
                    contentDescription = null,
                    modifier = Modifier.size(16.dp),
                )
                Text(if (viewModel.hideBalances) " Show balances" else " Hide balances")
            }
            AccountGroup.entries.forEach { group ->
                val items = viewModel.snapshot.accounts.filter { it.kind.group() == group }
                if (items.isEmpty()) return@forEach
                val total = items.sumOf { it.balanceCents }
                val expanded = open[group] != false
                Row(
                    Modifier
                        .fillMaxWidth()
                        .height(48.dp)
                        .clickable { open[group] = !expanded }
                        .semantics { contentDescription = "$group section" },
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        group.title.uppercase(),
                        color = XcuThemeColors.muted,
                        fontSize = 12.sp,
                        modifier = Modifier.weight(1f),
                    )
                    MonoText(money(total), fontSize = 13)
                    Icon(
                        if (expanded) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore,
                        contentDescription = if (expanded) "Collapse" else "Expand",
                    )
                }
                if (expanded) {
                    items.forEach { account ->
                        ScreenCard(
                            modifier = Modifier
                                .padding(bottom = 8.dp)
                                .clickable { detail = account },
                        ) {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Column(Modifier.weight(1f)) {
                                    Text(account.name, color = XcuThemeColors.foreground)
                                    Text(
                                        "${account.maskedNumber} · ${account.shareId}",
                                        color = XcuThemeColors.muted,
                                        fontSize = 13.sp,
                                    )
                                }
                                MonoText(money(account.balanceCents))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun AccountDetailScreen(viewModel: BankViewModel, account: Account, onBack: () -> Unit) {
    val txs = viewModel.snapshot.transactions.filter { it.accountId == account.id }
    fun money(cents: Int): String = if (viewModel.hideBalances) "••••••" else formatMoney(cents)
    Column(Modifier.fillMaxSize()) {
        NavBar(title = account.name, onBack = onBack)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            MonoText(money(account.balanceCents), fontSize = 32)
            Text("Available ${money(account.availableCents)}", color = XcuThemeColors.muted)
            Text("${account.maskedNumber} · ${account.shareId}", color = XcuThemeColors.muted)
            Spacer(Modifier.height(12.dp))
            PrimaryButton("Move money", onClick = {
                viewModel.setTab(MainTab.Transfer)
                onBack()
            })
            Spacer(Modifier.height(24.dp))
            SectionHeader("Activity")
            if (txs.isEmpty()) Text("No transactions yet.", color = XcuThemeColors.muted)
            txs.forEach { tx ->
                ScreenCard(Modifier.padding(bottom = 8.dp)) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        Column(Modifier.weight(1f)) {
                            Text(tx.name, color = XcuThemeColors.foreground)
                            Text(
                                tx.postedOn + if (tx.pending) " · Pending" else "",
                                color = XcuThemeColors.muted,
                                fontSize = 13.sp,
                            )
                        }
                        MonoText(formatMoney(tx.amountCents))
                    }
                }
            }
        }
    }
}

@Composable
fun InboxScreen(viewModel: BankViewModel, onClose: () -> Unit) {
    Column(Modifier.fillMaxSize()) {
        NavBar(title = "Inbox", onBack = onClose)
        Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
            if (viewModel.snapshot.inbox.isEmpty()) {
                Text("No alerts yet.", color = XcuThemeColors.muted)
            }
            viewModel.snapshot.inbox.forEach { item ->
                ScreenCard(
                    Modifier
                        .padding(bottom = 8.dp)
                        .clickable {
                            viewModel.store.markRead(item.id)
                            viewModel.refresh()
                        },
                ) {
                    Row {
                        Text(item.title, color = XcuThemeColors.foreground, modifier = Modifier.weight(1f))
                        if (!item.read) Text("Unread", color = XcuThemeColors.brandRed, fontSize = 12.sp)
                    }
                    Text(item.body, color = XcuThemeColors.muted, fontSize = 13.sp)
                    Text(item.createdOn, color = XcuThemeColors.muted, fontSize = 12.sp)
                }
            }
        }
    }
}
