package com.srithar.wizbulb

import android.util.Log
import kotlinx.coroutines.delay

class PowerCommandHandler(private val preferences: BulbPreferences) {
    suspend fun setPower(value: Boolean): Map<String, Any> {
        val ip = preferences.selectedIp
        val state = try {
            if (ip.isNullOrBlank()) null else {
                if (value) WizBulbController.turnOn(ip) else WizBulbController.turnOff(ip)
                delay(300)
                WizBulbController.getStatus(ip)
            }
        } catch (e: Exception) {
            Log.w("GarminBridge", "Bulb request failed", e)
            null
        }
        return if (state == null)
            mapOf("type" to "power", "ok" to false, "error" to "Select a reachable bulb")
        else mapOf("type" to "power", "ok" to true, "state" to state.isOn)
    }
}
