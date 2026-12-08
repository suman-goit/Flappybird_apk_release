package com.example.myfirstapp

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            when (call.method) {
                "getBestScore" -> {
                    result.success(prefs.getInt(KEY_BEST_SCORE, 0))
                }
                "setBestScore" -> {
                    val score = call.argument<Int>("score") ?: 0
                    prefs.edit().putInt(KEY_BEST_SCORE, score).apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private companion object {
        const val CHANNEL_NAME = "com.example.myfirstapp/storage"
        const val PREFS_NAME = "flappy_bird_prefs"
        const val KEY_BEST_SCORE = "best_score"
    }
}
