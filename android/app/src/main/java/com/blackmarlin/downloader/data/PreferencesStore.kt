package com.blackmarlin.downloader.data

import android.content.Context
import com.blackmarlin.downloader.ui.*
import kotlinx.coroutines.flow.MutableStateFlow
import org.json.JSONObject

class PreferencesStore(context: Context) {
    private val prefs = context.getSharedPreferences("bmd-preferences", Context.MODE_PRIVATE)
    val state = MutableStateFlow(read())
    private fun read(): UiSettings = runCatching {
        val j = JSONObject(prefs.getString("settings", "{}") ?: "{}")
        UiSettings(
            defaultNetwork = NetworkPolicy.ANY,
            theme = ThemeMode.valueOf(j.optString("theme", "SYSTEM")),
            reducedMotion = j.optBoolean("motion", false),
            privateNotifications = j.optBoolean("private", true),
            defaultDestination = UiDestination(
                DestinationKind.valueOf(j.optString("destinationKind", "PUBLIC_DOWNLOADS")),
                j.optString("destinationName", "Downloads"), j.optString("treeUri").ifEmpty { null },
            ),
        )
    }.getOrDefault(UiSettings())
    fun update(input: UiSettings) {
        val value = input.copy(defaultNetwork = NetworkPolicy.ANY)
        val j = JSONObject().put("network", value.defaultNetwork.name)
            .put("theme", value.theme.name).put("motion", value.reducedMotion)
            .put("private", value.privateNotifications).put("destinationKind", value.defaultDestination.kind.name)
            .put("destinationName", value.defaultDestination.displayName).put("treeUri", value.defaultDestination.treeUri)
        if (!prefs.edit().putString("settings", j.toString()).commit()) throw BmdUiException("The settings could not be saved.")
        state.value = value
    }
}
