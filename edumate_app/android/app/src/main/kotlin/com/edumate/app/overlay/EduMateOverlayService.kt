package com.edumate.app.overlay

import android.animation.ValueAnimator
import android.content.Intent
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs

class EduMateOverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var mascotView: MascotView? = null
    private var speechView: TextView? = null
    private var controlsView: LinearLayout? = null
    private var expanded = false
    private var animator: ValueAnimator? = null
    private var mascotName = "مشمش"
    private var mascotColor = Color.rgb(22, 135, 217)
    private var characterId = "adventurer"
    private var captionsEnabled = true
    private var isArabic = true
    private var animate = true
    private var characterState = "idle"
    private var speech = "أهلاً يا صديقي! أنا رفيقك في التعلّم 🌟"

    companion object {
        const val CHANNEL_ID = "edumate_overlay_channel"
        const val NOTIFICATION_ID = 1001
        const val ACTION_START = "com.edumate.app.overlay.START"
        const val ACTION_STOP = "com.edumate.app.overlay.STOP"
        const val ACTION_SET_POSITION = "com.edumate.app.overlay.SET_POSITION"
        const val ACTION_UPDATE = "com.edumate.app.overlay.UPDATE"
        const val ACTION_VISIBILITY_CHANGED =
            "com.edumate.app.overlay.VISIBILITY_CHANGED"
        const val ACTION_QUICK_HELP = "com.edumate.app.overlay.QUICK_HELP"
        const val EXTRA_X = "overlay_x"
        const val EXTRA_Y = "overlay_y"
        const val EXTRA_MASCOT_NAME = "mascot_name"
        const val EXTRA_MASCOT_COLOR = "mascot_color"
        const val EXTRA_CHARACTER_ID = "character_id"
        const val EXTRA_CAPTIONS = "captions_enabled"
        const val EXTRA_IS_ARABIC = "is_arabic"
        const val EXTRA_ANIMATE = "animate"
        const val EXTRA_STATE = "character_state"
        const val EXTRA_SPEECH = "speech"
        const val EXTRA_OPACITY = "opacity"

        @Volatile
        var isRunning = false
            private set
    }

    private fun notifyVisibilityChanged(visible: Boolean) {
        sendBroadcast(
            Intent(ACTION_VISIBILITY_CHANGED)
                .setPackage(packageName)
                .putExtra("visible", visible),
        )
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        layoutParams?.let { updatePosition(it.x, it.y) }
    }

    override fun onCreate() {
        super.onCreate()
        loadConfiguration()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildForegroundNotification())
        if (!canDrawOverlays()) {
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!canDrawOverlays()) {
            stopSelf()
            return START_NOT_STICKY
        }
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SET_POSITION -> {
                val x = intent.getIntExtra(EXTRA_X, 0)
                val y = intent.getIntExtra(EXTRA_Y, 0)
                updatePosition(x, y)
                getSharedPreferences("floating_companion", Context.MODE_PRIVATE)
                    .edit()
                    .putInt(EXTRA_X, layoutParams?.x ?: x)
                    .putInt(EXTRA_Y, layoutParams?.y ?: y)
                    .apply()
                return START_STICKY
            }
            ACTION_UPDATE -> {
                if (intent != null) {
                    applyConfiguration(intent)
                    characterState =
                        intent.getStringExtra(EXTRA_STATE) ?: characterState
                    speech = intent.getStringExtra(EXTRA_SPEECH) ?: speech
                    updateConfiguration()
                }
                return START_STICKY
            }
        }
        if (intent != null) applyConfiguration(intent)
        if (canDrawOverlays() && overlayView == null) {
            try {
                createOverlay()
                isRunning = true
                notifyVisibilityChanged(true)
                startAnimation()
            } catch (_: SecurityException) {
                stopSelf()
            } catch (_: IllegalArgumentException) {
                stopSelf()
            } catch (_: WindowManager.BadTokenException) {
                stopSelf()
            }
        } else if (overlayView != null) {
            updateConfiguration()
        }
        return START_STICKY
    }

    private fun applyConfiguration(intent: Intent) {
        mascotName = intent.getStringExtra(EXTRA_MASCOT_NAME) ?: mascotName
        mascotColor = intent.getIntExtra(EXTRA_MASCOT_COLOR, mascotColor)
        characterId = intent.getStringExtra(EXTRA_CHARACTER_ID) ?: characterId
        captionsEnabled = intent.getBooleanExtra(EXTRA_CAPTIONS, captionsEnabled)
        isArabic = intent.getBooleanExtra(EXTRA_IS_ARABIC, isArabic)
        animate = intent.getBooleanExtra(EXTRA_ANIMATE, animate)
        characterState = intent.getStringExtra(EXTRA_STATE) ?: characterState
        speech = intent.getStringExtra(EXTRA_SPEECH) ?: speech
        overlayOpacity = intent.getFloatExtra(EXTRA_OPACITY, overlayOpacity).coerceIn(0.35f, 1f)
        val preferences = getSharedPreferences("floating_companion", Context.MODE_PRIVATE)
        preferences.edit()
            .putString(EXTRA_MASCOT_NAME, mascotName)
            .putInt(EXTRA_MASCOT_COLOR, mascotColor)
            .putString(EXTRA_CHARACTER_ID, characterId)
            .putBoolean(EXTRA_CAPTIONS, captionsEnabled)
            .putBoolean(EXTRA_IS_ARABIC, isArabic)
            .putBoolean(EXTRA_ANIMATE, animate)
            .putFloat(EXTRA_OPACITY, overlayOpacity)
            .apply()
    }

    private fun loadConfiguration() {
        val preferences = getSharedPreferences("floating_companion", Context.MODE_PRIVATE)
        mascotName = preferences.getString(EXTRA_MASCOT_NAME, mascotName) ?: mascotName
        mascotColor = preferences.getInt(EXTRA_MASCOT_COLOR, mascotColor)
        characterId = preferences.getString(EXTRA_CHARACTER_ID, characterId) ?: characterId
        captionsEnabled = preferences.getBoolean(EXTRA_CAPTIONS, captionsEnabled)
        isArabic = preferences.getBoolean(EXTRA_IS_ARABIC, isArabic)
        animate = preferences.getBoolean(EXTRA_ANIMATE, animate)
        overlayOpacity = preferences.getFloat(EXTRA_OPACITY, overlayOpacity).coerceIn(0.35f, 1f)
    }

    private fun updateConfiguration() {
        updateContainerStyle()
        mascotView?.mascotColor = mascotColor
        mascotView?.characterId = characterId
        mascotView?.animateMotion = animate
        mascotView?.alpha = overlayOpacity
        overlayView?.alpha = overlayOpacity
        mascotView?.contentDescription = if (isArabic) {
            "$mascotName، رفيق التعلّم"
        } else {
            "$mascotName, your learning buddy"
        }
        speechView?.text = if (speech.isNotEmpty()) {
            speech
        } else if (isArabic) {
            "أهلاً! أنا $mascotName، رفيقك في التعلّم 🌟"
        } else {
            "Hi! I'm $mascotName, your learning buddy 🌟"
        }
        mascotView?.characterState = characterState
        speechView?.visibility =
            if (expanded && captionsEnabled) View.VISIBLE else View.GONE
        controlsView?.visibility = if (expanded) View.VISIBLE else View.GONE
        if (animate) {
            if (animator == null) startAnimation()
        } else {
            animator?.cancel()
            animator = null
            mascotView?.progress = 0f
        }
        overlayView?.post {
            try {
                layoutParams?.let { windowManager?.updateViewLayout(overlayView, it) }
            } catch (_: SecurityException) {
                stopSelf()
            } catch (_: IllegalArgumentException) {
                stopSelf()
            } catch (_: WindowManager.BadTokenException) {
                stopSelf()
            }
        }
    }

    private fun canDrawOverlays(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)

    private fun createOverlay() {
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val preferences = getSharedPreferences("floating_companion", Context.MODE_PRIVATE)
        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            android.graphics.PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = preferences.getInt(EXTRA_X, 32)
            y = preferences.getInt(EXTRA_Y, 160)
        }

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = null
        }
        speechView = TextView(this).apply {
            text = if (speech.isNotEmpty()) {
                speech
            } else if (isArabic) {
                "أهلاً! أنا $mascotName، رفيقك في التعلّم 🌟"
            } else {
                "Hi! I'm $mascotName, your learning buddy 🌟"
            }
            textSize = 14f
            setTextColor(Color.rgb(22, 50, 79))
            gravity = Gravity.CENTER
            setPadding(dp(8), dp(4), dp(8), dp(8))
            visibility = View.GONE
        }
        mascotView = MascotView(this, mascotColor, characterId, characterState, animate).apply {
            contentDescription = if (isArabic) {
                "$mascotName، رفيق التعلّم"
            } else {
                "$mascotName, your learning buddy"
            }
            layoutParams = LinearLayout.LayoutParams(dp(88), dp(88))
            isClickable = true
            setOnClickListener { toggleExpanded() }
            setOnTouchListener(createDragListener())
        }
        controlsView = LinearLayout(this).apply {
            gravity = Gravity.CENTER
            orientation = LinearLayout.VERTICAL
            visibility = View.GONE
            val row1 = LinearLayout(this@EduMateOverlayService).apply {
                gravity = Gravity.CENTER
                orientation = LinearLayout.HORIZONTAL
            }
            row1.addView(makeButton(if (isArabic) "افتح التطبيق" else "Open app") {
                openApplication()
                collapse()
            })
            row1.addView(makeButton(if (isArabic) "مساعدة" else "Help") {
                requestQuickHelp()
                collapse()
            })
            addView(row1)
            val row2 = LinearLayout(this@EduMateOverlayService).apply {
                gravity = Gravity.CENTER
                orientation = LinearLayout.HORIZONTAL
            }
            row2.addView(makeButton(if (isArabic) "إخفاء" else "Hide") { stopSelf() })
            addView(row2)
        }

        content.addView(speechView)
        content.addView(mascotView)
        content.addView(controlsView)
        // Allow dragging the whole expanded panel, not only the mascot.
        val dragListener = createDragListener()
        content.setOnTouchListener(dragListener)
        overlayView = FrameLayout(this).apply {
            addView(
                content,
                FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                ),
            )
        }
        layoutParams = params
        windowManager?.addView(overlayView, params)
    }

    private fun makeButton(label: String, onClick: () -> Unit): Button =
        Button(this).apply {
            text = label
            textSize = 12f
            isAllCaps = false
            setOnClickListener { onClick() }
        }

    private fun createDragListener(): View.OnTouchListener {
        val touchSlop = ViewConfiguration.get(this).scaledTouchSlop
        var startX = 0
        var startY = 0
        var downRawX = 0f
        var downRawY = 0f
        var moved = false
        return View.OnTouchListener { _, event ->
            val params = layoutParams ?: return@OnTouchListener false
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startX = params.x
                    startY = params.y
                    downRawX = event.rawX
                    downRawY = event.rawY
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downRawX
                    val dy = event.rawY - downRawY
                    if (abs(dx) > touchSlop || abs(dy) > touchSlop) moved = true
                    if (moved) updatePosition(startX + dx.toInt(), startY + dy.toInt())
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (moved) {
                        getSharedPreferences("floating_companion", Context.MODE_PRIVATE)
                            .edit()
                            .putInt(EXTRA_X, params.x)
                            .putInt(EXTRA_Y, params.y)
                            .apply()
                    } else {
                        mascotView?.performClick()
                    }
                    true
                }
                else -> true
            }
        }
    }

    private fun toggleExpanded() {
        expanded = !expanded
        updateContainerStyle()
        speechView?.visibility =
            if (expanded && captionsEnabled) View.VISIBLE else View.GONE
        controlsView?.visibility = if (expanded) View.VISIBLE else View.GONE
        overlayView?.post {
            try {
                layoutParams?.let {
                    val width = resources.displayMetrics.widthPixels
                    val height = resources.displayMetrics.heightPixels
                    it.x = it.x.coerceIn(
                        0,
                        (width - (overlayView?.width ?: 0)).coerceAtLeast(0),
                    )
                    it.y = it.y.coerceIn(
                        0,
                        (height - (overlayView?.height ?: 0)).coerceAtLeast(0),
                    )
                    windowManager?.updateViewLayout(overlayView, it)
                }
            } catch (_: IllegalArgumentException) {
                stopSelf()
            } catch (_: WindowManager.BadTokenException) {
                stopSelf()
            }
        }
    }

    private fun collapse() {
        expanded = false
        updateContainerStyle()
        speechView?.visibility = View.GONE
        controlsView?.visibility = View.GONE
    }

    private fun updateContainerStyle() {
        val content = (overlayView as? FrameLayout)?.getChildAt(0) as? LinearLayout
        if (expanded) {
            content?.background = android.graphics.drawable.GradientDrawable().apply {
                setColor(Color.argb(246, 255, 255, 255))
                cornerRadius = dp(20).toFloat()
                setStroke(dp(2), mascotColor)
            }
            content?.elevation = dp(8).toFloat()
        } else {
            content?.background = null
            content?.elevation = 0f
        }
    }

    private fun updatePosition(x: Int, y: Int) {
        val params = layoutParams ?: return
        val width = resources.displayMetrics.widthPixels
        val height = resources.displayMetrics.heightPixels
        params.x = x.coerceIn(
            0,
            (width - (overlayView?.width ?: dp(104))).coerceAtLeast(0),
        )
        params.y = y.coerceIn(
            0,
            (height - (overlayView?.height ?: dp(120))).coerceAtLeast(0),
        )
        try {
            overlayView?.let { windowManager?.updateViewLayout(it, params) }
        } catch (_: IllegalArgumentException) {
            stopSelf()
        } catch (_: WindowManager.BadTokenException) {
            stopSelf()
        }
    }

    private fun startAnimation() {
        if (!animate || animator != null) return
        animator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 1400
            repeatMode = ValueAnimator.REVERSE
            repeatCount = ValueAnimator.INFINITE
            addUpdateListener { mascotView?.progress = it.animatedValue as Float }
            start()
        }
    }

    private fun openApplication() {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName) ?: return
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        startActivity(launchIntent)
    }

    private fun requestQuickHelp() {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName) ?: return
        launchIntent.action = ACTION_QUICK_HELP
        launchIntent.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP,
        )
        startActivity(launchIntent)
    }

    private fun buildForegroundNotification(): Notification {
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val contentPendingIntent = openIntent?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val stopIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, EduMateOverlayService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("EduMate: رفيق التعلّم")
            .setContentText("مشمش جاهز للمساعدة. يمكنك إخفاء الشخصية من هنا.")
            .setSmallIcon(android.R.drawable.star_on)
            .setContentIntent(contentPendingIntent)
            .setOngoing(true)
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "إخفاء الشخصية",
                stopIntent,
            )
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "رفيق EduMate العائم",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "حالة خدمة الشخصية العائمة"
            }
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        animator?.cancel()
        animator = null
        mascotView = null
        overlayView?.let { view ->
            try {
                windowManager?.removeViewImmediate(view)
            } catch (_: IllegalArgumentException) {
                // The system may already have removed the overlay after permission revocation.
            } catch (_: SecurityException) {
                // Overlay permission may have been revoked while the service was running.
            }
        }
        overlayView = null
        layoutParams = null
        windowManager = null
        isRunning = false
        notifyVisibilityChanged(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        super.onDestroy()
    }
}

private class MascotView(
    context: Context,
    color: Int = Color.rgb(22, 135, 217),
    characterId: String = "adventurer",
    state: String = "idle",
    var animateMotion: Boolean = true,
) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { isFilterBitmap = false }
    private val bitmapCache = HashMap<String, Bitmap?>()

    var mascotColor: Int = color
        set(value) {
            field = value
            invalidate()
        }
    var characterId: String = characterId
        set(value) {
            if (field != value) {
                field = value
                invalidate()
            }
        }
    var characterState: String = state
        set(value) {
            field = value
            invalidate()
        }

    var progress: Float = 0f
        set(value) {
            field = value
            invalidate()
        }

    private fun spriteFolderFor(id: String): String = when (id) {
        "hero" -> "player"
        "lina" -> "female"
        "guard" -> "soldier"
        "adventurer" -> "adventurer"
        else -> "adventurer"
    }

    private fun poseFor(state: String, t: Float): String {
        val phase = ((t % 1f) + 1f) % 1f
        return when (state) {
            "walking" -> if (phase < 0.5f) "walk1" else "walk2"
            "running" -> if (phase < 0.5f) "walk1" else "walk2"
            "talking" -> if (phase < 0.45f) "talk" else "idle"
            "celebrating" -> when {
                phase < 0.28f -> "jump"
                phase < 0.52f -> "cheer1"
                phase < 0.76f -> "cheer2"
                else -> "jump"
            }
            "encouraging" -> if (phase < 0.5f) "talk" else "cheer1"
            "thinking" -> if (phase < 0.5f) "stand" else "idle"
            "pointingLeft", "pointing_left", "pointingRight", "pointing_right" ->
                if (phase < 0.5f) "stand" else "talk"
            "sleeping" -> if (phase < 0.5f) "duck" else "idle"
            else -> if (phase < 0.55f) "idle" else "stand"
        }
    }

    private fun loadPoseBitmap(folder: String, pose: String): Bitmap? {
        val key = "$folder/$pose"
        if (bitmapCache.containsKey(key)) return bitmapCache[key]
        val paths = arrayOf(
            "flutter_assets/assets/characters/$folder/$pose.png",
            "assets/characters/$folder/$pose.png",
        )
        var bmp: Bitmap? = null
        for (path in paths) {
            try {
                context.assets.open(path).use { stream ->
                    bmp = BitmapFactory.decodeStream(stream)
                }
                if (bmp != null) break
            } catch (_: Exception) {
                // try next path
            }
        }
        bitmapCache[key] = bmp
        return bmp
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val folder = spriteFolderFor(characterId)
        val pose = poseFor(characterState, progress)
        val bitmap = loadPoseBitmap(folder, pose) ?: loadPoseBitmap(folder, "idle")
        if (bitmap != null) {
            drawSprite(canvas, bitmap)
        } else {
            drawFallback(canvas)
        }
    }

    private fun drawSprite(canvas: Canvas, bitmap: Bitmap) {
        val scale = resources.displayMetrics.density
        val cx = width / 2f
        val t = progress
        var lift = 0f
        var dx = 0f
        when (characterState) {
            "walking" -> lift = -kotlin.math.abs(kotlin.math.sin(t * Math.PI * 2).toFloat()) * 4f * scale
            "running" -> lift = -kotlin.math.abs(kotlin.math.sin(t * Math.PI * 2).toFloat()) * 7f * scale
            "celebrating" -> lift = -kotlin.math.abs(kotlin.math.sin(t * Math.PI).toFloat()) * 10f * scale
            "talking", "encouraging" -> lift = kotlin.math.sin(t * Math.PI * 2).toFloat() * 1.5f * scale
            "pointingLeft", "pointing_left" -> dx = -2f * scale
            "pointingRight", "pointing_right" -> dx = 2f * scale
            "idle", "thinking", "sleeping" -> lift = kotlin.math.sin(t * Math.PI).toFloat() * 1.5f * scale
        }

        val shadowScale = (1.0f - (kotlin.math.abs(lift) / (height * 0.5f))).coerceIn(0.65f, 1.0f)
        paint.color = Color.argb((55 * (1.2f - (1f - shadowScale))).toInt().coerceIn(20, 60), 18, 50, 79)
        paint.style = Paint.Style.FILL
        val sw = width * 0.38f * shadowScale
        val sh = height * 0.06f
        canvas.drawOval(
            RectF(cx - sw, height * 0.86f, cx + sw, height * 0.86f + sh),
            paint,
        )

        val sizePx = (kotlin.math.min(width, height) * 0.92f).toInt().coerceAtLeast(1)
        val left = (cx - sizePx / 2f + dx).toInt()
        val top = (height * 0.92f - sizePx + lift).toInt()
        val dst = Rect(left, top, left + sizePx, top + sizePx)

        val facingLeft = characterState == "pointingLeft" || characterState == "pointing_left"
        if (facingLeft) {
            canvas.save()
            canvas.scale(-1f, 1f, cx + dx, height / 2f)
            canvas.drawBitmap(bitmap, null, dst, paint)
            canvas.restore()
        } else {
            canvas.drawBitmap(bitmap, null, dst, paint)
        }

        if (characterState == "celebrating") {
            drawSparkles(canvas, cx, t)
        }
    }

    private fun drawSparkles(canvas: Canvas, cx: Float, t: Float) {
        val s = width / 80f
        val pts = arrayOf(
            floatArrayOf(cx - 18f * s, height * 0.18f),
            floatArrayOf(cx + 18f * s, height * 0.16f),
            floatArrayOf(cx, height * 0.06f),
            floatArrayOf(cx - 10f * s, height * 0.30f),
            floatArrayOf(cx + 12f * s, height * 0.28f),
        )
        for (i in pts.indices) {
            val p = (t + i * 0.17f) % 1f
            val r = (2.2f + 2.8f * kotlin.math.sin(p * Math.PI).toFloat()) * s
            val alpha = (90 + (140 * kotlin.math.sin(p * Math.PI)).toInt()).coerceIn(40, 230)
            paint.color = if (i % 2 == 0) Color.argb(alpha, 255, 215, 64) else Color.argb(alpha, Color.red(mascotColor), Color.green(mascotColor), Color.blue(mascotColor))
            canvas.drawCircle(pts[i][0], pts[i][1], r, paint)
        }
    }

    private fun drawFallback(canvas: Canvas) {
        val scale = resources.displayMetrics.density
        val cx = width / 2f
        val cy = height / 2f
        val radius = width * 0.34f
        val lift = kotlin.math.sin(progress * Math.PI).toFloat() * 3f * scale

        paint.color = Color.argb(35, 18, 50, 79)
        paint.style = Paint.Style.FILL
        canvas.drawOval(
            cx - radius * 0.85f,
            height * 0.88f,
            cx + radius * 0.85f,
            height * 0.96f,
            paint,
        )

        paint.shader = RadialGradient(
            cx - radius * 0.25f,
            cy - radius * 0.35f - lift,
            radius * 1.6f,
            intArrayOf(Color.rgb(164, 222, 255), mascotColor),
            null,
            Shader.TileMode.CLAMP,
        )
        canvas.drawCircle(cx, cy - lift, radius, paint)
        paint.shader = null
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 2.5f * scale
        paint.color = Color.rgb(7, 90, 158)
        canvas.drawCircle(cx, cy - lift, radius, paint)
        paint.style = Paint.Style.FILL

        val eyeY = cy - radius * 0.16f - lift
        val eyeOffset = radius * 0.32f
        val blinking =
            animateMotion && (progress < 0.035f || progress > 0.965f)
        val eyeHalfHeight = if (blinking) 2f * scale else 9f * scale
        paint.color = Color.WHITE
        canvas.drawOval(cx - eyeOffset - 7f * scale, eyeY - eyeHalfHeight,
            cx - eyeOffset + 7f * scale, eyeY + eyeHalfHeight, paint)
        canvas.drawOval(cx + eyeOffset - 7f * scale, eyeY - eyeHalfHeight,
            cx + eyeOffset + 7f * scale, eyeY + eyeHalfHeight, paint)
        if (!blinking) {
            paint.color = Color.rgb(22, 50, 79)
            canvas.drawCircle(cx - eyeOffset + 1f * scale, eyeY, 4f * scale, paint)
            canvas.drawCircle(cx + eyeOffset + 1f * scale, eyeY, 4f * scale, paint)
        }
        paint.color = Color.rgb(255, 138, 128)
        canvas.drawCircle(cx - radius * 0.52f, cy + radius * 0.22f - lift,
            radius * 0.13f, paint)
        canvas.drawCircle(cx + radius * 0.52f, cy + radius * 0.22f - lift,
            radius * 0.13f, paint)
        paint.color = Color.rgb(136, 14, 79)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 2.5f * scale
        val smile = android.graphics.Path().apply {
            moveTo(cx - 10f * scale, cy + radius * 0.32f - lift)
            val smileHeight = if (characterState == "celebrating") 0.6f else 0.52f
            quadTo(cx, cy + radius * smileHeight - lift, cx + 10f * scale, cy + radius * 0.32f - lift)
        }
        canvas.drawPath(smile, paint)
        paint.style = Paint.Style.FILL
    }
}
