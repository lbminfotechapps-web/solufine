package com.lbm.solufine

import android.content.Context
import android.content.Intent
import android.net.TrafficStats
import android.os.Build
import android.provider.Settings
import android.util.Log

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {

    companion object {

        private const val ENGINE_ID =
            "solufine_main_engine"

        private const val TAG =
            "SOLUFINE_ENGINE"

        private const val DEVELOPER_CHANNEL =
            "developer_options_checker"

        private const val NETWORK_CHANNEL =
            "solufine/network_traffic"

        private const val CALLER_METHOD_CHANNEL =
            "solufine/caller_monitor"

        private const val CALLER_EVENT_CHANNEL =
            "solufine/caller_events"
    }

    // ========================================================
    // 1. REUSE EXISTING FLUTTER ENGINE
    // ========================================================

    override fun provideFlutterEngine(
        context: Context
    ): FlutterEngine? {

        val engine = FlutterEngineCache
            .getInstance()
            .get(ENGINE_ID)

        Log.d(
            TAG,
            "Cached engine available: ${engine != null}"
        )

        return engine
    }

    // ========================================================
    // 2. CONFIGURE FLUTTER ENGINE
    // ========================================================

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {

        super.configureFlutterEngine(flutterEngine)

        val existingEngine = FlutterEngineCache
            .getInstance()
            .get(ENGINE_ID)

        // Avoid registering channels again when
        // reopening the existing cached Flutter engine.

        if (existingEngine === flutterEngine) {

            Log.d(
                TAG,
                "Reusing existing Flutter engine"
            )

            return
        }

        val appContext = applicationContext

        val messenger =
            flutterEngine.dartExecutor.binaryMessenger

        // ====================================================
        // 3. EXISTING NETWORK TRAFFIC CHANNEL
        // ====================================================

        MethodChannel(
            messenger,
            NETWORK_CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "readBytes" -> {

                    val rx =
                        TrafficStats.getTotalRxBytes()

                    val tx =
                        TrafficStats.getTotalTxBytes()

                    result.success(
                        if (rx < 0 || tx < 0) {
                            null
                        } else {
                            rx + tx
                        }
                    )
                }

                else -> {

                    result.notImplemented()
                }
            }
        }

        Log.d(
            TAG,
            "Network traffic channel registered"
        )

        // ====================================================
        // 4. EXISTING DEVELOPER OPTIONS CHANNEL
        // ====================================================

        MethodChannel(
            messenger,
            DEVELOPER_CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "isDeveloperOptionsEnabled" -> {

                    try {

                        val enabled =
                            Settings.Global.getInt(
                                appContext.contentResolver,
                                Settings.Global
                                    .DEVELOPMENT_SETTINGS_ENABLED,
                                0
                            ) != 0

                        result.success(enabled)

                    } catch (error: Exception) {

                        result.error(
                            "DEVELOPER_OPTIONS_ERROR",
                            error.message,
                            null
                        )
                    }
                }

                else -> {

                    result.notImplemented()
                }
            }
        }

        Log.d(
            TAG,
            "Developer options channel registered"
        )

        // ====================================================
        // 5. NEW CALLER ID EVENT CHANNEL
        //
        // Receives call state from native foreground service.
        // ====================================================

        EventChannel(
            messenger,
            CALLER_EVENT_CHANNEL
        ).setStreamHandler(
            CallerNativeEvents
        )

        Log.d(
            TAG,
            "Caller ID event channel registered"
        )

        // ====================================================
        // 6. NEW CALLER ID METHOD CHANNEL
        //
        // Start, stop and check monitoring service.
        // ====================================================

        MethodChannel(
            messenger,
            CALLER_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->

            try {

                when (call.method) {

                    // ========================================
                    // START MONITORING SERVICE
                    // ========================================

                    "startMonitoring" -> {

                        if (!CallerMonitoringService.isRunning) {

                            val intent = Intent(
                                appContext,
                                CallerMonitoringService::class.java
                            )

                            if (
                                Build.VERSION.SDK_INT >=
                                Build.VERSION_CODES.O
                            ) {

                                appContext.startForegroundService(
                                    intent
                                )

                            } else {

                                appContext.startService(
                                    intent
                                )
                            }

                            Log.d(
                                TAG,
                                "Caller monitoring start requested"
                            )

                        } else {

                            Log.d(
                                TAG,
                                "Caller monitoring already running"
                            )
                        }

                        result.success(true)
                    }

                    // ========================================
                    // STOP MONITORING SERVICE
                    // ========================================

                    "stopMonitoring" -> {

                        val intent = Intent(
                            appContext,
                            CallerMonitoringService::class.java
                        )

                        appContext.stopService(
                            intent
                        )

                        Log.d(
                            TAG,
                            "Caller monitoring stop requested"
                        )

                        result.success(true)
                    }

                    // ========================================
                    // CHECK MONITORING SERVICE
                    // ========================================

                    "isMonitoring" -> {

                        val running =
                            CallerMonitoringService.isRunning

                        Log.d(
                            TAG,
                            "Caller monitoring running: $running"
                        )

                        result.success(running)
                    }

                    else -> {

                        result.notImplemented()
                    }
                }

            } catch (error: Exception) {

                Log.e(
                    TAG,
                    "Caller monitoring channel error",
                    error
                )

                result.error(
                    "CALLER_MONITOR_ERROR",
                    error.message,
                    null
                )
            }
        }

        // ====================================================
        // 7. CACHE FLUTTER ENGINE
        // ====================================================

        FlutterEngineCache
            .getInstance()
            .put(
                ENGINE_ID,
                flutterEngine
            )

        Log.d(
            TAG,
            "Flutter engine cached successfully"
        )

        Log.d(
            TAG,
            "All native channels registered successfully"
        )
    }

    // ========================================================
    // 8. RETAIN FLUTTER ENGINE
    //
    // Do not destroy the engine when Activity is destroyed.
    // ========================================================

    override fun shouldDestroyEngineWithHost(): Boolean {

        Log.d(
            TAG,
            "Retaining Flutter engine"
        )

        return false
    }

    // ========================================================
    // 9. APPLICATION ACTIVITY DESTROYED
    //
    // Do not stop Caller ID monitoring here.
    // ========================================================

    override fun onDestroy() {

        Log.d(
            TAG,
            "MainActivity destroyed"
        )

        Log.d(
            TAG,
            "Caller monitoring running: " +
                CallerMonitoringService.isRunning
        )

        super.onDestroy()

        val retainedEngine = FlutterEngineCache
            .getInstance()
            .get(ENGINE_ID)

        Log.d(
            TAG,
            "Flutter engine retained: ${retainedEngine != null}"
        )
    }
}