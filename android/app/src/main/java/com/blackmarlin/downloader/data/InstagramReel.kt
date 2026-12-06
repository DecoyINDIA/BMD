package com.blackmarlin.downloader.data

import android.os.SystemClock
import com.blackmarlin.downloader.domain.ParsedSource
import com.blackmarlin.downloader.platform.NetworkLease
import com.blackmarlin.downloader.ui.BmdUiException
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import org.json.JSONTokener

internal object InstagramReel {
    private const val unavailable = "Instagram did not provide a downloadable video for this Reel."
    private val reelPath = Regex("""/(?:[A-Za-z0-9_.]+/)?reels?/([A-Za-z0-9_-]{1,40})/?""")
    private val videoField = Regex(""""video_url"\s*:\s*("(?:\\.|[^"\\])*")""")
    private val embeddedVideoField = Regex("""\\"video_url\\"\s*:\s*\\"(.*?)\\"""")
    private val embedCopyrightBlock = Regex("""(?:\\)?"copyright_blocked(?:\\)?"\s*:\s*true(?=\s*[,}])""")
    private const val maxPageBytes = 4 * 1024 * 1024

    fun shortcode(source: ParsedSource): String? {
        if (source.origin !in setOf("https://www.instagram.com", "https://instagram.com")) return null
        return reelPath.matchEntire(URI(source.url).rawPath.orEmpty())?.groupValues?.get(1)
    }

    fun videoUrl(page: String): String {
        val plain = videoField.findAll(page).map { it.groupValues[1] }
        val embedded = embeddedVideoField.findAll(page).mapNotNull {
            decodeString("\"" + it.groupValues[1] + "\"")?.let { encoded -> "\"$encoded\"" }
        }
        return (plain + embedded).mapNotNull(::decodeString).firstOrNull(::isVideoUrl)
            ?: throw BmdUiException(
                if (embedCopyrightBlock.containsMatchIn(page)) {
                    "Instagram only lets this Reel play inside its own app, for copyright reasons such as licensed music."
                } else {
                    unavailable
                }
            )
    }

    private fun decodeString(value: String): String? =
        runCatching { JSONTokener(value).nextValue() as? String }.getOrNull()

    fun isVideoUrl(value: String): Boolean {
        val url = runCatching { URI(value) }.getOrNull() ?: return false
        val host = url.host?.lowercase() ?: return false
        return url.scheme == "https" && url.rawUserInfo == null && url.port in setOf(-1, 443) &&
            url.rawFragment == null && url.rawPath.endsWith(".mp4", ignoreCase = true) &&
            (host.endsWith(".cdninstagram.com") || host.endsWith(".fbcdn.net"))
    }

    private fun hasMp4Header(url: String, lease: NetworkLease): Boolean {
        if (!lease.valid.get()) return false
        val connection = lease.network.openConnection(URI(url).toURL()) as HttpURLConnection
        try {
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 8_000
            connection.readTimeout = 8_000
            connection.setRequestProperty("Range", "bytes=0-11")
            if (connection.responseCode !in setOf(200, 206) || !lease.valid.get()) return false
            return connection.inputStream.use { input ->
                val header = ByteArray(12)
                java.io.DataInputStream(input).readFully(header)
                lease.valid.get() && String(header, 4, 4, Charsets.US_ASCII) == "ftyp"
            }
        } finally {
            connection.disconnect()
        }
    }

    fun resolve(code: String, lease: NetworkLease): String {
        val connection = lease.network.openConnection(URI("https://www.instagram.com/reel/$code/embed/").toURL()) as HttpURLConnection
        try {
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 8_000
            connection.readTimeout = 8_000
            val deadline = SystemClock.elapsedRealtime() + 15_000
            if (!lease.valid.get() || connection.responseCode != 200) throw BmdUiException(unavailable)
            val page = connection.inputStream.use { input ->
                val bytes = ByteArrayOutputStream()
                val buffer = ByteArray(8192)
                while (bytes.size() < maxPageBytes) {
                    if (!lease.valid.get() || SystemClock.elapsedRealtime() >= deadline) throw BmdUiException(unavailable)
                    val size = input.read(buffer, 0, minOf(buffer.size, maxPageBytes - bytes.size()))
                    if (size < 0) break
                    bytes.write(buffer, 0, size)
                }
                bytes.toString(Charsets.UTF_8.name())
            }
            val url = videoUrl(page)
            if (!hasMp4Header(url, lease)) throw BmdUiException(unavailable)
            return url
        } catch (_: IOException) {
            throw BmdUiException(unavailable)
        } finally {
            connection.disconnect()
        }
    }
}
