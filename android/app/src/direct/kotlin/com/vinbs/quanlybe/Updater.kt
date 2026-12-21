package com.vinbs.quanlybe

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/**
 * Tải bản mới của chính ứng dụng này rồi nhờ Android cài. Android luôn hỏi lại người dùng, và chỉ nhận
 * tệp ký cùng khoá với bản đang cài.
 */
class Updater(private val context: Context) {

    private val main = Handler(Looper.getMainLooper())

    /** Gọi [done] trên luồng chính khi tải xong và đã chuyển cho Android, hoặc kèm lời giải thích nếu lỗi. */
    fun install(url: String, done: (error: String?) -> Unit) {
        thread {
            val error = try {
                download(url)
                null
            } catch (_: IOException) {
                context.getString(R.string.update_download_failed)
            }
            main.post { done(error) }
        }
    }

    private fun download(url: String) {
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(context.packageName)
        installer.openSession(installer.createSession(params)).use { session ->
            try {
                val connection = URL(url).openConnection() as HttpURLConnection
                connection.connectTimeout = TIMEOUT_MS
                connection.readTimeout = TIMEOUT_MS
                if (connection.responseCode != 200) throw IOException("Máy chủ trả về ${connection.responseCode}")
                connection.inputStream.use { input ->
                    session.openWrite("app", 0, connection.contentLengthLong).use { output ->
                        input.copyTo(output)
                        session.fsync(output)
                    }
                }
                // Trình cài đặt và trang cho phép cài đều nằm sau khoá phần Cài đặt.
                main.post { Guard.get(context).allowSettings() }
                session.commit(resultSender())
            } catch (e: IOException) {
                session.abandon()
                throw e
            }
        }
    }

    private fun resultSender() = PendingIntent.getBroadcast(
        context, 0, Intent(context, UpdateReceiver::class.java),
        // Android điền kết quả vào tin này nên nó phải sửa được.
        PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0,
    ).intentSender

    private companion object {
        const val TIMEOUT_MS = 30_000
    }
}

/** Nhận kết quả cài đặt. Cài thành công thì ứng dụng đã được thay, không còn gì để làm ở đây. */
class UpdateReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
                // Trang cho phép cài của lần trước có thể còn mở; không dọn đi thì nó che mất hộp thoại cài.
                context.startActivity(
                    confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
                )
            }
            PackageInstaller.STATUS_SUCCESS, PackageInstaller.STATUS_FAILURE_ABORTED -> Unit
            else -> Toast.makeText(context, R.string.update_install_failed, Toast.LENGTH_LONG).show()
        }
    }
}
