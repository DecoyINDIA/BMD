package com.blackmarlin.downloader.platform

import android.content.Context
import android.content.Intent
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.blackmarlin.downloader.MainActivity
import com.blackmarlin.downloader.R

/**
 * Publishes the Direct Share shortcut that puts Black Marlin in the top row of the system share
 * sheet, beside the apps' own targets. Sharing a link from Instagram, X, YouTube or TikTok
 * reaches MainActivity's ACTION_SEND text/plain filter either way; this only makes the entry
 * easy to find. The category ties the shortcut to the `<share-target>` in res/xml/shortcuts.xml.
 */
object ShareTarget {
    const val CATEGORY = "com.blackmarlin.downloader.category.SHARE_TARGET"
    const val SHORTCUT_ID = "share_to_black_marlin"

    fun publish(context: Context) {
        val shortcut = ShortcutInfoCompat.Builder(context, SHORTCUT_ID)
            .setShortLabel(context.getString(R.string.share_target_label))
            .setLongLabel(context.getString(R.string.share_target_label))
            .setIcon(IconCompat.createWithResource(context, R.drawable.ic_launcher))
            .setIntent(Intent(context, MainActivity::class.java).setAction(Intent.ACTION_MAIN))
            .setCategories(setOf(CATEGORY))
            .setLongLived(true)
            .build()
        // Sharing is optional polish: a locked profile or a throttled shortcut manager must never
        // stop the app from starting.
        try {
            ShortcutManagerCompat.pushDynamicShortcut(context, shortcut)
        } catch (_: RuntimeException) {
        }
    }
}
