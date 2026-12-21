package com.vinbs.quanlybe

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Looper

/**
 * Lấy vị trí máy của bé bằng LocationManager của hệ thống, chỉ khi bố mẹ đang mở trang vị trí.
 *
 * Không dùng thư viện vị trí của Google (play-services-location) để giữ đúng cam kết "không SDK bên
 * thứ ba". Dịch vụ giám sát là foreground service nên nhận được vị trí cả khi màn hình tắt, miễn là
 * bố mẹ đã cấp quyền vị trí (nên là "Cho phép mọi lúc").
 */
class Locator(private val context: Context) {

    var listening = false
        private set

    private var onFix: ((Location) -> Unit)? = null

    private val manager = context.getSystemService(LocationManager::class.java)

    private val listener = LocationListener { location -> onFix?.invoke(location) }

    /** Đã cấp quyền vị trí (dù chỉ "khi dùng"). */
    val hasPermission: Boolean
        get() = granted(Manifest.permission.ACCESS_FINE_LOCATION) ||
            granted(Manifest.permission.ACCESS_COARSE_LOCATION)

    /** Đã cấp "Cho phép mọi lúc": cần để lấy vị trí lúc màn hình tắt trên Android 10 trở lên. */
    val hasBackground: Boolean
        get() = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            granted(Manifest.permission.ACCESS_BACKGROUND_LOCATION)

    @SuppressLint("MissingPermission")
    fun start(onFix: (Location) -> Unit) {
        if (listening || manager == null || !hasPermission) return
        this.onFix = onFix
        listening = true
        for (provider in PROVIDERS) {
            if (manager.isProviderEnabled(provider)) {
                manager.requestLocationUpdates(provider, INTERVAL_MS, 0f, listener, Looper.getMainLooper())
                // Có điểm cũ thì gửi ngay để bố mẹ thấy liền, trong lúc chờ điểm mới.
                manager.getLastKnownLocation(provider)?.let(onFix)
            }
        }
    }

    fun stop() {
        if (!listening) return
        manager?.removeUpdates(listener)
        listening = false
        onFix = null
    }

    private fun granted(permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private companion object {
        const val INTERVAL_MS = 8_000L
        val PROVIDERS = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
    }
}
