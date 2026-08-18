package org.xcu.prototype.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.PhotoCamera
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.xcu.prototype.ui.theme.XcuThemeColors

@Composable
fun XcuApp(viewModel: BankViewModel) {
    val revision = viewModel.revision
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(XcuThemeColors.background)
            .statusBarsPadding()
            .navigationBarsPadding(),
    ) {
        when (viewModel.phase) {
            Phase.Login -> LoginScreen(viewModel)
            Phase.Mfa -> MfaScreen(viewModel)
            Phase.Pin -> PinSetupScreen(viewModel)
            Phase.Bio -> BioSetupScreen(viewModel)
            Phase.Lock -> LockScreen(viewModel)
            Phase.Ready -> ReadyShell(viewModel, revision)
        }
    }
}

@Composable
private fun ReadyShell(viewModel: BankViewModel, revision: Int) {
    Column(Modifier.fillMaxSize()) {
        Box(Modifier.weight(1f)) {
            when (viewModel.tab) {
                MainTab.Accounts -> AccountsScreen(viewModel, revision)
                MainTab.Transfer -> TransferScreen(viewModel, revision)
                MainTab.Deposit -> DepositScreen(viewModel, revision)
                MainTab.Menu -> MenuScreen(viewModel, revision)
            }
        }
        TabBar(tab = viewModel.tab, onChange = viewModel::setTab)
    }
}

@Composable
private fun TabBar(tab: MainTab, onChange: (MainTab) -> Unit) {
    val colors = XcuThemeColors
    val items = listOf(
        Triple(MainTab.Accounts, Icons.Filled.AccountBalance, "Accounts"),
        Triple(MainTab.Transfer, Icons.Filled.SwapHoriz, "Transfer"),
        Triple(MainTab.Deposit, Icons.Filled.PhotoCamera, "Deposit"),
        Triple(MainTab.Menu, Icons.Filled.Menu, "Menu"),
    )
    NavigationBar(containerColor = colors.surface) {
        items.forEach { (value, icon, label) ->
            NavigationBarItem(
                selected = tab == value,
                onClick = { onChange(value) },
                icon = { Icon(icon, contentDescription = label) },
                label = { Text(label) },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = colors.navy,
                    selectedTextColor = colors.navy,
                    indicatorColor = colors.border,
                    unselectedIconColor = colors.muted,
                    unselectedTextColor = colors.muted,
                ),
            )
        }
    }
}

@Composable
fun XMark(darkOnLight: Boolean = false) {
    val colors = XcuThemeColors
    val border = if (darkOnLight) colors.navy else colors.onPrimary
    Box(
        modifier = Modifier
            .size(72.dp)
            .clip(CircleShape)
            .border(2.dp, border, CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        Text("X", color = border, fontSize = 28.sp)
    }
}

@Composable
fun HeroHeader() {
    val colors = XcuThemeColors
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(colors.heroNavy)
            .padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        XMark()
        Text("X CREDIT UNION", color = colors.onPrimary)
        Text("First responders • Prototype", color = colors.onPrimary.copy(alpha = 0.75f), fontSize = 13.sp)
        Spacer(Modifier.height(8.dp))
    }
}
