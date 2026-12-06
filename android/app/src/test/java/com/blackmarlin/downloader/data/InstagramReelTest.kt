package com.blackmarlin.downloader.data

import com.blackmarlin.downloader.ui.BmdUiException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class InstagramReelTest {
    @Test fun reportsCopyrightRestrictionFromPublicEmbed() {
        val page = """{"contextJSON":"{\"shortcode\":\"DgXz-ELCFMK\",\"copyright_blocked\":true}"}"""

        val error = assertThrows(BmdUiException::class.java) { InstagramReel.videoUrl(page) }

        assertEquals(
            "Instagram only lets this Reel play inside its own app, for copyright reasons such as licensed music.",
            error.userMessage,
        )
    }

    @Test fun reportsMissingVideoWithoutAssumingAnAccessRestriction() {
        val page = """{"contextJSON":"{\"copyright_blocked\":false}"}"""

        val error = assertThrows(BmdUiException::class.java) { InstagramReel.videoUrl(page) }

        assertEquals("Instagram did not provide a downloadable video for this Reel.", error.userMessage)
    }
}
