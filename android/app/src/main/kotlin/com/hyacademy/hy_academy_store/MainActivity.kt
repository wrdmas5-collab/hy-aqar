package com.hyacademy.hy_academy_store

import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var secureRequestCount = 0
    private val pdfExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hy_academy/video_security")
            .setMethodCallHandler { call, result ->
                if (call.method == "secure") {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    secureRequestCount = if (enabled) {
                        secureRequestCount + 1
                    } else {
                        (secureRequestCount - 1).coerceAtLeast(0)
                    }
                    if (secureRequestCount > 0) {
                        window.setFlags(
                            WindowManager.LayoutParams.FLAG_SECURE,
                            WindowManager.LayoutParams.FLAG_SECURE
                        )
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(secureRequestCount > 0)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hy_academy/pdf_viewer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pageCount" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("PDF_PATH", "Missing PDF path", null)
                        } else {
                            pdfExecutor.execute {
                                try {
                                    val count = withPdfRenderer(path) { renderer -> renderer.pageCount }
                                    runOnUiThread { result.success(count) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error("PDF_OPEN", error.message ?: "Unable to open PDF", null)
                                    }
                                }
                            }
                        }
                    }

                    "pageSize" -> {
                        val path = call.argument<String>("path")
                        val pageIndex = call.argument<Int>("pageIndex") ?: -1
                        if (path.isNullOrBlank() || pageIndex < 0) {
                            result.error("PDF_ARGUMENTS", "Invalid PDF path or page index", null)
                        } else {
                            pdfExecutor.execute {
                                try {
                                    val pageSize = withPdfRenderer(path) { renderer ->
                                        if (pageIndex >= renderer.pageCount) {
                                            throw IndexOutOfBoundsException("PDF page index is out of range")
                                        }
                                        val page = renderer.openPage(pageIndex)
                                        try {
                                            mapOf("width" to page.width, "height" to page.height)
                                        } finally {
                                            page.close()
                                        }
                                    }
                                    runOnUiThread { result.success(pageSize) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error("PDF_PAGE_SIZE", error.message ?: "Unable to read PDF page size", null)
                                    }
                                }
                            }
                        }
                    }

                    "renderPage" -> {
                        val path = call.argument<String>("path")
                        val pageIndex = call.argument<Int>("pageIndex") ?: -1
                        val requestedWidth = call.argument<Int>("maxWidth") ?: 1600
                        if (path.isNullOrBlank() || pageIndex < 0) {
                            result.error("PDF_ARGUMENTS", "Invalid PDF path or page index", null)
                        } else {
                            pdfExecutor.execute {
                                try {
                                    val imageBytes = withPdfRenderer(path) { renderer ->
                                        if (pageIndex >= renderer.pageCount) {
                                            throw IndexOutOfBoundsException("PDF page index is out of range")
                                        }
                                        val page = renderer.openPage(pageIndex)
                                        try {
                                            val maxWidth = requestedWidth.coerceIn(600, 2400)
                                            val scale = (maxWidth.toFloat() / page.width.toFloat())
                                                .coerceIn(0.75f, 2.5f)
                                            val bitmapWidth = (page.width * scale).toInt().coerceAtLeast(1)
                                            val bitmapHeight = (page.height * scale).toInt().coerceAtLeast(1)
                                            val bitmap = Bitmap.createBitmap(
                                                bitmapWidth,
                                                bitmapHeight,
                                                Bitmap.Config.ARGB_8888
                                            )
                                            try {
                                                page.render(
                                                    bitmap,
                                                    null,
                                                    null,
                                                    PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY
                                                )
                                                ByteArrayOutputStream().use { output ->
                                                    bitmap.compress(Bitmap.CompressFormat.JPEG, 90, output)
                                                    output.toByteArray()
                                                }
                                            } finally {
                                                bitmap.recycle()
                                            }
                                        } finally {
                                            page.close()
                                        }
                                    }
                                    runOnUiThread { result.success(imageBytes) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error("PDF_RENDER", error.message ?: "Unable to render PDF page", null)
                                    }
                                }
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun <T> withPdfRenderer(path: String, action: (PdfRenderer) -> T): T {
        val file = File(path)
        if (!file.exists() || !file.isFile) {
            throw IllegalArgumentException("PDF file does not exist")
        }
        val descriptor = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        try {
            val renderer = PdfRenderer(descriptor)
            try {
                return action(renderer)
            } finally {
                renderer.close()
            }
        } finally {
            try {
                descriptor.close()
            } catch (_: Exception) {
                // The renderer may already have closed the descriptor.
            }
        }
    }

    override fun onDestroy() {
        pdfExecutor.shutdown()
        super.onDestroy()
    }
}
