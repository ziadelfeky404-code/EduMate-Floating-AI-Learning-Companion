package com.example.edumate_app

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.DisplayMetrics
import android.view.WindowManager
import com.edumate.app.overlay.EduMateOverlayService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private val channelName = "com.edumate.app/overlay"
    private val screenCaptureChannelName = "com.edumate.app/screen_capture"
    private val requestScreenCapture = 9001

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingScreenCaptureResult: MethodChannel.Result? = null
    private var overlayChannel: MethodChannel? = null
    private var screenCaptureChannel: MethodChannel? = null
    private var visibilityReceiverRegistered = false
    private var pendingQuickHelp = false

    private val visibilityReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            overlayChannel?.invokeMethod(
                "overlayVisibilityChanged",
                intent?.getBooleanExtra("visible", false) ?: false,
            )
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter(EduMateOverlayService.ACTION_VISIBILITY_CHANGED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(visibilityReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(visibilityReceiver, filter)
        }
        visibilityReceiverRegistered = true
        handleOverlayIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleOverlayIntent(intent)
    }

    private fun handleOverlayIntent(intent: Intent?) {
        if (intent?.action == EduMateOverlayService.ACTION_QUICK_HELP) {
            if (overlayChannel != null) {
                overlayChannel?.invokeMethod("overlayQuickHelp", null)
            } else {
                pendingQuickHelp = true
            }
            intent.action = Intent.ACTION_MAIN
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        screenCaptureChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            screenCaptureChannelName,
        )
        screenCaptureChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "captureScreen" -> requestScreenCapture(result)
                else -> result.notImplemented()
            }
        }

        overlayChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        overlayChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasOverlayPermission" -> result.success(hasOverlayPermission())
                "requestOverlayPermission" -> {
                    if (hasOverlayPermission()) {
                        result.success(true)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        pendingPermissionResult = result
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    } else {
                        result.success(true)
                    }
                }
                "startOverlay" -> {
                    if (!hasOverlayPermission()) {
                        result.success(false)
                    } else {
                        try {
                            val intent = overlayStartIntent(call)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                            result.success(true)
                        } catch (error: RuntimeException) {
                            result.error("OVERLAY_START_FAILED", error.message, null)
                        }
                    }
                }
                "stopOverlay", "hideOverlay" -> {
                    stopOverlay()
                    result.success(null)
                }
                "showOverlay" -> {
                    if (!hasOverlayPermission()) {
                        result.success(false)
                    } else {
                        try {
                            val intent = overlayStartIntent(call)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                            result.success(true)
                        } catch (error: RuntimeException) {
                            result.error("OVERLAY_START_FAILED", error.message, null)
                        }
                    }
                }
                "isOverlayVisible" -> {
                    val permitted = hasOverlayPermission()
                    if (!permitted) stopOverlay()
                    result.success(permitted && EduMateOverlayService.isRunning)
                }
                "updateCharacter" -> {
                    if (EduMateOverlayService.isRunning) {
                        val intent = overlayStartIntent(call)
                            .setAction(EduMateOverlayService.ACTION_UPDATE)
                            .putExtra(
                                EduMateOverlayService.EXTRA_STATE,
                                call.argument<String>("state") ?: "idle",
                            )
                            .putExtra(
                                EduMateOverlayService.EXTRA_SPEECH,
                                call.argument<String>("speech") ?: "",
                            )
                        try {
                            startService(intent)
                        } catch (error: RuntimeException) {
                            result.error("OVERLAY_UPDATE_FAILED", error.message, null)
                            return@setMethodCallHandler
                        }
                    }
                    result.success(null)
                }
                "setOverlayPosition" -> {
                    val x = call.argument<Int>("x")
                    val y = call.argument<Int>("y")
                    if (x == null || y == null) {
                        result.error("INVALID_POSITION", "x and y are required", null)
                    } else {
                        val density = resources.displayMetrics.density
                        val screenX = (x * density).toInt()
                        val screenY = (y * density).toInt()
                        if (EduMateOverlayService.isRunning) {
                            val intent = Intent(this, EduMateOverlayService::class.java)
                                .setAction(EduMateOverlayService.ACTION_SET_POSITION)
                                .putExtra(EduMateOverlayService.EXTRA_X, screenX)
                                .putExtra(EduMateOverlayService.EXTRA_Y, screenY)
                            try {
                                startService(intent)
                            } catch (error: RuntimeException) {
                                result.error("OVERLAY_POSITION_FAILED", error.message, null)
                                return@setMethodCallHandler
                            }
                        } else {
                            getSharedPreferences("floating_companion", MODE_PRIVATE)
                                .edit()
                                .putInt(EduMateOverlayService.EXTRA_X, screenX)
                                .putInt(EduMateOverlayService.EXTRA_Y, screenY)
                                .apply()
                        }
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        if (pendingQuickHelp) {
            pendingQuickHelp = false
            overlayChannel?.invokeMethod("overlayQuickHelp", null)
        }
    }

    private fun requestScreenCapture(result: MethodChannel.Result) {
        if (pendingScreenCaptureResult != null) {
            result.error("BUSY", "Screen capture is already in progress.", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) {
            result.error(
                "UNSUPPORTED",
                "Screen capture requires Android 5.0 or newer.",
                null,
            )
            return
        }
        pendingScreenCaptureResult = result
        try {
            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            @Suppress("DEPRECATION")
            startActivityForResult(manager.createScreenCaptureIntent(), requestScreenCapture)
        } catch (error: Exception) {
            pendingScreenCaptureResult = null
            result.error("CAPTURE_FAILED", error.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == requestScreenCapture) {
            val result = pendingScreenCaptureResult
            pendingScreenCaptureResult = null
            if (result == null) return
            if (resultCode != Activity.RESULT_OK || data == null) {
                result.error("CANCELLED", "Screen capture was cancelled by the user.", null)
                return
            }
            captureScreen(resultCode, data, result)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun captureScreen(resultCode: Int, data: Intent, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) {
            result.error("UNSUPPORTED", "Screen capture requires Android 5.0 or newer.", null)
            return
        }

        val metrics = DisplayMetrics()
        val windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windowManager.currentWindowMetrics.bounds
            metrics.widthPixels = bounds.width()
            metrics.heightPixels = bounds.height()
            metrics.densityDpi = resources.displayMetrics.densityDpi
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.getRealMetrics(metrics)
        }
        val width = metrics.widthPixels.coerceAtLeast(1)
        val height = metrics.heightPixels.coerceAtLeast(1)
        val density = metrics.densityDpi

        var imageReader: ImageReader? = null
        var virtualDisplay: VirtualDisplay? = null
        var projection: MediaProjection? = null
        val handler = Handler(Looper.getMainLooper())
        var finished = false

        fun finishWithError(code: String, message: String?) {
            if (finished) return
            finished = true
            try {
                virtualDisplay?.release()
            } catch (_: Exception) {}
            try {
                imageReader?.close()
            } catch (_: Exception) {}
            try {
                projection?.stop()
            } catch (_: Exception) {}
            runOnUiThread { result.error(code, message, null) }
        }

        fun finishWithBytes(bytes: ByteArray) {
            if (finished) return
            finished = true
            try {
                virtualDisplay?.release()
            } catch (_: Exception) {}
            try {
                imageReader?.close()
            } catch (_: Exception) {}
            try {
                projection?.stop()
            } catch (_: Exception) {}
            runOnUiThread { result.success(bytes) }
        }

        try {
            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val mp = manager.getMediaProjection(resultCode, data)
            val ir = ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 2)
            if (mp == null) {
                ir.close()
                finishWithError("CAPTURE_FAILED", "Could not start screen capture.")
                return
            }
            projection = mp
            imageReader = ir

            mp.registerCallback(object : MediaProjection.Callback() {
                override fun onStop() {
                    if (!finished) {
                        finishWithError(
                            "CAPTURE_STOPPED",
                            "Screen capture was stopped by the system before an image was captured.",
                        )
                    }
                }
            }, handler)

            ir.setOnImageAvailableListener({ reader ->
                if (finished) return@setOnImageAvailableListener
                var image: Image? = null
                try {
                    image = reader.acquireLatestImage() ?: return@setOnImageAvailableListener
                    val bitmap = imageToBitmap(image, width, height)
                    val stream = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
                    bitmap.recycle()
                    val bytes = stream.toByteArray()
                    if (bytes.isEmpty()) {
                        finishWithError("CAPTURE_FAILED", "Captured image was empty.")
                    } else {
                        finishWithBytes(bytes)
                    }
                } catch (error: Exception) {
                    finishWithError("CAPTURE_FAILED", error.message)
                } finally {
                    try {
                        image?.close()
                    } catch (_: Exception) {}
                }
            }, handler)

            virtualDisplay = mp.createVirtualDisplay(
                "EduMateScreenCapture",
                width,
                height,
                density,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                ir.surface,
                null,
                handler,
            )

            handler.postDelayed({
                if (!finished) {
                    finishWithError(
                        "TIMEOUT",
                        "Screen capture timed out. Try again or upload an image/PDF instead.",
                    )
                }
            }, 7000)
        } catch (error: SecurityException) {
            finishWithError(
                "PERMISSION_DENIED",
                "Screen capture is not allowed on this device/version. Upload an image or PDF instead.",
            )
        } catch (error: Exception) {
            finishWithError("CAPTURE_FAILED", error.message)
        }
    }

    private fun imageToBitmap(image: Image, width: Int, height: Int): Bitmap {
        val plane = image.planes[0]
        val buffer: ByteBuffer = plane.buffer
        val pixelStride = plane.pixelStride
        val rowStride = plane.rowStride
        val rowPadding = rowStride - pixelStride * width
        val bitmapWidth = width + rowPadding / pixelStride
        val bitmap = Bitmap.createBitmap(bitmapWidth, height, Bitmap.Config.ARGB_8888)
        bitmap.copyPixelsFromBuffer(buffer)
        return if (bitmapWidth == width) {
            bitmap
        } else {
            val cropped = Bitmap.createBitmap(bitmap, 0, 0, width, height)
            bitmap.recycle()
            cropped
        }
    }

    override fun onResume() {
        super.onResume()
        pendingPermissionResult?.let { result ->
            pendingPermissionResult = null
            result.success(hasOverlayPermission())
        }
    }

    override fun onDestroy() {
        pendingPermissionResult?.error(
            "ACTIVITY_DESTROYED",
            "The activity closed before the overlay permission result was returned.",
            null,
        )
        pendingPermissionResult = null
        pendingScreenCaptureResult?.error(
            "ACTIVITY_DESTROYED",
            "The activity closed before screen capture completed.",
            null,
        )
        pendingScreenCaptureResult = null
        if (visibilityReceiverRegistered) {
            unregisterReceiver(visibilityReceiver)
            visibilityReceiverRegistered = false
        }
        overlayChannel?.setMethodCallHandler(null)
        overlayChannel = null
        screenCaptureChannel?.setMethodCallHandler(null)
        screenCaptureChannel = null
        super.onDestroy()
    }

    private fun stopOverlay() {
        stopService(Intent(this, EduMateOverlayService::class.java))
    }

    private fun overlayStartIntent(call: MethodCall): Intent {
        val color = call.argument<Number>("mascotColor")?.toLong()?.toInt()
            ?: android.graphics.Color.rgb(22, 135, 217)
        return Intent(this, EduMateOverlayService::class.java)
            .setAction(EduMateOverlayService.ACTION_START)
            .putExtra(
                EduMateOverlayService.EXTRA_MASCOT_NAME,
                call.argument<String>("mascotName") ?: "مشمش",
            )
            .putExtra(EduMateOverlayService.EXTRA_MASCOT_COLOR, color)
            .putExtra(
                EduMateOverlayService.EXTRA_CHARACTER_ID,
                call.argument<String>("characterId") ?: "adventurer",
            )
            .putExtra(
                EduMateOverlayService.EXTRA_CAPTIONS,
                call.argument<Boolean>("captionsEnabled") ?: true,
            )
            .putExtra(
                EduMateOverlayService.EXTRA_IS_ARABIC,
                call.argument<Boolean>("isArabic") ?: true,
            )
            .putExtra(
                EduMateOverlayService.EXTRA_ANIMATE,
                call.argument<Boolean>("animate") ?: true,
            )
            .putExtra(
                EduMateOverlayService.EXTRA_STATE,
                call.argument<String>("state") ?: "idle",
            )
            .putExtra(
                EduMateOverlayService.EXTRA_SPEECH,
                call.argument<String>("speech") ?: "",
            )
            .putExtra(
                EduMateOverlayService.EXTRA_OPACITY,
                call.argument<Double>("opacity")?.toFloat() ?: 0.88f,
            )
    }

    private fun hasOverlayPermission(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
    }
}
