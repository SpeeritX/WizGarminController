package com.srithar.wizbulb

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.material3.MaterialTheme
import androidx.lifecycle.lifecycleScope

class MainActivity : ComponentActivity() {
    private lateinit var bridge: GarminBridge

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        bridge = GarminBridge(this, lifecycleScope)
        bridge.start()
        setContent {
            MaterialTheme { WizScreen() }
        }
    }

    override fun onDestroy() {
        bridge.close()
        super.onDestroy()
    }
}
