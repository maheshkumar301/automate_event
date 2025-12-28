package com.example.automate_event

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Context
import android.provider.Settings
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.util.Log

class MainActivity: FlutterActivity() {
    private val CHANNEL = "automate_channel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            
            val serviceInstance = MyAccessibilityService.instance
            
            when (call.method) {
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled(this, MyAccessibilityService::class.java.name))
                }
                
                "requestAccessibilityPermission" -> {
                    requestAccessibilityPermission(this)
                    result.success(null)
                }
                
                "getCurrentPackage" -> {
                    result.success(MyAccessibilityService.currentPackage)
                }
                
                "performSwipe" -> {
                    if (serviceInstance != null) {
                        try {
                            val args = call.arguments as Map<*, *>
                            serviceInstance.performSwipe(
                                (args["startX"] as Double).toFloat(),
                                (args["startY"] as Double).toFloat(),
                                (args["endX"] as Double).toFloat(),
                                (args["endY"] as Double).toFloat(),
                                (args["duration"] as Int).toLong()
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ARGUMENT_ERROR", e.message, null)
                        }
                    } else {
                        result.error("SERVICE_NOT_CONNECTED", "Accessibility Service is not running.", null)
                    }
                }
                
                "performTap" -> {
                    if (serviceInstance != null) {
                        try {
                            val args = call.arguments as Map<*, *>
                            serviceInstance.performTap(
                                (args["x"] as Double).toFloat(), 
                                (args["y"] as Double).toFloat()
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ARGUMENT_ERROR", e.message, null)
                        }
                    } else {
                        result.error("SERVICE_NOT_CONNECTED", "Accessibility Service is not running.", null)
                    }
                }

                "showOverlay" -> {
                    if (serviceInstance != null) {
                        // FIX: Updated lambda to accept (Boolean, Int)
                        serviceInstance.showOverlay { isRunning: Boolean, interval: Int ->
                            // Send data back to Flutter as a Map
                            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
                                .invokeMethod("onToggleState", mapOf(
                                    "isRunning" to isRunning,
                                    "interval" to interval
                                ))
                        }
                        result.success(null)
                    } else {
                        result.error("SERVICE_OFF", "Accessibility Service is not running.", null)
                    }
                }

                "hideOverlay" -> {
                    serviceInstance?.hideOverlay()
                    result.success(null)
                }
"updatePreview" -> {
    if (serviceInstance != null) {
        val args = call.arguments as Map<*, *>
        val isVisible = args["visible"] as? Boolean ?: false
        val isSwipe = args["isSwipe"] as? Boolean ?: false
        
        // Extract coordinates safely
        val x = (args["x"] as? Number)?.toFloat() ?: 0f
        val y = (args["y"] as? Number)?.toFloat() ?: 0f
        val startX = (args["startX"] as? Number)?.toFloat() ?: 0f
        val startY = (args["startY"] as? Number)?.toFloat() ?: 0f
        val endX = (args["endX"] as? Number)?.toFloat() ?: 0f
        val endY = (args["endY"] as? Number)?.toFloat() ?: 0f

        serviceInstance.updateTargetPreview(
            x = if (isSwipe) startX else x,
            y = if (isSwipe) startY else y,
            isVisible = isVisible,
            isSwipe = isSwipe,
            ex = endX,
            ey = endY
        )
        result.success(null)
    } else {
        result.error("SERVICE_OFF", "Service instance is null", null)
    }
}
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    
    private fun isAccessibilityServiceEnabled(context: Context, serviceName: String): Boolean {
        val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE) as android.view.accessibility.AccessibilityManager
        val enabledServices = am.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
        
        for (service in enabledServices) {
            if (service.resolveInfo.serviceInfo.name.contains(serviceName)) {
                return true
            }
        }
        return false
    }

    private fun requestAccessibilityPermission(context: Context) {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
        context.startActivity(intent)
    }
}