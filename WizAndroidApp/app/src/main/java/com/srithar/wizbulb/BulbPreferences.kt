package com.srithar.wizbulb

import android.content.Context

class BulbPreferences(context: Context) {
    private val preferences = context.getSharedPreferences("wiz", Context.MODE_PRIVATE)

    var selectedIp: String?
        get() = preferences.getString("selected_ip", null)
        set(value) {
            preferences.edit().putString("selected_ip", value).apply()
        }
}
