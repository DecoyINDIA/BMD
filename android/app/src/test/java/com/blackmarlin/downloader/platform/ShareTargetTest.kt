package com.blackmarlin.downloader.platform

import android.app.Application
import android.content.Context
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [33], application = Application::class)
class ShareTargetTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    @Test
    fun publishingTheShareShortcutTwiceKeepsOneEntryWithTheShareCategory() {
        ShareTarget.publish(context)
        ShareTarget.publish(context)
        val shortcuts = ShortcutManagerCompat.getDynamicShortcuts(context).filter { it.id == ShareTarget.SHORTCUT_ID }
        assertEquals(1, shortcuts.size)
        assertTrue(ShareTarget.CATEGORY in shortcuts.single().categories.orEmpty())
        assertEquals(context.getString(com.blackmarlin.downloader.R.string.share_target_label), shortcuts.single().shortLabel.toString())
    }
}
