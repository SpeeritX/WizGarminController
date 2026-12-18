package com.srithar.wizbulb

import android.content.Context
import android.util.Log
import com.garmin.android.connectiq.ConnectIQ
import com.garmin.android.connectiq.IQApp
import com.garmin.android.connectiq.IQDevice
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** Foreground-only prototype. Start from the activity and close with it. */
class GarminBridge(private val context: Context, private val scope: CoroutineScope) {
    private val sdk = ConnectIQ.getInstance(context, ConnectIQ.IQConnectType.TETHERED)
    private val appId = "242a21a6ef184742b330134d75a3ae1a"
    private val registered = mutableListOf<Pair<IQDevice, IQApp>>()
    private val prefs = context.getSharedPreferences("wiz", Context.MODE_PRIVATE)
    private var ready = false
    private var refreshJob: Job? = null

    fun start() {
        sdk.initialize(context, true, object : ConnectIQ.ConnectIQListener {
            override fun onSdkReady() {
                ready = true
                refreshJob?.cancel()
                refreshJob = scope.launch {
                    while (isActive && ready) {
                        refreshDevices()
                        delay(2000)
                    }
                }
            }
            override fun onInitializeError(error: ConnectIQ.IQSdkErrorStatus) {
                Log.w("GarminBridge", "SDK initialization: $error")
            }
            override fun onSdkShutDown() {
                ready = false
                refreshJob?.cancel()
                registered.clear()
            }
        })
    }

    private fun refreshDevices() {
        try {
            val devices = sdk.connectedDevices
            for ((device, app) in registered.toList()) {
                if (devices.none { it.deviceIdentifier == device.deviceIdentifier }) {
                    sdk.unregisterForApplicationEvents(device, app)
                    registered.remove(device to app)
                    Log.d("GarminBridge", "Device disconnected: $device")
                }
            }
            for (device in devices) {
                if (registered.any { it.first.deviceIdentifier == device.deviceIdentifier }) continue
                // Tethered simulator messages can arrive with an empty app ID.
                val app = IQApp("")
                try {
                    sdk.getApplicationInfo(appId, device, object : ConnectIQ.IQApplicationInfoListener {
                        override fun onApplicationInfoReceived(app: IQApp) {
                            Log.d("GarminBridge", "Application info: id=${app.applicationId}, status=${app.status}")
                        }

                        override fun onApplicationNotInstalled(applicationId: String) {
                            Log.w("GarminBridge", "Application not installed: $applicationId")
                        }
                    })
                } catch (e: Exception) {
                    Log.w("GarminBridge", "Application info unavailable", e)
                }
                sdk.registerForAppEvents(device, app) { d, a, messages, status ->
                    Log.d("GarminBridge", "Incoming event: $status, messages: $messages")
                    if (status == ConnectIQ.IQMessageStatus.SUCCESS) {
                        for (message in messages) {
                            val command = message as? Map<*, *> ?: continue
                            if (command["type"] != "power") continue
                            val value = command["value"] as? Boolean ?: continue
                            scope.launch {
                                val ip = prefs.getString("selected_ip", null)
                                val state = try {
                                    if (ip.isNullOrBlank()) null else {
                                        if (value) WizBulbController.turnOn(ip) else WizBulbController.turnOff(ip)
                                        kotlinx.coroutines.delay(300)
                                        WizBulbController.getStatus(ip)
                                    }
                                } catch (e: Exception) {
                                    Log.w("GarminBridge", "Bulb request failed", e)
                                    null
                                }
                                val response = if (state == null)
                                    mapOf("type" to "power", "ok" to false, "error" to "Select a reachable bulb")
                                else mapOf("type" to "power", "ok" to true, "state" to state.isOn)
                                Log.d("GarminBridge", "Sending response: $response")
                                try {
                                withContext(Dispatchers.IO) {
                                    sdk.sendMessage(d, a, response) { _, _, result ->
                                        Log.d("GarminBridge", "Reply: $result")
                                    }
                                    }
                                } catch (e: Exception) {
                                    Log.w("GarminBridge", "Reply failed", e)
                                }
                            }
                        }
                    }
                }
                registered.add(device to app)
                Log.d("GarminBridge", "Registered app events for $device")
            }
        } catch (e: Exception) {
            Log.w("GarminBridge", "Registration failed", e)
        }
    }

    fun close() {
        refreshJob?.cancel()
        refreshJob = null
        if (!ready) return
        try {
            registered.forEach { (device, app) -> sdk.unregisterForApplicationEvents(device, app) }
            sdk.shutdown(context)
        } catch (e: Exception) {
            Log.w("GarminBridge", "Shutdown failed", e)
        }
        registered.clear()
        ready = false
    }
}
