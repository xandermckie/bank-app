package org.xcu.prototype

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.ProcessLifecycleOwner
import androidx.lifecycle.ViewModelProvider
import org.xcu.prototype.ui.BankViewModel
import org.xcu.prototype.ui.XcuApp
import org.xcu.prototype.ui.theme.XcuTheme

class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val viewModel = ViewModelProvider(this)[BankViewModel::class.java]
        // Process-level stop, not Activity onStop — rotation must not lock the session.
        ProcessLifecycleOwner.get().lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStop(owner: LifecycleOwner) {
                viewModel.lock()
            }
        })
        setContent {
            XcuTheme {
                XcuApp(viewModel)
            }
        }
    }
}
