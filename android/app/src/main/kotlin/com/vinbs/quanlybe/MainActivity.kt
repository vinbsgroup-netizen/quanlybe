package com.vinbs.quanlybe

import android.Manifest
import android.app.admin.DevicePolicyManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {

    private val guard by lazy { Guard.get(this) }
    private val updater by lazy { Updater(applicationContext) }
    private var pendingGate: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        readGate(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        readGate(intent)
    }

    private fun readGate(intent: Intent) {
        pendingGate = intent.getStringExtra(EXTRA_GATE)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quanlybe/guard")
            .setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> {
                guard.syncService()
                result.success(guard.status() + ("gate" to pendingGate))
            }
            "configure" -> {
                guard.configure(
                    ready = call.argument("ready"),
                    guardSettings = call.argument("guardSettings"),
                )
                result.success(null)
            }
            "link" -> guard.link(call.argument("server")!!, call.argument("code")!!) { error ->
                if (error == null) result.success(null) else result.error("link", error, null)
            }
            "unlink" -> {
                guard.unlink()
                result.success(null)
            }
            "sync" -> guard.sync { result.success(null) }
            "recordResult" -> {
                guard.recordResult(
                    call.argument("kind")!!, call.argument("correct")!!, call.argument("given"),
                )
                result.success(null)
            }
            "recordQuestion" -> {
                guard.recordQuestion(
                    call.argument("kind")!!, call.argument("text")!!, call.argument("solution")!!,
                )
                result.success(null)
            }
            "grantSession" -> {
                guard.grantSession()
                result.success(null)
            }
            "allowSettings" -> {
                guard.allowSettings()
                result.success(null)
            }
            "clearGate" -> {
                pendingGate = null
                result.success(null)
            }
            "leave" -> {
                moveTaskToBack(true)
                result.success(null)
            }
            "openMap" -> result.success(openMap(
                call.argument("lat")!!, call.argument("lng")!!, call.argument("label")!!,
            ))
            "goHome" -> {
                startActivity(
                    Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success(null)
            }
            "openPermission" -> {
                openPermission(call.arguments as String)
                result.success(null)
            }
            "buildNumber" -> {
                @Suppress("DEPRECATION")
                result.success(packageManager.getPackageInfo(packageName, 0).versionCode)
            }
            "installUpdate" -> updater.install(call.arguments as String) { error ->
                if (error == null) result.success(null) else result.error("update", error, null)
            }
            "listApps" -> thread {
                val apps = guard.catalog.listLaunchable()
                runOnUiThread { result.success(apps) }
            }
            "setAppCounted" -> {
                guard.catalog.setCounted(
                    call.argument<String>("package")!!, call.argument<Boolean>("counted")!!,
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Mở toạ độ trong ứng dụng bản đồ. Trả về false nếu máy không có ứng dụng nào mở được. */
    private fun openMap(lat: Double, lng: Double, label: String): Boolean {
        val point = "$lat,$lng"
        val uri = Uri.parse("geo:$point?q=" + Uri.encode(point) + "(" + Uri.encode(label) + ")")
        return try {
            startActivity(Intent(Intent.ACTION_VIEW, uri))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun openPermission(kind: String) {
        guard.allowSettings()
        val self = Uri.parse("package:$packageName")
        when (kind) {
            "usage" -> open(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, self),
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS),
            )
            "overlay" -> open(
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, self),
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION),
            )
            "battery" -> open(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            "screen" -> open(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
            "location" -> askLocation(self)
            // Android không có trang mở thẳng tới DNS riêng tư; nó nằm trong phần mạng.
            "webFilter" -> open(Intent(Settings.ACTION_WIRELESS_SETTINGS))
            // Bản tải từ máy chủ trên Android 13+ phải "Cho phép chế độ cài đặt hạn chế" ở đây trước.
            "appDetails" -> open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, self))
            "admin" -> open(
                Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
                    .putExtra(
                        DevicePolicyManager.EXTRA_DEVICE_ADMIN,
                        ComponentName(this, AdminReceiver::class.java),
                    )
                    .putExtra(
                        DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                        getString(R.string.admin_explanation),
                    ),
            )
            "notifications" -> {
                val permission = Manifest.permission.POST_NOTIFICATIONS
                // Hệ thống chỉ hiện hộp thoại trong lần hỏi đầu; bị từ chối rồi thì phải vào Cài đặt.
                val canAsk = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    (!askedNotifications || shouldShowRequestPermissionRationale(permission))
                if (canAsk) {
                    askedNotifications = true
                    requestPermissions(arrayOf(permission), 1)
                } else {
                    open(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                    )
                }
            }
        }
    }

    private var askedNotifications: Boolean
        get() = getPreferences(MODE_PRIVATE).getBoolean("askedNotifications", false)
        set(v) = getPreferences(MODE_PRIVATE).edit().putBoolean("askedNotifications", v).apply()

    /**
     * Lần đầu hỏi quyền vị trí bằng hộp thoại. Có rồi (hoặc đã từ chối) thì mở trang Cài đặt, để bố
     * mẹ chọn "Cho phép mọi lúc" — cần cho việc lấy vị trí lúc màn hình tắt.
     */
    private fun askLocation(self: Uri) {
        val fine = Manifest.permission.ACCESS_FINE_LOCATION
        val hasFine = checkSelfPermission(fine) == PackageManager.PERMISSION_GRANTED
        val canAsk = !hasFine && (!askedLocation || shouldShowRequestPermissionRationale(fine))
        if (canAsk) {
            askedLocation = true
            requestPermissions(arrayOf(fine, Manifest.permission.ACCESS_COARSE_LOCATION), 2)
        } else {
            open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, self))
        }
    }

    private var askedLocation: Boolean
        get() = getPreferences(MODE_PRIVATE).getBoolean("askedLocation", false)
        set(v) = getPreferences(MODE_PRIVATE).edit().putBoolean("askedLocation", v).apply()

    /** Thử lần lượt, vì có hãng máy không hỗ trợ mở thẳng tới trang của riêng ứng dụng. */
    private fun open(vararg candidates: Intent) {
        for (intent in candidates) {
            try {
                startActivity(intent)
                return
            } catch (_: ActivityNotFoundException) {
                continue
            }
        }
        startActivity(Intent(Settings.ACTION_SETTINGS))
    }

    companion object {
        const val EXTRA_GATE = "gate"
        const val GATE_SETTINGS = "settings"
    }
}
