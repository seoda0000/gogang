package com.gogang.gogang

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject

/** Flutter 화면 + 통화 자동 기록 통로(gogang/calls, lib/calls/call_bridge.dart). */
class MainActivity : FlutterActivity() {
    private val scope = MainScope()
    private var permissionResult: MethodChannel.Result? = null

    private val audioPermission =
        if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    private fun neededPermissions(): Array<String> = buildList {
        add(Manifest.permission.READ_PHONE_STATE)
        add(Manifest.permission.READ_CALL_LOG)
        add(audioPermission)
        if (Build.VERSION.SDK_INT >= 33) add(Manifest.permission.POST_NOTIFICATIONS)
    }.toTypedArray()

    private fun permissionMap(): Map<String, Boolean> = mapOf(
        "phone" to CallStore.has(this, Manifest.permission.READ_PHONE_STATE),
        "callLog" to CallStore.has(this, Manifest.permission.READ_CALL_LOG),
        "audio" to CallStore.has(this, audioPermission),
        "notify" to NotificationManagerCompat.from(this).areNotificationsEnabled(),
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gogang/calls")
            .setMethodCallHandler(::onCall)
    }

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    private fun JSONObject.toMap(): Map<String, Any?> =
        keys().asSequence().associateWith { k -> get(k).takeUnless { it == JSONObject.NULL } }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> scope.launch {
                val ai = try {
                    CallAi.status(this@MainActivity)
                } catch (_: Exception) {
                    mapOf("speech" to "unknown", "prompt" to "unknown")
                }
                result.success(
                    mapOf(
                        "enabled" to CallStore.isEnabled(this@MainActivity),
                        "permissions" to permissionMap(),
                    ) + ai,
                )
            }
            "setEnabled" -> {
                CallStore.setEnabled(this, call.argument<Boolean>("on") == true)
                result.success(null)
            }
            "requestPermissions" -> {
                val missing = neededPermissions().filter { !CallStore.has(this, it) }
                if (missing.isEmpty()) {
                    result.success(null)
                } else {
                    permissionResult?.success(null)
                    permissionResult = result
                    requestPermissions(missing.toTypedArray(), PERMISSION_CODE)
                }
            }
            "openAppSettings" -> {
                startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                        .setData(Uri.fromParts("package", packageName, null)),
                )
                result.success(null)
            }
            "openAiCoreStore" -> {
                // Play 스토어 앱이 없으면 웹 페이지로.
                val id = CallAi.AICORE
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$id")))
                } catch (_: Exception) {
                    startActivity(
                        Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$id")),
                    )
                }
                result.success(null)
            }
            "prepareAi" -> {
                CallAi.prepare()
                result.success(null)
            }
            "syncContacts" -> {
                val list = call.argument<List<Map<String, String>>>("contacts") ?: emptyList()
                CallStore.setContacts(this, list)
                result.success(null)
            }
            "pendingCalls" -> scope.launch {
                try {
                    val arr = withContext(Dispatchers.IO) {
                        CallStore.scan(this@MainActivity)
                        CallStore.pending(this@MainActivity)
                    }
                    result.success((0 until arr.length()).map { arr.getJSONObject(it).toMap() })
                } catch (e: Exception) {
                    result.error("other", e.message, null)
                }
            }
            "removePending" -> {
                CallStore.removePending(this, call.argument<String>("id") ?: "")
                result.success(null)
            }
            "transcribe" -> scope.launch {
                val start = call.argument<Number>("start")?.toLong() ?: 0L
                val duration = call.argument<Number>("duration")?.toLong() ?: 0L
                val out: Map<String, Any?> = try {
                    val text = CallAi.transcribe(this@MainActivity, start, duration)
                    if (text == null) mapOf("found" to false) else mapOf("found" to true, "text" to text)
                } catch (e: Exception) {
                    mapOf("found" to true, "error" to CallAi.codeOf(e))
                }
                result.success(out)
            }
            "generate" -> scope.launch {
                try {
                    result.success(CallAi.generate(call.argument<String>("prompt") ?: ""))
                } catch (e: Exception) {
                    result.error(CallAi.codeOf(e), e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_CODE) {
            permissionResult?.success(null)
            permissionResult = null
        }
    }

    companion object {
        private const val PERMISSION_CODE = 7301
    }
}
