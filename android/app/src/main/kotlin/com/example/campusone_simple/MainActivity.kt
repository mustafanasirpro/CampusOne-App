package com.example.campusone_simple

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingExport: Pair<ByteArray, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "campusone/export")
            .setMethodCallHandler { call, result ->
                if (call.method != "save") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("bytes")
                val name = call.argument<String>("name")
                if (bytes == null || name.isNullOrBlank() || pendingExport != null) {
                    result.error("EXPORT_UNAVAILABLE", "Cannot save this file right now.", null)
                    return@setMethodCallHandler
                }
                pendingExport = bytes to result
                try {
                    startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = call.argument<String>("type") ?: "application/octet-stream"
                        putExtra(Intent.EXTRA_TITLE, name)
                    }, EXPORT_REQUEST)
                } catch (_: android.content.ActivityNotFoundException) {
                    pendingExport = null
                    result.error("NO_FILE_PICKER", "The system file picker is unavailable.", null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != EXPORT_REQUEST) return
        val (bytes, result) = pendingExport ?: return
        pendingExport = null
        val target = data?.data
        if (resultCode != Activity.RESULT_OK || target == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                val stream = contentResolver.openOutputStream(target)
                    ?: error("The selected file is unavailable.")
                stream.use { it.write(bytes) }
                runOnUiThread { result.success(true) }
            } catch (_: Exception) {
                runOnUiThread { result.error("SAVE_FAILED", "Could not save the file.", null) }
            }
        }.start()
    }

    private companion object {
        const val EXPORT_REQUEST = 9346
    }
}
