package com.vinbs.quanlybe

import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Tấm che phủ lên game/video trong lúc chờ màn bài tập mở ra. Một số máy (Xiaomi, Oppo, Vivo) chặn
 * ứng dụng tự mở màn hình từ nền; khi đó tấm che ở lại và bé bấm nút để sang làm bài.
 */
class LockOverlay(private val context: Context, private val onOpen: () -> Unit) {

    private val windows = context.getSystemService(WindowManager::class.java)
    private var view: View? = null
    private var quizShown = false

    fun show(quiz: Boolean) {
        if (view != null && quizShown == quiz) return
        hide()
        if (!Settings.canDrawOverlays(context)) return
        val content = build(quiz)
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE,
        )
        windows.addView(content, params)
        view = content
        quizShown = quiz
    }

    fun hide() {
        view?.let(windows::removeView)
        view = null
    }

    private fun build(quiz: Boolean): View {
        val title = if (quiz) R.string.overlay_quiz_title else R.string.overlay_settings_title
        val body = if (quiz) R.string.overlay_quiz_body else R.string.overlay_settings_body
        val action = if (quiz) R.string.overlay_quiz_action else R.string.overlay_settings_action
        return LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#14523F"))
            setPadding(dp(32), dp(32), dp(32), dp(32))
            addView(text(title, 30f, Color.WHITE))
            addView(text(body, 18f, Color.parseColor("#CFE5DA")).apply { setPadding(0, dp(12), 0, dp(28)) })
            addView(
                Button(context).apply {
                    setText(action)
                    isAllCaps = false
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
                    setTextColor(Color.parseColor("#17302A"))
                    setPadding(dp(32), dp(14), dp(32), dp(14))
                    background = GradientDrawable().apply {
                        cornerRadius = dp(16).toFloat()
                        setColor(Color.parseColor("#FFC93C"))
                    }
                    setOnClickListener { onOpen() }
                },
            )
        }
    }

    private fun text(resource: Int, sizeSp: Float, color: Int) = TextView(context).apply {
        setText(resource)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
        setTextColor(color)
        gravity = Gravity.CENTER
    }

    private fun dp(value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()
}
