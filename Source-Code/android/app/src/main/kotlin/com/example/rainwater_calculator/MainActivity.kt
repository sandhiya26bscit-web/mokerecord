package com.example.rainwater_calculator

import android.app.KeyguardManager
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "rainwater_calculator/biometrics"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(canAuthenticateWithBiometrics())
                "availableBiometrics" -> {
                    val list = if (canAuthenticateWithBiometrics()) {
                        listOf("Device Biometrics")
                    } else {
                        emptyList()
                    }
                    result.success(list)
                }
                "authenticate" -> {
                    val reason = call.argument<String>("reason")
                        ?: "Authenticate to continue"
                    authenticateUser(reason, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun canAuthenticateWithBiometrics(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val manager = getSystemService(BiometricManager::class.java)
            if (manager != null) {
                val status = manager.canAuthenticate()
                if (status == BiometricManager.BIOMETRIC_SUCCESS) {
                    return true
                }
            }
        }
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        return keyguard?.isDeviceSecure == true &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P
    }

    private fun authenticateUser(
        reason: String,
        result: MethodChannel.Result,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P ||
            !canAuthenticateWithBiometrics()
        ) {
            result.success(false)
            return
        }

        val builder = BiometricPrompt.Builder(this)
            .setTitle("RainWater Authentication")
            .setDescription(reason)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setConfirmationRequired(false)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            )
        } else {
            @Suppress("DEPRECATION")
            builder.setNegativeButton("Cancel", mainExecutor) { _, _ -> }
        }

        var completed = false
        val prompt = builder.build()
        prompt.authenticate(
            CancellationSignal(),
            mainExecutor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(
                    authResult: BiometricPrompt.AuthenticationResult?,
                ) {
                    if (!completed) {
                        completed = true
                        result.success(true)
                    }
                }

                override fun onAuthenticationFailed() {
                    // System keeps the prompt open for retries.
                }

                override fun onAuthenticationError(
                    errorCode: Int,
                    errString: CharSequence?,
                ) {
                    if (!completed) {
                        completed = true
                        result.success(false)
                    }
                }
            },
        )
    }
}
