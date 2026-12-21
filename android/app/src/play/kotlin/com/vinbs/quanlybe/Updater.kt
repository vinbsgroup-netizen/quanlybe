package com.vinbs.quanlybe

import android.content.Context

/** Bản Google Play không tự cài bản mới: Play tự cập nhật ứng dụng, và cấm ứng dụng tự cài. */
@Suppress("UNUSED_PARAMETER")
class Updater(context: Context) {

    fun install(url: String, done: (error: String?) -> Unit) = done("Bản này cập nhật qua Google Play.")
}
