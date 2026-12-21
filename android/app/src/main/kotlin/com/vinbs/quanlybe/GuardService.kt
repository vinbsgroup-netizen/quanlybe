package com.vinbs.quanlybe

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.widget.Toast

/**
 * Dịch vụ chạy nền: mỗi giây xem bé đang mở ứng dụng nào, trừ quỹ giờ chơi và dựng màn khoá khi
 * hết giờ.
 *
 * Tắt màn hình thì chỉ còn một nhịp thưa để xem màn hình đã sáng lại chưa. Không trông vào riêng tin
 * ACTION_SCREEN_ON, vì có máy (nubia, ZTE) bỏ qua tin này với ứng dụng cài thêm. Nhịp thưa không đánh
 * thức máy đang ngủ nên không tốn pin.
 */
class GuardService : Service() {

    private enum class Gate { NONE, QUIZ, SETTINGS }

    private lateinit var guard: Guard
    private lateinit var overlay: LockOverlay
    private val tracker = ForegroundTracker()
    private val handler = Handler(Looper.getMainLooper())

    private var lastEventTime = 0L
    private var lastTick = 0L
    private var lastPersist = 0L
    private var lastLaunch = 0L
    private var lastSync = 0L
    private var lastShot = 0L
    private var shownText = ""
    private var gate = Gate.NONE

    private var paused = false

    private val power by lazy { getSystemService(PowerManager::class.java) }
    private val audio by lazy { getSystemService(AudioManager::class.java) }
    private val silenceOthers by lazy {
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build(),
            )
            .build()
    }

    private val loop = object : Runnable {
        override fun run() {
            val screenOn = power.isInteractive
            if (screenOn) step() else idle()
            val delay = when {
                !screenOn -> SCREEN_OFF_TICK_MS
                !guard.active -> IDLE_TICK_MS
                gate == Gate.NONE -> TICK_MS
                else -> GATE_TICK_MS
            }
            handler.postDelayed(this, delay)
        }
    }

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = startLoop()
    }

    private val packageReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = guard.catalog.onPackagesChanged()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = true
        guard = Guard.get(this)
        overlay = LockOverlay(this) { openApp(gate) }
        goForeground()
        // Nhìn lại vài giờ để biết bé đang mở gì nếu dịch vụ vừa được dựng lại giữa chừng.
        lastEventTime = System.currentTimeMillis() - LOOKBACK_MS
        registerReceiver(
            screenReceiver,
            IntentFilter(Intent.ACTION_SCREEN_ON).apply { addAction(Intent.ACTION_SCREEN_OFF) },
        )
        registerReceiver(
            packageReceiver,
            IntentFilter(Intent.ACTION_PACKAGE_ADDED).apply {
                addAction(Intent.ACTION_PACKAGE_REMOVED)
                addDataScheme("package")
            },
        )
        startLoop()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // startForegroundService() đòi gọi lại startForeground() cho mỗi lần khởi động.
        goForeground()
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        handler.removeCallbacks(loop)
        guard.stopLocating()
        pause()
        audio.abandonAudioFocusRequest(silenceOthers)
        unregisterReceiver(screenReceiver)
        unregisterReceiver(packageReceiver)
        super.onDestroy()
    }

    private fun startLoop() {
        handler.removeCallbacks(loop)
        lastTick = SystemClock.elapsedRealtime()
        handler.post(loop)
    }

    /**
     * Màn hình tắt thì không trừ giờ và không che gì cả. Vẫn đồng bộ thưa để nhận lệnh xem vị trí
     * (định vị có thể chạy khi màn hình tắt); việc lấy vị trí do Locator tự làm, không qua vòng này.
     */
    private fun idle() {
        pause()
        val now = SystemClock.elapsedRealtime()
        if (guard.link.linked && now - lastSync > SYNC_MS) {
            lastSync = now
            guard.sync()
        }
        // Màn hình tắt vẫn phải cập nhật thông báo, để dòng "đang xem vị trí" bật/tắt cho đúng.
        refreshNotification()
    }

    /** Màn hình tắt thì không trừ giờ và không che gì cả. */
    private fun pause() {
        lastTick = SystemClock.elapsedRealtime()
        if (paused) return
        paused = true
        overlay.hide()
        gate = Gate.NONE
        guard.persist()
    }

    private fun step() {
        paused = false
        val now = SystemClock.elapsedRealtime()
        // Chặn trên phòng khi máy bị treo, để bé không mất oan cả phút vì một nhịp trễ.
        val delta = (now - lastTick).coerceAtMost(MAX_DELTA_MS)
        lastTick = now

        if (now - lastSync > SYNC_MS) {
            lastSync = now
            guard.sync()
        }
        refreshNotification()
        readEvents()
        if (now - lastShot > SHOT_MS && guard.screenWatched) {
            lastShot = now
            val front = tracker.resumed().firstOrNull()
            guard.sendScreen(front?.let { guard.catalog.labelOf(it.packageName) })
        }
        if (!guard.active) {
            enforce(emptyList(), playing = false, now)
            return
        }

        guard.rollDay()

        val screens = tracker.resumed()
        val playing = screens.firstOrNull { guard.catalog.isCounted(it.packageName) }
        if (playing != null && guard.spend(playing.packageName, delta)) {
            Toast.makeText(this, R.string.warn_one_minute, Toast.LENGTH_LONG).show()
        }

        enforce(screens, playing != null, now)

        if (now - lastPersist > PERSIST_MS) {
            lastPersist = now
            guard.persist()
        }
    }

    private fun readEvents() {
        val now = System.currentTimeMillis()
        // Đồng hồ bị chỉnh lùi: mốc cũ nằm ở tương lai thì sẽ không còn nhận được sự kiện nào.
        if (lastEventTime > now) lastEventTime = now - LOOKBACK_MS
        val events = getSystemService(UsageStatsManager::class.java)
            .queryEvents(lastEventTime + 1, now + 1_000) ?: return
        val event = UsageEvents.Event()
        while (events.getNextEvent(event)) {
            lastEventTime = maxOf(lastEventTime, event.timeStamp)
            tracker.onEvent(event.eventType, event.packageName ?: continue, event.className)
        }
    }

    private fun enforce(screens: List<ForegroundTracker.Screen>, playing: Boolean, now: Long) {
        val selfVisible = screens.any { it.packageName == packageName }
        val wanted = when {
            selfVisible -> Gate.NONE
            playing && guard.budget.locked -> Gate.QUIZ
            guard.store.guardSettings && !guard.settingsAllowed && screens.any(::isSettings) ->
                Gate.SETTINGS
            else -> Gate.NONE
        }
        if (wanted != gate) {
            gate = wanted
            lastLaunch = 0
        }
        if (wanted == Gate.NONE) {
            overlay.hide()
            if (!guard.budget.locked) audio.abandonAudioFocusRequest(silenceOthers)
            return
        }
        overlay.show(quiz = wanted == Gate.QUIZ)
        if (now - lastLaunch > RELAUNCH_MS) {
            lastLaunch = now
            if (wanted == Gate.QUIZ) audio.requestAudioFocus(silenceOthers)
            openApp(wanted)
        }
    }

    private fun isSettings(screen: ForegroundTracker.Screen): Boolean =
        screen.packageName in guard.catalog.settingsPackages &&
            // Màn hình chờ của hệ thống lúc vừa mở máy, không phải bé vào Cài đặt.
            !screen.className.endsWith("FallbackHome")

    private fun openApp(reason: Gate) {
        val intent = Intent(this, MainActivity::class.java)
            // NO_USER_ACTION ngăn ứng dụng video tự thu nhỏ thành cửa sổ nổi khi bị che.
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
        if (reason == Gate.SETTINGS) {
            intent.putExtra(MainActivity.EXTRA_GATE, MainActivity.GATE_SETTINGS)
        }
        startActivity(intent)
    }

    private fun goForeground() {
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(
                CHANNEL, getString(R.string.channel_name), NotificationManager.IMPORTANCE_LOW,
            ).apply { setShowBadge(false) },
        )
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            // Thêm loại "location" khi đã có quyền, để lấy vị trí được cả lúc màn hình tắt. Khai loại
            // này mà chưa có quyền thì hệ thống báo lỗi, nên chỉ thêm khi đã cấp.
            var type = ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            if (guard.canLocate) type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            startForeground(NOTIFICATION_ID, notification, type)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun statusText(): String = when {
        // Để bé biết, như khi một ứng dụng đang ghi màn hình.
        guard.screenWatched -> getString(R.string.notification_watching)
        guard.locateActive -> getString(R.string.notification_locating)
        !guard.active -> getString(R.string.notification_waiting)
        guard.budget.locked -> getString(R.string.notification_locked)
        else -> getString(
            R.string.notification_remaining, (guard.budget.remainingMs + 59_999) / 60_000,
        )
    }

    private fun refreshNotification() {
        if (statusText() == shownText) return
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, buildNotification())
    }

    private fun buildNotification(): Notification {
        shownText = statusText()
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_guard)
            .setContentTitle(shownText)
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    companion object {
        var running = false
            private set

        private const val CHANNEL = "guard"
        private const val NOTIFICATION_ID = 1
        private const val TICK_MS = 1_000L
        private const val GATE_TICK_MS = 300L
        private const val IDLE_TICK_MS = 5_000L
        private const val SCREEN_OFF_TICK_MS = 2_000L
        private const val SYNC_MS = 30_000L
        /** Bố mẹ đang xem màn hình thì cứ chừng này lại gửi một ảnh. */
        private const val SHOT_MS = 4_000L
        private const val MAX_DELTA_MS = 3_000L
        private const val PERSIST_MS = 5_000L
        private const val RELAUNCH_MS = 3_000L
        private const val LOOKBACK_MS = 6 * 3_600_000L
    }
}
