package com.lbm.dealer_unlock_bridge

import android.app.Activity
import android.app.Application
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.PixelFormat
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.WindowManager

import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterTextureView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class DealerUnlockBridgePlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler {

    private lateinit var context: Context
    private lateinit var channel: MethodChannel

    private var screenReceiver: BroadcastReceiver? = null

    private val handler = Handler(Looper.getMainLooper())

    private var unlockDispatched = false

    companion object {

        private const val TAG = "DEALER_UNLOCK"

        private const val CHANNEL =
            "solufine/dealer_unlock"

        private const val PREFS =
            "dealer_unlock_preferences"

        private const val NOTIFICATION_CHANNEL =
            "nearby_dealer_alerts"

        private const val NOTIFICATION_ID = 8001

        private val resumedActivities =
            mutableSetOf<Activity>()

        private var lifecycleRegistered = false

        private var shownThisUnlock = false

        private var popupView: FlutterView? = null
        private var popupEngine: FlutterEngine? = null

        private var popupManager: WindowManager? = null

        private fun removePopup() {

            try {

                popupView?.let {
                    popupManager?.removeView(it)
                }

            } catch (e: Exception) {

                Log.e(TAG, "Remove popup error", e)

            } finally {

                popupView?.detachFromFlutterEngine()
                popupView = null
                popupEngine?.destroy()
                popupEngine = null
                popupManager = null
            }
        }
    }

    // ============================================
    // FLUTTER PLUGIN REGISTRATION
    // ============================================



   override fun onAttachedToEngine(
    binding: FlutterPlugin.FlutterPluginBinding
) {
    context = binding.applicationContext

    channel = MethodChannel(
        binding.binaryMessenger,
        CHANNEL
    )

    channel.setMethodCallHandler(this)

    registerActivityLifecycle()

    createNotificationChannel()

    Log.d(
        TAG,
        "DEALER PLUGIN ATTACHED TO ENGINE | " +
        "PID: ${android.os.Process.myPid()} | " +
        "Messenger: ${System.identityHashCode(binding.binaryMessenger)}"
    )
}

override fun onDetachedFromEngine(
    binding: FlutterPlugin.FlutterPluginBinding
) {
    stopListening()

    channel.setMethodCallHandler(null)

    Log.d(
        TAG,
        "DEALER PLUGIN DETACHED FROM ENGINE | " +
        "Messenger: ${System.identityHashCode(binding.binaryMessenger)}"
    )
}




    // ============================================
    // SHARED PREFERENCES
    // ============================================

    private fun prefs() =
        context.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        )

    // ============================================
    // ACTIVITY LIFECYCLE
    // ============================================

    private fun registerActivityLifecycle() {

        if (lifecycleRegistered) return

        val application = context as Application

        application.registerActivityLifecycleCallbacks(

            object : Application.ActivityLifecycleCallbacks {

                override fun onActivityResumed(
                    activity: Activity
                ) {

                    resumedActivities.add(activity)

                    removePopup()

                    Log.d(TAG, "APPLICATION FOREGROUND")
                }

                override fun onActivityPaused(
                    activity: Activity
                ) {

                    resumedActivities.remove(activity)

                    Log.d(TAG, "ACTIVITY PAUSED")
                }

                override fun onActivityStopped(
                    activity: Activity
                ) {

                    resumedActivities.remove(activity)
                }

                override fun onActivityDestroyed(
                    activity: Activity
                ) {

                    resumedActivities.remove(activity)
                }

                override fun onActivityCreated(
                    activity: Activity,
                    state: Bundle?
                ) {}

                override fun onActivityStarted(
                    activity: Activity
                ) {}

                override fun onActivitySaveInstanceState(
                    activity: Activity,
                    state: Bundle
                ) {}
            }
        )

        lifecycleRegistered = true
    }

    // ============================================
    // METHOD CHANNEL
    // ============================================

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result
    ) {

        try {

            when (call.method) {

                "hasPermission" -> {

                    result.success(
                        Settings.canDrawOverlays(context)
                    )
                }

                "enableOverlay" -> {

                    val userId =
                        call.argument<String>("userId") ?: ""

                    if (userId.isBlank() || userId == "0") {

                        result.success(false)
                        return
                    }

                    prefs().edit()
                        .putString("enabled_user", userId)
                        .apply()

                    if (!Settings.canDrawOverlays(context)) {

                        if (call.argument<Boolean>("requestPermission") == false) {
                            result.success(false)
                            return
                        }
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse(
                                "package:${context.packageName}"
                            )
                        )

                        intent.addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK
                        )

                        context.startActivity(intent)
                    }

                    result.success(true)
                }

                "disableOverlay" -> {

                    prefs().edit()
                        .remove("enabled_user")
                        .remove("open_dealer_user")
                        .remove("open_dealer_time")
                        .apply()

                    removePopup()

                    result.success(true)
                }

                "startListening" -> {

                    startListening()

                    result.success(true)
                }

                "stopListening" -> {

                    stopListening()

                    result.success(true)
                }

                "isDeviceUnlocked" -> {

                    result.success(isDeviceUnlocked())
                }

                "canShowOverlay" -> {

                    val userId =
                        call.argument<String>("userId") ?: ""

                    result.success(
                        canShowOverlay(userId)
                    )
                }

                "showDealerOverlay" -> {

                    val dealerCount =
                        call.argument<Int>("dealerCount") ?: 0

                    val userId =
                        call.argument<String>("userId") ?: ""

                    result.success(
                        showDealerOverlay(call.arguments,
                            dealerCount,
                            userId
                        )
                    )
                }

                "showDealerNotification" -> {

                    val dealerCount =
                        call.argument<Int>("dealerCount") ?: 0

                    result.success(
                        showDealerNotification(dealerCount)
                    )
                }

                "cancelDealerNotification" -> {

                    cancelDealerNotification()

                    result.success(true)
                }

                "areNotificationsEnabled" -> {

                    result.success(
                        areNotificationsEnabled()
                    )
                }

                "consumeOpenRequest" -> {

                    val userId =
                        call.argument<String>("userId") ?: ""

                    val savedUser =
                        prefs().getString(
                            "open_dealer_user",
                            ""
                        )

                    val savedTime =
                        prefs().getLong(
                            "open_dealer_time",
                            0L
                        )

                    val elapsed =
                        System.currentTimeMillis() - savedTime

                    val valid =
                        userId.isNotBlank() &&
                        savedUser == userId &&
                        elapsed in 0L..120000L

                    prefs().edit()
                        .remove("open_dealer_user")
                        .remove("open_dealer_time")
                        .apply()

                    result.success(valid)
                }

                "clearOpenRequest" -> {

                    prefs().edit()
                        .remove("open_dealer_user")
                        .remove("open_dealer_time")
                        .apply()

                    removePopup()

                    result.success(true)
                }

                else -> result.notImplemented()
            }

        } catch (e: Exception) {

            Log.e(TAG, "METHOD CHANNEL ERROR", e)

            result.error(
                "DEALER_UNLOCK_ERROR",
                e.message,
                null
            )
        }
    }

    // ============================================
    // CHECK DEVICE SCREEN STATUS
    // ============================================

    private fun isDeviceUnlocked(): Boolean {

        val keyguard =
            context.getSystemService(
                Context.KEYGUARD_SERVICE
            ) as KeyguardManager

        val power =
            context.getSystemService(
                Context.POWER_SERVICE
            ) as PowerManager

        return power.isInteractive &&
            !keyguard.isKeyguardLocked
    }

    // ============================================
    // DISPATCH UNLOCK EVENT
    // Prevent duplicate unlock calls
    // ============================================

    private val unlockRunnable = Runnable {

        if (
            screenReceiver != null &&
            !unlockDispatched &&
            isDeviceUnlocked()
        ) {

            unlockDispatched = true
            cancelDealerNotification()

            Log.d(TAG, "SCREEN UNLOCKED")

            channel.invokeMethod(
                "onScreenUnlocked",
                null
            )
        }
    }

    private fun scheduleUnlockCheck() {

        handler.removeCallbacks(unlockRunnable)

        handler.postDelayed(
            unlockRunnable,
            500L
        )
    }

    // ============================================
    // START SCREEN RECEIVER
    // ============================================

    private fun startListening() {

        if (screenReceiver != null) return

        unlockDispatched = isDeviceUnlocked()

        val receiver = object : BroadcastReceiver() {

            override fun onReceive(
                receiverContext: Context,
                intent: Intent
            ) {

                Log.d(
                    TAG,
                    "BROADCAST: ${intent.action}"
                )

                when (intent.action) {

                    Intent.ACTION_SCREEN_OFF -> {

                        handler.removeCallbacks(
                            unlockRunnable
                        )

                        unlockDispatched = false
                        shownThisUnlock = false

                        removePopup()

                        Log.d(TAG, "SCREEN LOCKED")

                        channel.invokeMethod(
                            "onScreenLocked",
                            null
                        )
                    }

                    Intent.ACTION_SCREEN_ON -> {

                        Log.d(TAG, "SCREEN ON")

                        // Handles devices that do not
                        // have a PIN or pattern lock.

                        scheduleUnlockCheck()
                    }

                    Intent.ACTION_USER_PRESENT -> {

                        Log.d(TAG, "USER PRESENT")

                        // Handles PIN, pattern, face
                        // and fingerprint unlock.

                        scheduleUnlockCheck()
                    }
                }
            }
        }

        val filter = IntentFilter().apply {

            addAction(Intent.ACTION_SCREEN_OFF)

            addAction(Intent.ACTION_SCREEN_ON)

            addAction(Intent.ACTION_USER_PRESENT)
        }

        if (Build.VERSION.SDK_INT >= 33) {

            context.registerReceiver(
                receiver,
                filter,
                Context.RECEIVER_EXPORTED
            )

        } else {

            context.registerReceiver(
                receiver,
                filter
            )
        }

        screenReceiver = receiver

        Log.d(TAG, "SCREEN RECEIVER REGISTERED")
    }

    // ============================================
    // STOP SCREEN RECEIVER
    // ============================================

    private fun stopListening() {

        handler.removeCallbacks(unlockRunnable)

        val receiver = screenReceiver ?: return

        try {

            context.unregisterReceiver(receiver)

        } catch (e: Exception) {

            Log.e(TAG, "RECEIVER STOP ERROR", e)

        } finally {

            screenReceiver = null

            removePopup()

            Log.d(TAG, "SCREEN RECEIVER STOPPED")
        }
    }

    // ============================================
    // NOTIFICATION CHANNEL
    // ============================================

    private fun createNotificationChannel() {

        if (Build.VERSION.SDK_INT >= 26) {

            val manager =
                context.getSystemService(
                    Context.NOTIFICATION_SERVICE
                ) as NotificationManager

            val notificationChannel =
                NotificationChannel(
                    NOTIFICATION_CHANNEL,
                    "Nearby Dealer Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                )

            notificationChannel.description =
                "Notification when nearby dealers are available"

            notificationChannel.lockscreenVisibility =
                Notification.VISIBILITY_PUBLIC

            notificationChannel.enableVibration(true)

            manager.createNotificationChannel(
                notificationChannel
            )

            Log.d(TAG, "NOTIFICATION CHANNEL CREATED")
        }
    }

    // ============================================
    // CHECK NOTIFICATION PERMISSION
    // ============================================

    private fun areNotificationsEnabled(): Boolean {

        val manager =
            context.getSystemService(
                Context.NOTIFICATION_SERVICE
            ) as NotificationManager

        if (Build.VERSION.SDK_INT >= 33) {

            if (
                context.checkSelfPermission(
                    android.Manifest.permission.POST_NOTIFICATIONS
                ) != PackageManager.PERMISSION_GRANTED
            ) {

                Log.d(
                    TAG,
                    "POST NOTIFICATION PERMISSION DENIED"
                )

                return false
            }
        }

        if (
            Build.VERSION.SDK_INT >= 24 &&
            !manager.areNotificationsEnabled()
        ) {

            return false
        }

        if (Build.VERSION.SDK_INT >= 26) {

            val notificationChannel =
                manager.getNotificationChannel(
                    NOTIFICATION_CHANNEL
                )

            if (
                notificationChannel != null &&
                notificationChannel.importance ==
                NotificationManager.IMPORTANCE_NONE
            ) {

                Log.d(TAG, "NOTIFICATION CHANNEL BLOCKED")

                return false
            }
        }

        return true
    }

    // ============================================
    // SHOW LOCK SCREEN NOTIFICATION
    // ============================================

    private fun showDealerNotification(
        dealerCount: Int
    ): Boolean {

        if (isDeviceUnlocked()) return false

        if (dealerCount <= 0) {

            cancelDealerNotification()

            return false
        }

        createNotificationChannel()

        if (!areNotificationsEnabled()) {

            Log.d(TAG, "NOTIFICATION PERMISSION MISSING")

            return false
        }

        val manager =
            context.getSystemService(
                Context.NOTIFICATION_SERVICE
            ) as NotificationManager

        val launchIntent =
            context.packageManager
                .getLaunchIntentForPackage(
                    context.packageName
                )

        if (launchIntent == null) return false

        launchIntent.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
            Intent.FLAG_ACTIVITY_SINGLE_TOP
        )

        val pendingIntent =
            PendingIntent.getActivity(
                context,
                NOTIFICATION_ID,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

        val message =
            if (dealerCount == 1) {
                "1 dealer is available near your location."
            } else {
                "$dealerCount dealers are available near your location."
            }

        val builder =
            if (Build.VERSION.SDK_INT >= 26) {

                Notification.Builder(
                    context,
                    NOTIFICATION_CHANNEL
                )

            } else {

                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

        builder
            .setSmallIcon(
                android.R.drawable.ic_dialog_info
            )
            .setColor(0xFF087E53.toInt())
            .setOnlyAlertOnce(true)
            .setContentTitle("Nearby Dealer Alert")
            .setContentText(message)
            .setStyle(
                Notification.BigTextStyle()
                    .bigText(message)
            )
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setShowWhen(true)
            .setVisibility(
                Notification.VISIBILITY_PUBLIC
            )
            .setCategory(
                Notification.CATEGORY_REMINDER
            )

        if (Build.VERSION.SDK_INT < 26) {

            @Suppress("DEPRECATION")
            builder
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }

        return try {

            manager.notify(
                NOTIFICATION_ID,
                builder.build()
            )

            Log.d(
                TAG,
                "NOTIFICATION DISPLAY REQUEST: $dealerCount DEALERS"
            )

            true

        } catch (e: Exception) {

            Log.e(TAG, "NOTIFICATION DISPLAY ERROR", e)

            false
        }
    }

    // ============================================
    // CANCEL DEALER NOTIFICATION
    // ============================================

    private fun cancelDealerNotification() {

        val manager =
            context.getSystemService(
                Context.NOTIFICATION_SERVICE
            ) as NotificationManager

        manager.cancel(NOTIFICATION_ID)

        Log.d(TAG, "DEALER NOTIFICATION CANCELLED")
    }

    // ============================================
    // CHECK NATIVE POPUP CONDITIONS
    // ============================================

    private fun canShowOverlay(
        userId: String
    ): Boolean {

        if (Build.VERSION.SDK_INT < 26) {

            return false
        }

        if (userId.isBlank() || userId == "0") {

            return false
        }

        val enabledUser =
            prefs().getString("enabled_user", "")

        if (enabledUser != userId) {

            Log.d(TAG, "OVERLAY NOT ENABLED FOR USER")

            return false
        }

        if (!Settings.canDrawOverlays(context)) {

            Log.d(TAG, "OVERLAY PERMISSION DENIED")

            return false
        }

        if (!isDeviceUnlocked()) {

            Log.d(TAG, "DEVICE STILL LOCKED")

            return false
        }

        if (resumedActivities.isNotEmpty()) {

            Log.d(TAG, "APP FOREGROUND - USE FLUTTER DIALOG")

            return false
        }

        if (shownThisUnlock || popupView != null) {

            Log.d(TAG, "POPUP ALREADY DISPLAYED")

            return false
        }

        return true
    }

    // ============================================
    // The overlay owns its engine so closing the app activity cannot
    // detach the dialog or interfere with the caller ID overlay.
    private fun showDealerOverlay(alert: Any?, dealerCount: Int, userId: String): Boolean {
        if (dealerCount <= 0 || !canShowOverlay(userId)) return false

        return try {
            val manager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val engine = FlutterEngine(context, null, false)
            popupEngine = engine
            val texture = FlutterTextureView(context).apply { isOpaque = false }
            val view = FlutterView(context, texture)
            popupView = view
            popupManager = manager
            val actions = MethodChannel(engine.dartExecutor.binaryMessenger, "solufine/dealer_dialog")
            actions.setMethodCallHandler { call, result ->
                if (call.method == "askLater" && popupEngine === engine) {
                    // The overlay engine has no plugins. Save through the monitoring engine.
                    channel.invokeMethod("askLater", alert, result)
                } else if (call.method != "finish") {
                    result.notImplemented()
                } else {
                    val open = call.arguments == true
                    result.success(null)
                    handler.post {
                        if (popupEngine === engine) {
                            if (open) openDealerList(userId)
                            if (popupEngine === engine) removePopup()
                        }
                    }
                }
            }

            view.attachToFlutterEngine(engine)
            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
                PixelFormat.TRANSLUCENT
            )
            manager.addView(view, params)
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                    "dealerDialogMain"
                ),
                listOf(dealerCount.toString(), (alert as? Map<*, *>)?.get("themeId") as? String ?: "")
            )
            engine.lifecycleChannel.appIsResumed()
            shownThisUnlock = true
            cancelDealerNotification()
            true
        } catch (e: Exception) {
            removePopup()
            Log.e(TAG, "POPUP DISPLAY ERROR", e)
            false
        }
    }
    // OPEN APPLICATION AND DEALER LIST
    // ============================================

    private fun openDealerList(
        userId: String
    ) {

        val enabledUser =
            prefs().getString("enabled_user", "")

        if (enabledUser != userId) {

            removePopup()

            return
        }

        val intent =
            context.packageManager
                .getLaunchIntentForPackage(
                    context.packageName
                ) ?: return

        prefs().edit()
            .putString(
                "open_dealer_user",
                userId
            )
            .putLong(
                "open_dealer_time",
                System.currentTimeMillis()
            )
            .commit()

        intent.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
            Intent.FLAG_ACTIVITY_SINGLE_TOP
        )

        try {

            context.startActivity(intent)

            removePopup()

            Log.d(TAG, "OPEN DEALER LIST REQUEST")

        } catch (e: Exception) {

            prefs().edit()
                .remove("open_dealer_user")
                .remove("open_dealer_time")
                .apply()

            Log.e(TAG, "OPEN APPLICATION ERROR", e)
        }
    }
}