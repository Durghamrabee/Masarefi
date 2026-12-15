
package com.durghamrabee.masarefi

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.Manifest
import android.content.pm.PackageManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var exportText: String? = null
    private val prefs get() = getSharedPreferences("masarefi_security", Context.MODE_PRIVATE)
    private val keyguard get() = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.durghamrabee.masarefi/tools")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("BUSY", "Another operation is active", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "notifications" -> {
                        val enabled = call.arguments == true
                        if (enabled && Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            pending = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 104)
                        } else {
                            ReminderReceiver.setEnabled(this, enabled)
                            result.success(true)
                        }
                    }
                    "deviceSecure" -> result.success(keyguard.isDeviceSecure)
                    "lockEnabled" -> result.success(prefs.getBoolean("lock", false))
                    "setLock" -> {
                        val enabled = call.arguments == true
                        if (enabled && !keyguard.isDeviceSecure) result.success(false)
                        else result.success(prefs.edit().putBoolean("lock", enabled).commit())
                    }
                    "authenticate" -> {
                        if (!keyguard.isDeviceSecure) result.success(false)
                        else {
                            @Suppress("DEPRECATION")
                            val intent = keyguard.createConfirmDeviceCredentialIntent("مصاريفي", "أكد قفل الهاتف لفتح السجل المالي")
                            if (intent == null) result.success(false)
                            else launch(intent, 103, result)
                        }
                    }
                    "exportBackup" -> {
                        val value = call.arguments as? String
                        if (value == null || value.toByteArray(Charsets.UTF_8).size > 20_000_000)
                            result.error("SIZE", "Backup too large", null)
                        else {
                            exportText = value
                            launch(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/json"
                                putExtra(Intent.EXTRA_TITLE, "Masarefi-backup.json")
                            }, 101, result)
                        }
                    }
                    "importBackup" -> launch(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }, 102, result)
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 104) return
        val result = pending ?: return
        pending = null
        val ok = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
        if (ok) ReminderReceiver.setEnabled(this, true)
        result.success(ok)
    }

    private fun launch(intent: Intent, code: Int, result: MethodChannel.Result) {
        pending = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, code)
        } catch (e: Exception) {
            pending = null
            exportText = null
            result.error("LAUNCH", "Unable to open Android system screen", null)
        }
    }

    @Deprecated("Android activity result compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode !in 101..103) return
        val result = pending ?: return
        pending = null
        val content = exportText
        exportText = null
        if (requestCode == 103) {
            result.success(resultCode == Activity.RESULT_OK)
            return
        }
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(if (requestCode == 101) false else null)
            return
        }
        try {
            if (requestCode == 101) {
                val output = contentResolver.openOutputStream(uri, "wt") ?: error("Cannot open document")
                output.use { it.write(requireNotNull(content).toByteArray(Charsets.UTF_8)) }
                result.success(true)
            } else {
                val input = contentResolver.openInputStream(uri) ?: error("Cannot open document")
                val bytes = ByteArrayOutputStream()
                input.use {
                    val buffer = ByteArray(8192)
                    while (true) {
                        val n = it.read(buffer)
                        if (n < 0) break
                        if (bytes.size() + n > 20_000_000) error("File exceeds limit")
                        bytes.write(buffer, 0, n)
                    }
                }
                result.success(bytes.toString("UTF-8"))
            }
        } catch (e: Exception) {
            result.error("DOCUMENT", "Unable to read or write backup", null)
        }
    }
}
