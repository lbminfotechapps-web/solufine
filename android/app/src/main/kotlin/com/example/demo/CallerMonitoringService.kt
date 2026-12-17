package com.lbm.solufine

import android.Manifest
import android.annotation.TargetApi
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.IBinder
import android.telecom.Call
import android.telecom.CallScreeningService
import android.telephony.PhoneStateListener
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager
import android.util.Log
import io.flutter.plugin.common.EventChannel

// ============================================================
// NATIVE TO FLUTTER EVENTS
// ============================================================

object CallerNativeEvents : EventChannel.StreamHandler {

    private const val TAG = "CALLER_MONITOR"

    private var eventSink: EventChannel.EventSink? = null

    private var lastStateEvent: Map<String, Any>? = null

    private var pendingScreenedEvent: Map<String, Any>? = null

    override fun onListen(
        arguments: Any?,
        events: EventChannel.EventSink?
    ) {
        eventSink = events

        Log.d(TAG, "Flutter listener connected")

        if (!CallerMonitoringService.isRunning) {
            return
        }

        val now = System.currentTimeMillis()

        val pending = pendingScreenedEvent

        pendingScreenedEvent = null

        val state = lastStateEvent

        val replayEvents = mutableListOf<Map<String, Any>>()

        if (pending != null) {

            val timestamp =
                pending["timestamp"] as? Long ?: 0L

            if (now - timestamp in 0L..15000L) {
                replayEvents.add(pending)
            }
        }

        if (state != null &&
            state["status"] != "CALL_ENDED") {

            replayEvents.add(state)
        }

        replayEvents.sortedBy {
            it["timestamp"] as? Long ?: 0L
        }.forEach {
            eventSink?.success(it)
        }
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null

        Log.d(TAG, "Flutter listener disconnected")
    }

    fun send(status: String) {

        val event = mapOf<String, Any>(
            "type" to "state",
            "status" to status,
            "timestamp" to System.currentTimeMillis()
        )

        if (status == "CALL_ENDED" &&
            lastStateEvent?.get("status") != "CALL_ENDED") {

            pendingScreenedEvent = null
        }

        lastStateEvent = event

        eventSink?.success(event)

        Log.d(
            TAG,
            "State: $status, listener: ${eventSink != null}"
        )
    }

    fun sendScreened(
        number: String,
        direction: String,
        timestamp: Long
    ) {

        val event = mapOf<String, Any>(
            "type" to "screened",
            "number" to number,
            "direction" to direction,
            "timestamp" to timestamp
        )

        val sink = eventSink

        if (sink != null) {

            sink.success(event)

        } else {

            // Preserve a recent event while Flutter connects.

            pendingScreenedEvent = event
        }

        Log.d(
            TAG,
            "SCREENED direction: $direction"
        )

        Log.d(
            TAG,
            "SCREENED number available: ${number.isNotEmpty()}"
        )

        Log.d(
            TAG,
            "SCREENED Flutter connected: ${sink != null}"
        )
    }

    fun reset() {
        lastStateEvent = null
        pendingScreenedEvent = null
    }
}

// ============================================================
// FOREGROUND PHONE STATE MONITORING
// ============================================================

@Suppress("DEPRECATION")
class CallerMonitoringService : Service() {

    companion object {

        private const val TAG = "CALLER_MONITOR"

        private const val CHANNEL_ID =
            "solufine_caller_monitor"

        private const val NOTIFICATION_ID = 902

        @Volatile
        var isRunning = false
            private set
    }

    private var telephonyManager: TelephonyManager? = null

    private var modernCallback: TelephonyCallback? = null

    private var legacyListener: PhoneStateListener? = null

    private var lastState = -1

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()

        telephonyManager = getSystemService(
            TELEPHONY_SERVICE
        ) as TelephonyManager

        createNotificationChannel()

        Log.d(TAG, "Service created")
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {

        if (checkSelfPermission(
                Manifest.permission.READ_PHONE_STATE
            ) != PackageManager.PERMISSION_GRANTED
        ) {

            Log.e(TAG, "READ_PHONE_STATE missing")

            stopSelf()

            return START_NOT_STICKY
        }

        try {

            startForeground(
                NOTIFICATION_ID,
                buildNotification()
            )

            if (!isRunning) {

                isRunning = true

                registerPhoneListener()
            }

            val contactsGranted = checkSelfPermission(
                Manifest.permission.READ_CONTACTS
            ) == PackageManager.PERMISSION_GRANTED

            Log.d(
                TAG,
                "Contacts permission: $contactsGranted"
            )

            if (Build.VERSION.SDK_INT >=
                Build.VERSION_CODES.Q) {

                val roleManager =
                    getSystemService(RoleManager::class.java)

                val roleGranted =
                    roleManager?.isRoleHeld(
                        RoleManager.ROLE_CALL_SCREENING
                    ) == true

                Log.d(
                    TAG,
                    "Screening role granted: $roleGranted"
                )
            }

            Log.d(TAG, "Foreground monitoring started")

        } catch (error: Exception) {

            isRunning = false

            Log.e(TAG, "Monitoring start failed", error)

            stopSelf()
        }

        return START_NOT_STICKY
    }

    // ========================================================
    // REGISTER NATIVE PHONE LISTENER
    // ========================================================

    private fun registerPhoneListener() {

        val manager = telephonyManager
            ?: throw IllegalStateException(
                "TelephonyManager unavailable"
            )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {

            val callback = ModernCallCallback {
                state -> handleCallState(state)
            }

            modernCallback = callback

            manager.registerTelephonyCallback(
                mainExecutor,
                callback
            )

            Log.d(TAG, "TelephonyCallback registered")

        } else {

            val listener = object : PhoneStateListener() {

                override fun onCallStateChanged(
                    state: Int,
                    phoneNumber: String?
                ) {
                    handleCallState(state)
                }
            }

            legacyListener = listener

            manager.listen(
                listener,
                PhoneStateListener.LISTEN_CALL_STATE
            )
        }
    }

    @TargetApi(Build.VERSION_CODES.S)
    private class ModernCallCallback(
        private val callback: (Int) -> Unit
    ) : TelephonyCallback(),
        TelephonyCallback.CallStateListener {

        override fun onCallStateChanged(state: Int) {
            callback(state)
        }
    }

    // ========================================================
    // HANDLE LIVE CALL EVENTS
    // ========================================================

    private fun handleCallState(state: Int) {

        if (!isRunning || state == lastState) return

        val previousState = lastState

        lastState = state

        when (state) {

            TelephonyManager.CALL_STATE_RINGING -> {

                Log.d(TAG, "CALL_INCOMING")

                CallerNativeEvents.send(
                    "CALL_INCOMING"
                )
            }

            TelephonyManager.CALL_STATE_OFFHOOK -> {

                Log.d(TAG, "CALL_STARTED")

                CallerNativeEvents.send(
                    "CALL_STARTED"
                )
            }

            TelephonyManager.CALL_STATE_IDLE -> {

                // Ignore initial idle state on registration.

                if (previousState == -1) return

                Log.d(TAG, "CALL_ENDED")

                CallerNativeEvents.send(
                    "CALL_ENDED"
                )
            }
        }
    }

    // ========================================================
    // KEEP FOREGROUND SERVICE AFTER TASK REMOVAL
    // ========================================================

    override fun onTaskRemoved(rootIntent: Intent?) {

        Log.d(
            TAG,
            "Recent Apps removed; monitoring: $isRunning"
        )

        super.onTaskRemoved(rootIntent)
    }

    private fun createNotificationChannel() {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            val channel = NotificationChannel(
                CHANNEL_ID,
                "Solufine Caller ID",
                NotificationManager.IMPORTANCE_LOW
            )

            channel.description =
                "Dealer caller identification monitoring"

            getSystemService(
                NotificationManager::class.java
            )?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {

        val builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

                Notification.Builder(this, CHANNEL_ID)

            } else {

                Notification.Builder(this)
            }

        val launchIntent =
            packageManager.getLaunchIntentForPackage(
                packageName
            )

        if (launchIntent != null) {

            val pendingIntent = PendingIntent.getActivity(
                this,
                NOTIFICATION_ID,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            builder.setContentIntent(pendingIntent)
        }

        return builder
            .setContentTitle("Solufine Caller ID")
            .setContentText("Dealer caller monitoring is active")
            .setSmallIcon(android.R.drawable.ic_menu_call)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    override fun onDestroy() {

        isRunning = false

        try {

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {

                modernCallback?.let {
                    telephonyManager
                        ?.unregisterTelephonyCallback(it)
                }

            } else {

                legacyListener?.let {

                    telephonyManager?.listen(
                        it,
                        PhoneStateListener.LISTEN_NONE
                    )
                }
            }

        } catch (error: Exception) {

            Log.e(TAG, "Listener cleanup error", error)
        }

        modernCallback = null

        legacyListener = null

        telephonyManager = null

        lastState = -1

        CallerNativeEvents.reset()

        stopForeground(true)

        super.onDestroy()
    }
}

// ============================================================
// NATIVE SCREENING SERVICE
// IMPORTANT: CAPTURE ACTUAL INCOMING CALLER NUMBER
// ============================================================

@TargetApi(Build.VERSION_CODES.Q)
class SolufineCallScreeningService : CallScreeningService() {

    override fun onScreenCall(callDetails: Call.Details) {

        val timestamp = System.currentTimeMillis()

        Log.d(
            "CALLER_MONITOR",
            "onScreenCall received"
        )

        val response = CallResponse.Builder()
            .setDisallowCall(false)
            .setRejectCall(false)
            .build()

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {

            respondToCall(callDetails, response)

            return
        }

        val incoming =
            callDetails.callDirection ==
                Call.Details.DIRECTION_INCOMING

        // Immediately allow incoming call.
        // Never wait for Dealer API response.

        if (incoming) {

            respondToCall(
                callDetails,
                response
            )
        }

        if (!CallerMonitoringService.isRunning) {

            Log.d(
                "CALLER_MONITOR",
                "Monitoring disabled; screening ignored"
            )

            return
        }

        val direction =
            if (incoming) "incoming" else "outgoing"

        val handle = callDetails.handle

        val number =
            if (handle?.scheme == "tel") {

                handle.schemeSpecificPart.orEmpty()

            } else {

                ""
            }

        Log.d(
            "CALLER_MONITOR",
            "Screened direction: $direction"
        )

        Log.d(
            "CALLER_MONITOR",
            "Mobile available: ${number.isNotEmpty()}"
        )

        // Send caller number independently of ringing state.

        CallerNativeEvents.sendScreened(
            number,
            direction,
            timestamp
        )
    }
}