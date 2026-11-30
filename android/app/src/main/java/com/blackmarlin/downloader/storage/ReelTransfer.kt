package com.blackmarlin.downloader.storage

import android.os.SystemClock
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import com.blackmarlin.downloader.bridge.NativeFailure
import com.blackmarlin.downloader.data.InstagramReel
import com.blackmarlin.downloader.data.TaskEntity
import com.blackmarlin.downloader.platform.NetworkLease
import java.io.DataInputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.Proxy
import java.net.URI
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import javax.net.ssl.SSLException
import kotlinx.coroutines.delay
import org.json.JSONObject

/** A complete Android HTTPS response hands off to the existing native verifier. */
internal object ReelTransfer {
    suspend fun fetch(task: TaskEntity, lease: NetworkLease, directory: File,
                      check: suspend (Long, Long?) -> Unit, speedLimit: () -> Long): Long {
        require(InstagramReel.isVideoUrl(task.sourceUrl))
        // Android can alias the trusted app root. The transfer directories themselves cannot be links.
        val root = directory.parentFile!!.parentFile!!.canonicalFile.toPath()
        val transfers = root.resolve("transfers")
        val dir = transfers.resolve(task.id)
        for (path in listOf(transfers, dir)) {
            if (!Files.exists(path, NOFOLLOW_LINKS)) {
                try { Files.createDirectory(path) }
                catch (_: java.nio.file.FileAlreadyExistsException) { /* Another run created transfers. */ }
            }
            if (!Files.isDirectory(path, NOFOLLOW_LINKS)) throw NativeFailure("PRIVATE_PATH_REFUSED")
        }
        val proof = dir.resolve("network-complete.json")
        val part = dir.resolve("payload.bmd.part")
        val draft = dir.resolve("reel-download.tmp")
        val proofDraft = dir.resolve("reel-proof.tmp")
        if (Files.exists(proof, NOFOLLOW_LINKS)) throw NativeFailure("NETWORK_ALREADY_COMPLETE")
        if (listOf("verified.payload", "verified.json", "payload", "payload.bmd.json", "network-complete.json.new")
                .any { Files.exists(dir.resolve(it), NOFOLLOW_LINKS) }) {
            throw NativeFailure("NON_RESUMABLE_RESTART_REQUIRED")
        }
        // An interrupted uncheckpointed Reel restarts from byte zero. A part from an older Rust
        // download remains untouched unless it has no checkpoint or completion proof.
        Files.deleteIfExists(part)
        Files.deleteIfExists(draft)
        Files.deleteIfExists(proofDraft)
        try {
            val size = receive(task, lease, draft.toFile(), check, speedLimit)
            check(size, size)
            val checksum = task.expectedSha256?.let { JSONObject().put("algo", "Sha256").put("value", it) }
            val json = JSONObject()
                .put("version", 1).put("checkpointVersion", 1)
                .put("taskId", task.id).put("generation", task.runGeneration)
                .put("sourceUrl", task.sourceUrl).put("finalUrl", task.sourceUrl)
                .put("stagingPath", part.toString()).put("size", size)
                .put("completedStart", 0).put("completedEnd", size).put("validators", JSONObject())
                .put("checksum", checksum ?: JSONObject.NULL)
                .put("checksumProvenance", if (checksum == null) "none" else "user")
            Files.createFile(proofDraft)
            FileOutputStream(proofDraft.toFile()).use {
                it.write(json.toString().toByteArray(Charsets.UTF_8))
                it.fd.sync()
            }
            Files.move(draft, part, ATOMIC_MOVE)
            Files.move(proofDraft, proof, ATOMIC_MOVE)
            val descriptor = Os.open(dir.toString(), OsConstants.O_RDONLY, 0)
            try { Os.fsync(descriptor) } finally { Os.close(descriptor) }
            return size
        } catch (_: SSLException) {
            throw NativeFailure("TLS_CERTIFICATE_REFUSED")
        } catch (_: IOException) {
            throw NativeFailure("TRANSFER_INTERRUPTED")
        } catch (error: ErrnoException) {
            throw NativeFailure(if (error.errno == OsConstants.ENOSPC) "STORAGE_FULL" else "TRANSFER_INTERRUPTED")
        } finally {
            Files.deleteIfExists(draft)
            Files.deleteIfExists(proofDraft)
        }
    }

    private suspend fun receive(task: TaskEntity, lease: NetworkLease, draft: File,
                                check: suspend (Long, Long?) -> Unit, speedLimit: () -> Long): Long {
        check(0, null)
        val connection = lease.network.openConnection(URI(task.sourceUrl).toURL(), Proxy.NO_PROXY) as HttpURLConnection
        try {
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 15_000
            connection.readTimeout = 15_000
            connection.setRequestProperty("Accept-Encoding", "identity")
            when (connection.responseCode) {
                200 -> Unit
                401, 403 -> throw NativeFailure("SOURCE_FORBIDDEN_OR_EXPIRED")
                404, 410 -> throw NativeFailure("SOURCE_UNAVAILABLE")
                else -> throw NativeFailure("TRANSFER_INTERRUPTED")
            }
            val expected = connection.contentLengthLong
            if (expected < 12 || connection.contentEncoding?.let { !it.equals("identity", true) } == true ||
                !connection.contentType.orEmpty().substringBefore(';').equals("video/mp4", true)) {
                throw NativeFailure("SOURCE_PAGE_OR_EXPIRED")
            }
            check(0, expected)
            Files.createFile(draft.toPath())
            DataInputStream(connection.inputStream.buffered()).use { input ->
                val buffer = ByteArray(64 * 1024)
                input.readFully(buffer, 0, 12)
                if (String(buffer, 4, 4, Charsets.US_ASCII) != "ftyp") throw NativeFailure("SOURCE_PAGE_OR_EXPIRED")
                FileOutputStream(draft).use { output ->
                    output.write(buffer, 0, 12)
                    var bytes = 12L
                    while (bytes < expected) {
                        check(bytes, expected)
                        val started = SystemClock.elapsedRealtime()
                        val count = input.read(buffer, 0, minOf(buffer.size.toLong(), expected - bytes).toInt())
                        if (count < 0) throw NativeFailure("TRANSFER_INTERRUPTED")
                        output.write(buffer, 0, count)
                        bytes += count
                        val limit = speedLimit()
                        if (limit > 0) {
                            val until = started + (count * 1000L / limit)
                            while (SystemClock.elapsedRealtime() < until) {
                                check(bytes, expected)
                                delay(minOf(100, (until - SystemClock.elapsedRealtime()).coerceAtLeast(0)))
                            }
                        }
                    }
                    if (input.read() != -1) throw NativeFailure("TRANSFER_INTERRUPTED")
                    output.fd.sync()
                }
            }
            return expected
        } finally {
            connection.disconnect()
        }
    }
}
