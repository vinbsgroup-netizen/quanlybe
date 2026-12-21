package com.vinbs.quanlybe

import android.content.Context
import android.net.ConnectivityManager
import android.os.Build

/**
 * Chặn web người lớn bằng DNS riêng tư (Private DNS) của Android. Ứng dụng không tự đặt được DNS
 * riêng tư, nên bố mẹ nhập một lần trong Cài đặt; ứng dụng chỉ kiểm tra và báo cho bố mẹ.
 */
object WebFilter {
    /** Bộ lọc ứng dụng gợi ý: chặn web người lớn, trang vượt lọc, ép Google và YouTube tìm kiếm an toàn. */
    const val SUGGESTED = "family-filter-dns.cleanbrowsing.org"

    /** Những bộ lọc miễn phí có chặn web người lớn. */
    private val FILTERS = setOf(
        SUGGESTED,
        "adult-filter-dns.cleanbrowsing.org",
        "family.adguard-dns.com",
        "family.cloudflare-dns.com",
    )

    /** DNS riêng tư có từ Android 9. */
    val supported: Boolean get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P

    /** Null nếu máy chạy Android 8 (chưa có DNS riêng tư) hoặc đang mất mạng nên chưa biết. */
    fun active(context: Context): Boolean? {
        if (!supported) return null
        val connectivity = context.getSystemService(ConnectivityManager::class.java)
        val network = connectivity.activeNetwork ?: return null
        // Chỉ có tên khi DNS riêng tư ở chế độ nhập tên máy chủ. Đang bật VPN thì cũng không có tên,
        // và đúng là lúc đó bộ lọc có thể bị vượt qua.
        val host = connectivity.getLinkProperties(network)?.privateDnsServerName ?: return false
        return host.lowercase().trimEnd('.') in FILTERS
    }
}
