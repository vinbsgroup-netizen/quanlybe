package com.vinbs.quanlybe

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.provider.Settings
import java.io.ByteArrayOutputStream

/** Phân loại ứng dụng: cái nào bị tính giờ chơi, cái nào không. */
class AppCatalog(private val context: Context, private val store: GuardStore) {

    private val pm: PackageManager = context.packageManager

    /** Thay cả bản đồ mỗi lần đổi, vì danh sách ứng dụng được đọc từ luồng nền. */
    @Volatile
    private var overrides: Map<String, Boolean> = store.loadOverrides()
    private val cache = HashMap<String, Boolean>()

    /** Không bao giờ khoá: chính ứng dụng này, màn hình chính, gọi điện, cài đặt. */
    private val neverBlocked: Set<String> = buildSet {
        add(context.packageName)
        addAll(handlersOf(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)))
        addAll(handlersOf(Intent(Intent.ACTION_DIAL)))
        addAll(handlersOf(Intent(Settings.ACTION_SETTINGS)))
    }

    private val browsers: Set<String> by lazy {
        handlersOf(
            Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com"))
                .addCategory(Intent.CATEGORY_BROWSABLE),
            PackageManager.MATCH_ALL,
        )
    }

    /** Nơi bé có thể tắt quyền, buộc dừng hoặc gỡ ứng dụng. */
    val settingsPackages: Set<String> = buildSet {
        addAll(handlersOf(Intent(Settings.ACTION_SETTINGS)))
        add("com.android.settings")
        add("com.android.packageinstaller")
        add("com.google.android.packageinstaller")
        add("com.miui.packageinstaller")
        add("com.miui.securitycenter")
        add("com.coloros.safecenter")
    }

    fun isCounted(packageName: String): Boolean = cache.getOrPut(packageName) {
        if (packageName in neverBlocked) return@getOrPut false
        overrides[packageName] ?: (kindOf(packageName) in COUNTED_BY_DEFAULT)
    }

    fun setCounted(packageName: String, counted: Boolean) {
        overrides = overrides + (packageName to counted)
        store.saveOverrides(overrides)
        cache.remove(packageName)
    }

    fun onPackagesChanged() = cache.clear()

    fun labelOf(packageName: String): String = try {
        pm.getApplicationLabel(pm.getApplicationInfo(packageName, 0)).toString()
    } catch (_: PackageManager.NameNotFoundException) {
        packageName
    }

    private fun kindOf(packageName: String): String {
        if (packageName in KNOWN_VIDEO) return VIDEO
        val info = try {
            pm.getApplicationInfo(packageName, 0)
        } catch (_: PackageManager.NameNotFoundException) {
            return OTHER
        }
        @Suppress("DEPRECATION")
        val flaggedGame = info.flags and ApplicationInfo.FLAG_IS_GAME != 0
        return when {
            flaggedGame || info.category == ApplicationInfo.CATEGORY_GAME -> GAME
            info.category == ApplicationInfo.CATEGORY_VIDEO -> VIDEO
            packageName in browsers -> BROWSER
            info.category == ApplicationInfo.CATEGORY_SOCIAL -> SOCIAL
            else -> OTHER
        }
    }

    /** Danh sách cho bố mẹ chọn. Đọc biểu tượng khá nặng nên phải gọi ngoài luồng chính. */
    fun listLaunchable(): List<Map<String, Any?>> {
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val manual = overrides
        return pm.queryIntentActivities(launcher, 0)
            .map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }
            .filter { it.packageName !in neverBlocked }
            .map { info ->
                val kind = kindOf(info.packageName)
                mapOf(
                    "package" to info.packageName,
                    "label" to pm.getApplicationLabel(info).toString(),
                    "kind" to kind,
                    "counted" to (manual[info.packageName] ?: (kind in COUNTED_BY_DEFAULT)),
                    "icon" to iconPng(info),
                )
            }
    }

    private fun iconPng(info: ApplicationInfo): ByteArray? = try {
        val bitmap = Bitmap.createBitmap(ICON_PX, ICON_PX, Bitmap.Config.ARGB_8888)
        pm.getApplicationIcon(info).apply {
            setBounds(0, 0, ICON_PX, ICON_PX)
            draw(Canvas(bitmap))
        }
        ByteArrayOutputStream().use { out ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            out.toByteArray()
        }
    } catch (_: Exception) {
        null // Thiếu biểu tượng thì giao diện hiện ô trống, không đáng để hỏng cả danh sách.
    }

    private fun handlersOf(intent: Intent, flags: Int = 0): Set<String> =
        pm.queryIntentActivities(intent, flags).mapTo(HashSet()) { it.activityInfo.packageName }

    private companion object {
        const val GAME = "game"
        const val VIDEO = "video"
        const val BROWSER = "browser"
        const val SOCIAL = "social"
        const val OTHER = "other"
        const val ICON_PX = 96

        val COUNTED_BY_DEFAULT = setOf(GAME, VIDEO)

        /** Ứng dụng video phổ biến, phòng khi nhà phát triển không khai báo đúng thể loại. */
        val KNOWN_VIDEO = setOf(
            "com.google.android.youtube",
            "com.google.android.apps.youtube.kids",
            "com.google.android.youtube.tv",
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "com.ss.android.ugc.aweme",
            "com.netflix.mediaclient",
            "com.disney.disneyplus",
            "com.amazon.avod.thirdpartyclient",
            "com.bstar.intl",
            "com.iqiyi.i18n",
            "com.tencent.qqlivei18n",
            "com.fplay.activity",
            "com.viettel.tv360",
            "vieon.phim.tv",
            "vn.vtv.vtvgo",
            "org.videolan.vlc",
            "com.mxtech.videoplayer.ad",
            "tv.twitch.android.app",
        )
    }
}
