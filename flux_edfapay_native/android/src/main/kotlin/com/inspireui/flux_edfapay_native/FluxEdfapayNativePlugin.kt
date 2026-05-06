package com.inspireui.flux_edfapay_native

import android.content.Context
import android.content.pm.PackageManager
import android.nfc.NfcAdapter
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// Companion native bridge for `flux_edfapay_native`. Exposes a small
/// MethodChannel used by the Dart side for capability checks (e.g. NFC)
/// that cannot be performed without an Android `Context`.
class FluxEdfapayNativePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var appContext: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(
            binding.binaryMessenger,
            "com.inspireui.flux_edfapay_native/capabilities"
        ).also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        appContext = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkNfcStatus" -> {
                val ctx = appContext
                if (ctx == null) {
                    result.success(mapOf("hasFeature" to false, "enabled" to false))
                    return
                }
                val hasFeature = ctx.packageManager
                    .hasSystemFeature(PackageManager.FEATURE_NFC)
                val adapter = NfcAdapter.getDefaultAdapter(ctx)
                val enabled = adapter?.isEnabled == true
                result.success(mapOf("hasFeature" to hasFeature, "enabled" to enabled))
            }
            else -> result.notImplemented()
        }
    }
}
