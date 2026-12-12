package com.shivphysio.app

import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    // Two at a time, so a page full of videos does not fill the connection
    private val coverThreads = Executors.newFixedThreadPool(2)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shiv_physio/video")
            .setMethodCallHandler { call, result ->
                val source = call.arguments as? String
                if (call.method != "cover" || source == null) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                coverThreads.execute {
                    val path = runCatching { videoCover(source) }.getOrNull()
                    runOnUiThread { result.success(path) }
                }
            }
    }

    override fun onDestroy() {
        coverThreads.shutdown()
        super.onDestroy()
    }

    /** Saves a frame from one second into the video as a small JPEG. */
    private fun videoCover(source: String): String? {
        val name = MessageDigest.getInstance("SHA-1").digest(source.toByteArray())
            .joinToString("") { "%02x".format(it) }
        val file = File(cacheDir, "video_cover_$name.jpg")
        if (file.length() > 0) return file.path

        val retriever = MediaMetadataRetriever()
        try {
            if (source.startsWith("http")) {
                retriever.setDataSource(source, emptyMap())
            } else {
                retriever.setDataSource(source)
            }
            val frame = retriever.getFrameAtTime(1_000_000) ?: return null
            val scale = minOf(1f, 720f / minOf(frame.width, frame.height))
            val small = Bitmap.createScaledBitmap(
                frame,
                (frame.width * scale).toInt(),
                (frame.height * scale).toInt(),
                true,
            )
            file.outputStream().use { small.compress(Bitmap.CompressFormat.JPEG, 80, it) }
            return file.path
        } finally {
            retriever.release()
        }
    }
}
