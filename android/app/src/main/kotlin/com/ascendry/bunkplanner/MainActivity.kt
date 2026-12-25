package com.ascendry.bunkplanner

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Flutter already shows the same logo, so no fade in between.
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bunk_planner/photo")
            .setMethodCallHandler { call, result ->
                if (call.method != "jpeg") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                thread {
                    val jpeg = runCatching { jpegOf(call) }
                    runOnUiThread {
                        jpeg.fold(
                            { result.success(it) },
                            { result.error("jpeg", it.javaClass.simpleName, null) },
                        )
                    }
                }
            }
    }

    /** Flutter itself can only write PNG, which is too big for a photo. */
    private fun jpegOf(call: MethodCall): ByteArray {
        val width = call.argument<Int>("width")!!
        val height = call.argument<Int>("height")!!
        val photo = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        photo.copyPixelsFromBuffer(ByteBuffer.wrap(call.argument<ByteArray>("rgba")!!))
        // See-through screenshots would turn black.
        val page = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        Canvas(page).apply {
            drawColor(Color.WHITE)
            drawBitmap(photo, 0f, 0f, null)
        }
        photo.recycle()
        val out = ByteArrayOutputStream()
        page.compress(Bitmap.CompressFormat.JPEG, call.argument<Int>("quality")!!, out)
        page.recycle()
        return out.toByteArray()
    }
}
