
package com.durghamrabee.masarefi

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.Manifest
import android.hardware.biometrics.BiometricPrompt
import android.hardware.biometrics.BiometricManager
import android.os.CancellationSignal
import android.content.pm.PackageManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var quickAction: String? = null
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        quickAction = intent.getStringExtra("quick_action")
    }
    private var pending: MethodChannel.Result? = null
    private var exportText: String? = null
    private var reportBytes: ByteArray? = null
    private var autoPassword: String? = null
    private val prefs get() = getSharedPreferences("masarefi_security", Context.MODE_PRIVATE)
    private val keyguard get() = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager

    private fun applyScreenshotPreference() {
        if (prefs.getBoolean("screenshotsAllowed", true)) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        quickAction = intent?.getStringExtra("quick_action")
        applyScreenshotPreference()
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
                    "consumeQuickAction" -> {
                        val value = quickAction
                        quickAction = null
                        intent?.removeExtra("quick_action")
                        result.success(value)
                    }
                    "databaseKey" -> try {
                        result.success(DeviceSecrets.databaseKey(this, call.arguments == true))
                    } catch (e: Exception) { result.error("KEY", "Database key unavailable", null) }
                    "deviceSecure" -> result.success(keyguard.isDeviceSecure)
                    "screenshotsAllowed" -> result.success(prefs.getBoolean("screenshotsAllowed", true))
                    "setScreenshotsAllowed" -> {
                        val enabled = call.arguments == true
                        val saved = prefs.edit().putBoolean("screenshotsAllowed", enabled).commit()
                        if (saved) applyScreenshotPreference()
                        result.success(saved)
                    }
                    "lockEnabled" -> result.success(prefs.getBoolean("lock", false))
                    "setLock" -> {
                        val enabled = call.arguments == true
                        if (enabled && !keyguard.isDeviceSecure) result.success(false)
                        else result.success(prefs.edit().putBoolean("lock", enabled).commit())
                    }
                    "dueAlerts" -> try {
                        ReminderReceiver.updateSchedule(this,call.arguments as String)
                        result.success(null)
                    } catch (e: Exception) { result.error("ALERT", "Schedule unavailable", null) }
                    "configureAutoBackup" -> {
                        val data=call.argument<String>("data")
                        val password=call.argument<String>("password")
                        if(data==null || password==null)result.error("BACKUP","Invalid data",null)
                        else {
                            exportText=data
                            autoPassword=password
                            launch(Intent(Intent.ACTION_CREATE_DOCUMENT).apply{
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type="application/json"
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                                putExtra(Intent.EXTRA_TITLE,"Masarefi-auto-encrypted.json")
                            },107,result)
                        }
                    }
                    "autoBackup" -> {
                        val data=call.arguments as? String
                        if(data==null)result.error("BACKUP","Invalid data",null)
                        else {
                            pending=result
                            Thread {
                                val status=AutoBackup.update(this,data)
                                runOnUiThread { pending=null;result.success(status) }
                            }.start()
                        }
                    }
                    "disableAutoBackup" -> {
                        AutoBackup.disable(this)
                        result.success("النسخ التلقائي متوقف")
                    }
                    "widget" -> {
                        FinanceWidget.updateBalance(this, call.arguments as? String)
                        result.success(null)
                    }
                    "encryptBackup", "decryptBackup" -> {
                        val data = call.argument<String>("data")
                        val password = call.argument<String>("password")
                        if (data == null || password == null) {
                            result.error("CRYPTO", "Invalid data", null)
                        } else {
                            pending = result
                            Thread {
                                try {
                                    val output = if (call.method == "encryptBackup") BackupCrypto.encrypt(data, password) else BackupCrypto.decrypt(data, password)
                                    runOnUiThread { pending = null; result.success(output) }
                                } catch (e: Exception) {
                                    runOnUiThread { pending = null; result.error("CRYPTO", "Cannot open or encrypt backup", null) }
                                }
                            }.start()
                        }
                    }
                    "authenticate" -> {
                        if (!keyguard.isDeviceSecure) result.success(false)
                        else if (Build.VERSION.SDK_INT >= 30) {
                            pending = result
                            try {
                                BiometricPrompt.Builder(this)
                                    .setTitle("مصاريفي")
                                    .setSubtitle("تحقق لفتح السجل المالي")
                                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.DEVICE_CREDENTIAL)
                                    .build().authenticate(CancellationSignal(), mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                                        override fun onAuthenticationSucceeded(auth: BiometricPrompt.AuthenticationResult) { pending = null; result.success(true) }
                                        override fun onAuthenticationError(code: Int, message: CharSequence) { pending = null; result.success(false) }
                                    })
                            } catch (e: Exception) { pending = null; result.success(false) }
                        } else {
                            @Suppress("DEPRECATION")
                            val intent = keyguard.createConfirmDeviceCredentialIntent("مصاريفي", "أكد قفل الهاتف لفتح السجل المالي")
                            if (intent == null) result.success(false)
                            else launch(intent, 103, result)
                        }
                    }
                    "pickReceipt" -> launch(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "image/*"
                    }, 105, result)
                    "reportPageCount" -> {
                        // Local validation of the same PDF generator used for export.
                        try {
                            val month = call.argument<String>("month") ?: error("Month")
                            val rows = call.argument<List<List<Any?>>>("rows") ?: error("Rows")
                            require(rows.size <= 20000 && rows.all { it.size == 8 })
                            val tmp = java.io.File.createTempFile("report-check-", ".pdf", cacheDir)
                            try {
                                tmp.writeBytes(ReportWriter.pdf(month, rows))
                                val fd = android.os.ParcelFileDescriptor.open(tmp, android.os.ParcelFileDescriptor.MODE_READ_ONLY)
                                android.graphics.pdf.PdfRenderer(fd).use { renderer ->
                                    val count = renderer.pageCount
                                    require(count > 0)
                                    for (index in listOf(0, count - 1).distinct()) {
                                        renderer.openPage(index).use { page ->
                                            require(page.width == 595 && page.height == 842)
                                            val bitmap = android.graphics.Bitmap.createBitmap(page.width, page.height, android.graphics.Bitmap.Config.ARGB_8888)
                                            try {
                                                page.render(bitmap, null, null, android.graphics.pdf.PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                            } finally { bitmap.recycle() }
                                        }
                                    }
                                    result.success(count)
                                }
                            } finally { tmp.delete() }
                        } catch (e: Exception) { result.error("REPORT", "Could not validate report", null) }
                    }
                    "exportReport" -> {
                        try {
                            val format = call.argument<String>("format") ?: error("Format")
                            val month = call.argument<String>("month") ?: error("Month")
                            require(month.matches(Regex("[0-9]{4}-(0[1-9]|1[0-2])")))
                            val rows = call.argument<List<List<Any?>>>("rows") ?: error("Rows")
                            require(format in listOf("pdf", "xlsx") && rows.size <= 20000 && rows.all { it.size == 8 })
                            pending = result
                            Thread {
                                try {
                                    val bytes = if (format == "pdf") ReportWriter.pdf(month, rows) else ReportWriter.xlsx(rows)
                                    runOnUiThread {
                                        if (isFinishing || isDestroyed) {
                                            pending = null
                                            result.error("REPORT", "Activity closed", null)
                                        } else {
                                            reportBytes = bytes
                                            launch(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                                addCategory(Intent.CATEGORY_OPENABLE)
                                                type = if (format == "pdf") "application/pdf" else "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                                                putExtra(Intent.EXTRA_TITLE, "Masarefi-$month.$format")
                                            }, 106, result)
                                        }
                                    }
                                } catch (e: Exception) {
                                    runOnUiThread {
                                        pending = null
                                        reportBytes = null
                                        result.error("REPORT", "Could not create report", null)
                                    }
                                }
                            }.start()
                        } catch (e: Exception) {
                            pending = null
                            reportBytes = null
                            result.error("REPORT", "Could not create report", null)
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
                                putExtra(Intent.EXTRA_TITLE, if (value.startsWith("MASAREFI-ENC-1:")) "Masarefi-encrypted.json" else "Masarefi-backup.json")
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
            reportBytes = null
            autoPassword = null
            result.error("LAUNCH", "Unable to open Android system screen", null)
        }
    }

    @Deprecated("Android activity result compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode !in listOf(101, 102, 103, 105, 106, 107)) return
        val result = pending ?: return
        pending = null
        val password=autoPassword
        autoPassword=null
        val content = exportText
        val report = reportBytes
        reportBytes = null
        exportText = null
        if (requestCode == 103) {
            result.success(resultCode == Activity.RESULT_OK)
            return
        }
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(if (requestCode == 101 || requestCode == 106) false else null)
            return
        }
        if(requestCode==107){
            pending=result
            val flags=(data?.flags ?: 0) and (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            Thread {
                val status=try{AutoBackup.configure(this,uri,flags,requireNotNull(content),requireNotNull(password))}
                    catch(e:Exception){"تعذر إعداد النسخ؛ اختر مكاناً يسمح بالكتابة المستمرة"}
                runOnUiThread{pending=null;result.success(status)}
            }.start()
            return
        }
        try {
            if (requestCode == 106) {
                val output = contentResolver.openOutputStream(uri, "wt") ?: error("Cannot open report")
                output.use { it.write(requireNotNull(report)) }
                result.success(true)
            } else if (requestCode == 101) {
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
                        if (bytes.size() + n > (if (requestCode == 105) 2_000_000 else 20_000_000)) error("File exceeds limit")
                        bytes.write(buffer, 0, n)
                    }
                }
                result.success(if (requestCode == 105) android.util.Base64.encodeToString(bytes.toByteArray(), android.util.Base64.NO_WRAP) else bytes.toString("UTF-8"))
            }
        } catch (e: Exception) {
            result.error("DOCUMENT", "Unable to read or write backup", null)
        }
    }
}
