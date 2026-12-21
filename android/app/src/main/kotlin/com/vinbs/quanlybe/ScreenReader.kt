package com.vinbs.quanlybe

import android.accessibilityservice.AccessibilityService
import android.annotation.TargetApi
import android.content.Intent
import android.graphics.Bitmap
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Chụp màn hình máy của bé khi bố mẹ đang mở trang "Xem màn hình" trên máy của mình.
 *
 * Dùng dịch vụ Hỗ trợ tiếp cận vì đây là cách duy nhất chụp được màn hình mà không phải bấm đồng ý
 * trên máy của bé mỗi lần (cần Android 11 trở lên). Dịch vụ không nhận sự kiện, không đọc nội dung
 * màn hình và không điều khiển máy; nó chỉ chụp khi [capture] được gọi.
 */
class ScreenReader : AccessibilityService() {

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onUnbind(intent: Intent?): Boolean {
        instance = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        instance = null
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    @TargetApi(Build.VERSION_CODES.R)
    private fun shoot(done: (ByteArray?) -> Unit) {
        takeScreenshot(
            Display.DEFAULT_DISPLAY, worker,
            object : TakeScreenshotCallback {
                override fun onSuccess(result: ScreenshotResult) {
                    val jpeg = try {
                        encode(result)
                    } catch (_: RuntimeException) {
                        null
                    }
                    main.post { done(jpeg) }
                }

                // Chụp dồn dập quá, hoặc dịch vụ vừa bị tắt.
                override fun onFailure(errorCode: Int) {
                    main.post { done(null) }
                }
            },
        )
    }

    companion object {
        /** Ảnh được thu nhỏ để cạnh dài nhất còn chừng này điểm ảnh: nhẹ mà vẫn đọc được chữ. */
        private const val MAX_SIDE = 960
        private const val QUALITY = 60

        private var instance: ScreenReader? = null
        private val worker = Executors.newSingleThreadExecutor()
        private val main = Handler(Looper.getMainLooper())

        /** Bố mẹ đã bật dịch vụ trong Hỗ trợ tiếp cận. Null nếu máy chạy Android 10 trở xuống. */
        val enabled: Boolean?
            get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) instance != null else null

        /** Chụp màn hình thành ảnh JPEG. Trả về null nếu không chụp được. Gọi từ luồng chính. */
        fun capture(done: (ByteArray?) -> Unit) {
            val service = instance
            if (service == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return done(null)
            service.shoot(done)
        }

        @TargetApi(Build.VERSION_CODES.R)
        private fun encode(result: ScreenshotResult): ByteArray? {
            val buffer = result.hardwareBuffer
            try {
                val hardware = Bitmap.wrapHardwareBuffer(buffer, result.colorSpace) ?: return null
                val full = hardware.copy(Bitmap.Config.ARGB_8888, false)
                hardware.recycle()
                val scale = MAX_SIDE.toFloat() / max(full.width, full.height)
                val small = if (scale >= 1) {
                    full
                } else {
                    Bitmap.createScaledBitmap(
                        full, (full.width * scale).roundToInt(), (full.height * scale).roundToInt(), true,
                    )
                }
                val out = ByteArrayOutputStream()
                small.compress(Bitmap.CompressFormat.JPEG, QUALITY, out)
                if (small !== full) small.recycle()
                full.recycle()
                return out.toByteArray()
            } finally {
                buffer.close()
            }
        }
    }
}
