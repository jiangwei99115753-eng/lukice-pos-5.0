package com.lukice.pos.v4

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.IBinder
import android.provider.Settings
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.lang.reflect.InvocationTargetException
import java.nio.charset.Charset
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

/**
 * Built-in thermal: P9 Binder → ThermalPrinterServiceManager.
 *
 * Do not launch AutomationTest; do not write /dev/ttyS* directly.
 *
 * Remote print debug (no reinstall) — see INSTALL.md / tool/p9_print_test.sh:
 *   adb shell am start -n com.lukice.pos.v4/.MainActivity -a com.lukice.pos.v4.ACTION_PRINT_TEST \
 *     --ei font_size 2 --ez logo true
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "BuiltInPrinter"
        private const val CHANNEL = "com.lukice.pos.v4/built_in_printer"
        private const val UPDATE_CHANNEL = "com.lukice.pos.v4/app_update"
        private const val SERVICE_NAME = "ThermalPrinter"
        private const val MANAGER_CLASS = "com.common.sdk.thermalprinter.ThermalPrinterServiceManager"
        private const val SERVICE_IFACE = "com.common.sdk.thermalprinter.IThermalPrinterService"
        private const val SERVICE_STUB = "com.common.sdk.thermalprinter.IThermalPrinterService\$Stub"
        const val ACTION_PRINT_TEST = "com.lukice.pos.v4.ACTION_PRINT_TEST"
        /** Flutter wraps merchant/tel with these markers for bold+larger print. */
        const val EMPHASIS_START = "<<EM>>"
        const val CENTER_START = "<<C>>"
        const val EMPHASIS_END = "<</EM>>"
    }

    /** Tunables for remote adb print tests (defaults match production checkout print). */
    private data class PrintOptions(
        val fontSize: Int = 3,
        val lineSpace: Int? = null,
        val gray: Int = 7,
        val walkPaper: Int = 8,
        val enlargeW: Int = 1,
        val enlargeH: Int = 1,
        val emEnlargeW: Int = 1,
        val emEnlargeH: Int = 1,
        val withLogo: Boolean = true,
        val logoMaxW: Int = 150,
        val cols: Int = 20,
    )

    private val printerExecutor = Executors.newSingleThreadExecutor()
    @Volatile private var activePrintOptions: PrintOptions = PrintOptions()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        maybeHandlePrintTest(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        maybeHandlePrintTest(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> runPrinterTask(result) {
                    isThermalAvailable()
                }

                "printBytes" -> {
                    val bytes = call.arguments as? ByteArray

                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_DATA", "Print content is empty.", null)
                    } else {
                        runPrinterTask(result) {
                            printBytes(bytes)
                            true
                        }
                    }
                }

                "printText" -> {
                    val text = call.arguments as? String

                    if (text.isNullOrBlank()) {
                        result.error("INVALID_DATA", "Print content is empty.", null)
                    } else {
                        runPrinterTask(result) {
                            printText(text)
                            true
                        }
                    }
                }

                "printReceipt" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?>
                    val text = args?.get("text") as? String
                    val logoPng = coerceByteArray(args?.get("logoPng"))

                    if (text.isNullOrBlank()) {
                        result.error("INVALID_DATA", "Print content is empty.", null)
                    } else {
                        runPrinterTask(result) {
                            printReceipt(logoPng, text)
                            true
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "canRequestPackageInstalls" -> {
                    result.success(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true
                        },
                    )
                }

                "openInstallPermissionSettings" -> {
                    try {
                        val intent =
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName"),
                                )
                            } else {
                                // API 22 (V1): unknown-sources lives under Security settings.
                                Intent(Settings.ACTION_SECURITY_SETTINGS)
                            }
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    } catch (error: Throwable) {
                        result.error("SETTINGS", error.message, null)
                    }
                }

                "installApk" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?>
                    val path = args?.get("path") as? String
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "APK path is empty.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        installApkFile(File(path))
                        result.success(null)
                    } catch (error: Throwable) {
                        Log.e(TAG, "installApk failed", error)
                        result.error("INSTALL", error.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun installApkFile(apk: File) {
        if (!apk.isFile) {
            throw IllegalArgumentException("APK not found: ${apk.absolutePath}")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            // P9 / phone: FileProvider content://
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apk,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            return
        }

        // Pre-N: PackageInstaller reads public Download + file://.
        @Suppress("DEPRECATION")
        val downloadDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!downloadDir.exists() && !downloadDir.mkdirs()) {
            throw IllegalStateException("Cannot create Download dir: ${downloadDir.absolutePath}")
        }
        val export = File(downloadDir, "lukice_pos-ota.apk")
        apk.copyTo(export, overwrite = true)
        @Suppress("DEPRECATION")
        export.setReadable(true, false)
        Log.i(TAG, "OTA install via Download: ${export.absolutePath} (${export.length()} bytes)")

        val intent = Intent(Intent.ACTION_VIEW).apply {
            @Suppress("DEPRECATION")
            setDataAndType(Uri.fromFile(export), "application/vnd.android.package-archive")
        }
        startActivity(intent)
    }

    /** adb-triggered sample / custom receipt. Extras tune print without reinstall. */
    private fun maybeHandlePrintTest(intent: Intent?) {
        if (intent == null) return
        val isTest = intent.action == ACTION_PRINT_TEST || intent.getBooleanExtra("print_test", false)
        if (!isTest) return

        val options = printOptionsFromIntent(intent)
        val text = resolvePrintTestText(intent, options.cols)
        Log.i(
            TAG,
            "ACTION_PRINT_TEST font=${options.fontSize} lineSpace=${options.lineSpace} " +
                "logo=${options.withLogo} logoMaxW=${options.logoMaxW} " +
                "enlarge=${options.enlargeW}x${options.enlargeH} " +
                "em=${options.emEnlargeW}x${options.emEnlargeH} chars=${text.length}",
        )

        printerExecutor.execute {
            try {
                val logo = if (options.withLogo) loadBrandLogoPng() else null
                printReceipt(logo, text, options)
                Log.i(TAG, "ACTION_PRINT_TEST success")
            } catch (error: Throwable) {
                Log.e(TAG, "ACTION_PRINT_TEST failed", unwrapReflectionError(error))
            }
        }
    }

    private fun printOptionsFromIntent(intent: Intent): PrintOptions {
        val defaults = PrintOptions()
        fun ei(key: String, fallback: Int): Int =
            if (intent.hasExtra(key)) intent.getIntExtra(key, fallback) else fallback
        fun ez(key: String, fallback: Boolean): Boolean =
            if (intent.hasExtra(key)) intent.getBooleanExtra(key, fallback) else fallback
        val lineSpace = if (intent.hasExtra("line_space")) intent.getIntExtra("line_space", 0) else null
        return PrintOptions(
            fontSize = ei("font_size", defaults.fontSize).coerceIn(1, 4),
            lineSpace = lineSpace,
            gray = ei("gray", defaults.gray).coerceIn(1, 15),
            walkPaper = ei("walk", defaults.walkPaper).coerceIn(0, 200),
            enlargeW = ei("enlarge_w", defaults.enlargeW).coerceIn(1, 4),
            enlargeH = ei("enlarge_h", defaults.enlargeH).coerceIn(1, 4),
            emEnlargeW = ei("em_w", defaults.emEnlargeW).coerceIn(1, 4),
            emEnlargeH = ei("em_h", defaults.emEnlargeH).coerceIn(1, 4),
            withLogo = ez("logo", defaults.withLogo),
            logoMaxW = ei("logo_w", defaults.logoMaxW).coerceIn(40, 384),
            cols = ei("cols", defaults.cols).coerceIn(16, 32),
        )
    }

    private fun resolvePrintTestText(intent: Intent, cols: Int): String {
        val filePath = intent.getStringExtra("receipt_file")
        if (!filePath.isNullOrBlank()) {
            try {
                val file = java.io.File(filePath)
                if (file.isFile) {
                    return file.readText(Charsets.UTF_8)
                }
                Log.w(TAG, "receipt_file missing: $filePath")
            } catch (error: Throwable) {
                Log.w(TAG, "receipt_file read failed", error)
            }
        }
        val custom = intent.getStringExtra("receipt")
        if (!custom.isNullOrBlank()) return custom
        return sampleSaleReceipt(cols)
    }

    private fun loadBrandLogoPng(): ByteArray? {
        val candidates = listOf(
            "flutter_assets/assets/brand/brand_mark.png",
            "brand_mark.png",
        )
        for (path in candidates) {
            try {
                assets.open(path).use { return it.readBytes() }
            } catch (_: Throwable) {
                // try next
            }
        }
        Log.w(TAG, "brand logo asset not found")
        return null
    }

    private fun sampleSaleReceipt(cols: Int = 20): String {
        val now = SimpleDateFormat("MM-dd HH:mm", Locale.getDefault()).format(Date())
        val order = "TEST-${System.currentTimeMillis() % 100000}"
        val sep = "-".repeat(cols)
        // Locked: brand centered; merchant/tel left normal; compact body.
        return buildString {
            appendLine("<<C>>LUKICE POS")
            appendLine("Luckie Tour&Service")
            appendLine("Tel: 99115753")
            appendLine(sep)
            appendLine("SALE $order $now")
            appendLine("Kayaking")
            appendLine(lrN(" x1", "100,000", cols))
            appendLine(lrN("TOTAL", "100,000 LAK", cols))
            appendLine("Pay: Cash")
            appendLine("<<C>>Thank you!")
        }
    }

    private fun centerN(text: String, width: Int): String {
        val t = text.trim()
        if (t.length >= width) return t.take(width)
        val pad = (width - t.length) / 2
        return " ".repeat(pad) + t
    }

    private fun lrN(left: String, right: String, width: Int): String {
        val gap = width - left.length - right.length
        return if (gap <= 0) "$left $right" else left + " ".repeat(gap) + right
    }

    private fun center32(text: String): String = centerN(text, 32)

    private fun lr32(left: String, right: String): String = lrN(left, right, 32)

    private fun <T> runPrinterTask(result: MethodChannel.Result, operation: () -> T) {
        printerExecutor.execute {
            try {
                val value = operation()
                runOnUiThread { result.success(value) }
            } catch (error: Throwable) {
                val cause = unwrapReflectionError(error)
                Log.e(TAG, "built-in printer failed", cause)
                runOnUiThread {
                    result.error(
                        cause.javaClass.simpleName,
                        cause.message ?: cause.toString(),
                        null,
                    )
                }
            }
        }
    }

    private fun isThermalAvailable(): Boolean {
        return getThermalPrinterBinder() != null &&
            runCatching { Class.forName(MANAGER_CLASS) }.isSuccess
    }

    private fun printBytes(bytes: ByteArray) {
        // Do not feed raw ESC/POS bytes (UTF-8/controls can garble on thermal path).
        val text = decodeEscPosAsText(bytes)
        withManager(PrintOptions()) { manager, managerClass ->
            printTextOnManager(manager, managerClass, text)
        }
    }

    private fun printText(text: String, options: PrintOptions = PrintOptions()) {
        withManager(options) { manager, managerClass ->
            printTextOnManager(manager, managerClass, text)
        }
    }

    private fun printReceipt(
        logoPng: ByteArray?,
        text: String,
        options: PrintOptions = PrintOptions(),
    ) {
        withManager(options) { manager, managerClass ->
            if (options.withLogo && logoPng != null && logoPng.isNotEmpty()) {
                printLogoOnManager(manager, managerClass, logoPng, options.logoMaxW)
            }
            printTextOnManager(manager, managerClass, text)
        }
    }

    private fun printLogoOnManager(
        manager: Any,
        managerClass: Class<*>,
        pngBytes: ByteArray,
        maxW: Int = 200,
    ) {
        try {
            val raw = android.graphics.BitmapFactory.decodeByteArray(pngBytes, 0, pngBytes.size)
                ?: run {
                    Log.w(TAG, "logo decode failed")
                    return
                }
            // 58mm ≈ 384 dots; default ~200px logo is visible without dominating the ticket.
            val scaled = if (raw.width > maxW) {
                val h = (raw.height * maxW.toFloat() / raw.width).toInt().coerceAtLeast(1)
                android.graphics.Bitmap.createScaledBitmap(raw, maxW, h, true)
            } else {
                raw
            }
            val mono = toMonoBitmap(scaled)
            invokeOptionalInt(manager, managerClass, "setAlgin", 1)

            // Telpo Manager uses printLogo / printLogoRaw (not printBitmap).
            val printLogoBmpBool = findMethod(
                managerClass,
                "printLogo",
                android.graphics.Bitmap::class.java,
                Boolean::class.javaPrimitiveType!!,
            )
            if (printLogoBmpBool != null) {
                printLogoBmpBool.invoke(manager, mono, false)
                Log.i(TAG, "logo printed via printLogo(Bitmap,boolean) ${mono.width}x${mono.height}")
                return
            }
            val printLogoBmp = findMethod(managerClass, "printLogo", android.graphics.Bitmap::class.java)
            if (printLogoBmp != null) {
                printLogoBmp.invoke(manager, mono)
                Log.i(TAG, "logo printed via printLogo(Bitmap) ${mono.width}x${mono.height}")
                return
            }

            val (w, h, packed) = bitmapToLogoRaw(mono)
            val raw3 = findMethod(
                managerClass,
                "printLogoRaw",
                Int::class.javaPrimitiveType!!,
                Int::class.javaPrimitiveType!!,
                ByteArray::class.java,
            )
            if (raw3 != null) {
                raw3.invoke(manager, w, h, packed)
                Log.i(TAG, "logo printed via printLogoRaw(w,h,bytes) ${w}x$h")
                return
            }
            val raw4 = findMethod(
                managerClass,
                "printLogoRaw",
                Int::class.javaPrimitiveType!!,
                Int::class.javaPrimitiveType!!,
                Int::class.javaPrimitiveType!!,
                ByteArray::class.java,
            )
            if (raw4 != null) {
                // left offset, width, height, data
                raw4.invoke(manager, 0, w, h, packed)
                Log.i(TAG, "logo printed via printLogoRaw(left,w,h,bytes) ${w}x$h")
                return
            }

            Log.w(TAG, "no printLogo/printLogoRaw on ThermalPrinterServiceManager; skip logo")
        } catch (error: Throwable) {
            Log.w(TAG, "logo print skipped", unwrapReflectionError(error))
        } finally {
            invokeOptionalInt(manager, managerClass, "setAlgin", 0)
        }
    }

    private fun toMonoBitmap(src: android.graphics.Bitmap): android.graphics.Bitmap {
        val w = src.width
        val h = src.height
        val out = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888)
        val pixels = IntArray(w * h)
        src.getPixels(pixels, 0, w, 0, 0, w, h)

        var lumSum = 0L
        var lumCount = 0
        for (c in pixels) {
            val a = (c ushr 24) and 0xff
            if (a < 32) continue
            val r = (c shr 16) and 0xff
            val g = (c shr 8) and 0xff
            val b = c and 0xff
            lumSum += (r * 30 + g * 59 + b * 11) / 100
            lumCount++
        }
        // Dark-background marks (our brand tile): invert so the glyph burns black.
        val invert = lumCount > 0 && (lumSum / lumCount) < 140

        for (i in pixels.indices) {
            val c = pixels[i]
            val a = (c ushr 24) and 0xff
            if (a < 32) {
                pixels[i] = 0xffffffff.toInt()
                continue
            }
            val r = (c shr 16) and 0xff
            val g = (c shr 8) and 0xff
            val b = c and 0xff
            val lum = (r * 30 + g * 59 + b * 11) / 100
            val burnBlack = if (invert) lum >= 90 else lum < 160
            pixels[i] = if (burnBlack) 0xff000000.toInt() else 0xffffffff.toInt()
        }
        out.setPixels(pixels, 0, w, 0, 0, w, h)
        return out
    }

    /** 1-bit packed rows for printLogoRaw (width must be multiple of 8). */
    private fun bitmapToLogoRaw(src: android.graphics.Bitmap): Triple<Int, Int, ByteArray> {
        val w = ((src.width + 7) / 8) * 8
        val h = src.height
        val out = ByteArray((w / 8) * h)
        val pixels = IntArray(src.width * h)
        src.getPixels(pixels, 0, src.width, 0, 0, src.width, h)
        var oi = 0
        for (y in 0 until h) {
            var x = 0
            while (x < w) {
                var byte = 0
                for (bit in 0 until 8) {
                    val xx = x + bit
                    val black = if (xx < src.width) {
                        val c = pixels[y * src.width + xx]
                        (c and 0x00ffffff) == 0
                    } else {
                        false
                    }
                    if (black) byte = byte or (0x80 ushr bit)
                }
                out[oi++] = byte.toByte()
                x += 8
            }
        }
        return Triple(w, h, out)
    }

    private fun coerceByteArray(value: Any?): ByteArray? {
        return when (value) {
            null -> null
            is ByteArray -> value
            is List<*> -> {
                val bytes = ByteArray(value.size)
                for (i in value.indices) {
                    val n = value[i] as? Number ?: return null
                    bytes[i] = n.toByte()
                }
                bytes
            }
            else -> null
        }
    }

    private fun withManager(
        options: PrintOptions = PrintOptions(),
        block: (Any, Class<*>) -> Unit,
    ) {
        ensureUsbPrinterPower()
        val (manager, managerClass) = resolveThermalManager()
        var started = false
        activePrintOptions = options

        try {
            invokeStart(manager, managerClass)
            started = true
            invokeNoArg(manager, managerClass, "reset")
            invokeOptionalInt(manager, managerClass, "setGray", options.gray)
            invokeOptionalInt(manager, managerClass, "setAlgin", 0)
            invokeOptionalInt(manager, managerClass, "setChinese", 1)
            invokeOptionalInt(manager, managerClass, "setFontSize", options.fontSize)
            val enlarge = findMethod(
                managerClass,
                "enlargeFontSize",
                Int::class.javaPrimitiveType!!,
                Int::class.javaPrimitiveType!!,
            )
            enlarge?.invoke(manager, options.enlargeW, options.enlargeH)
            options.lineSpace?.let { invokeOptionalInt(manager, managerClass, "setLineSpace", it) }
            block(manager, managerClass)
            invokeOptionalInt(manager, managerClass, "walkPaper", options.walkPaper)
        } finally {
            if (started) {
                try {
                    invokeNoArg(manager, managerClass, "stop")
                } catch (error: Throwable) {
                    Log.w(TAG, "printer stop failed", unwrapReflectionError(error))
                }
            }
            activePrintOptions = PrintOptions()
        }
    }

    /** PowerControl.usbPower(1): some devices need USB peripheral power before print. */
    private fun ensureUsbPrinterPower() {
        try {
            val serviceManager = Class.forName("android.os.ServiceManager")
            val binder = serviceManager
                .getMethod("getService", String::class.java)
                .invoke(null, "PowerControl") as? IBinder
                ?: return
            val stub = Class.forName("com.common.sdk.power.IPowerControlService\$Stub")
            val service = stub.getMethod("asInterface", IBinder::class.java).invoke(null, binder) ?: return
            service.javaClass.getMethod("usbPower", Int::class.javaPrimitiveType).invoke(service, 1)
            Thread.sleep(200)
            Log.i(TAG, "PowerControl.usbPower(1) ok")
        } catch (error: Throwable) {
            Log.w(TAG, "usbPower optional skip", unwrapReflectionError(error))
        }
    }

    private fun printTextOnManager(manager: Any, managerClass: Class<*>, text: String) {
        val addString = managerClass.getMethod("addString", String::class.java)
        val printString = managerClass.getMethod("printString")
        val options = activePrintOptions
        val normalized = text.replace("\r\n", "\n").replace('\r', '\n')
        val lines = normalized.split('\n')
        var inEm = false
        val buf = StringBuilder()

        fun flush(emphasis: Boolean) {
            if (buf.isEmpty()) return
            var body = buf.toString()
            buf.setLength(0)
            if (emphasis) {
                for (line in body.lineSequence()) {
                    val t = line.trim()
                    if (t.isEmpty()) continue
                    applyTextStyle(manager, managerClass, emphasis = true)
                    addString.invoke(manager, "$t\n")
                    printString.invoke(manager)
                }
                return
            }
            applyTextStyle(manager, managerClass, emphasis = false)
            addString.invoke(manager, body.trimEnd('\n') + "\n")
            printString.invoke(manager)
        }

        for (raw in lines) {
            val line = raw
            when {
                line.trim() == EMPHASIS_START -> {
                    flush(inEm)
                    inEm = true
                }
                line.trim() == EMPHASIS_END -> {
                    flush(true)
                    inEm = false
                }
                line.startsWith("<<C>>") -> {
                    flush(inEm)
                    val payload = line.removePrefix("<<C>>").trim()
                    if (payload.isNotEmpty()) {
                        invokeOptionalInt(manager, managerClass, "setAlgin", 1)
                        invokeOptionalInt(manager, managerClass, "setBold", 0)
                        invokeOptionalInt(manager, managerClass, "setFontSize", options.fontSize)
                        val enlarge = findMethod(
                            managerClass,
                            "enlargeFontSize",
                            Int::class.javaPrimitiveType!!,
                            Int::class.javaPrimitiveType!!,
                        )
                        enlarge?.invoke(manager, options.enlargeW, options.enlargeH)
                        addString.invoke(manager, payload + "\n")
                        printString.invoke(manager)
                    }
                }
                else -> buf.append(line).append('\n')
            }
        }
        flush(inEm)
        applyTextStyle(manager, managerClass, emphasis = false)
    }

    private fun splitEmphasisSegments(text: String): List<Pair<Boolean, String>> {
        val out = ArrayList<Pair<Boolean, String>>()
        var rest = text
        var emphasis = false
        while (rest.isNotEmpty()) {
            val token = if (emphasis) EMPHASIS_END else EMPHASIS_START
            val idx = rest.indexOf(token)
            if (idx < 0) {
                out.add(emphasis to rest)
                break
            }
            if (idx > 0) {
                out.add(emphasis to rest.substring(0, idx))
            }
            rest = rest.substring(idx + token.length)
            // Drop a single newline right after the marker so markers don't add blank lines.
            if (rest.startsWith("\n")) rest = rest.substring(1)
            emphasis = !emphasis
        }
        return out
    }

    private fun applyTextStyle(manager: Any, managerClass: Class<*>, emphasis: Boolean) {
        val options = activePrintOptions
        invokeOptionalInt(manager, managerClass, "setAlgin", if (emphasis) 1 else 0)
        // Prefer boolean setBold; fall back to int 1/0.
        val boldBool = findMethod(managerClass, "setBold", Boolean::class.javaPrimitiveType!!)
        if (boldBool != null) {
            runCatching { boldBool.invoke(manager, emphasis) }
        } else {
            invokeOptionalInt(manager, managerClass, "setBold", if (emphasis) 1 else 0)
        }
        invokeOptionalInt(manager, managerClass, "setFontSize", options.fontSize)
        val enlarge = findMethod(
            managerClass,
            "enlargeFontSize",
            Int::class.javaPrimitiveType!!,
            Int::class.javaPrimitiveType!!,
        )
        if (enlarge != null) {
            if (emphasis) {
                // Width x2 reads as bold without much extra ticket length.
                val ew = if (options.emEnlargeW <= 1 && options.emEnlargeH <= 1) 2 else options.emEnlargeW
                val eh = if (options.emEnlargeW <= 1 && options.emEnlargeH <= 1) 1 else options.emEnlargeH
                enlarge.invoke(manager, ew, eh)
            } else {
                enlarge.invoke(manager, options.enlargeW, options.enlargeH)
            }
        }
    }

    private fun resolveThermalManager(): Pair<Any, Class<*>> {
        val binder = getThermalPrinterBinder()
            ?: throw IllegalStateException("System service ThermalPrinter is unavailable.")

        val stubClass = Class.forName(SERVICE_STUB)
        val service = stubClass
            .getMethod("asInterface", IBinder::class.java)
            .invoke(null, binder)
            ?: throw IllegalStateException("Cannot bind IThermalPrinterService.")

        val ifaceClass = Class.forName(SERVICE_IFACE)
        val managerClass = Class.forName(MANAGER_CLASS)
        val manager = managerClass
            .getConstructor(Context::class.java, ifaceClass)
            .newInstance(applicationContext, service)

        Log.i(TAG, "bound $MANAGER_CLASS via service $SERVICE_NAME")
        return manager to managerClass
    }

    private fun getThermalPrinterBinder(): IBinder? {
        val serviceManager = Class.forName("android.os.ServiceManager")
        val getService = serviceManager.getMethod("getService", String::class.java)
        return getService.invoke(null, SERVICE_NAME) as? IBinder
    }

    private fun invokeStart(manager: Any, managerClass: Class<*>) {
        val startNoArg = findMethod(managerClass, "start")
        if (startNoArg != null) {
            startNoArg.invoke(manager)
            return
        }

        val startString = findMethod(managerClass, "start", String::class.java)
        if (startString != null) {
            startString.invoke(manager, "")
            return
        }

        throw NoSuchMethodException("ThermalPrinterServiceManager.start not found")
    }

    private fun invokeNoArg(target: Any, clazz: Class<*>, name: String) {
        clazz.getMethod(name).invoke(target)
    }

    private fun invokeOptionalInt(target: Any, clazz: Class<*>, name: String, value: Int) {
        val method = findMethod(clazz, name, Int::class.javaPrimitiveType!!) ?: return
        method.invoke(target, value)
    }

    private fun findMethod(clazz: Class<*>, name: String, vararg parameterTypes: Class<*>) =
        try {
            clazz.getMethod(name, *parameterTypes)
        } catch (_: NoSuchMethodException) {
            null
        }

    private fun decodeEscPosAsText(bytes: ByteArray): String {
        // Prefer UTF-8; fall back to GB18030 (common on thermal printers)
        val candidates = listOf(
            runCatching { String(bytes, Charsets.UTF_8) }.getOrNull(),
            runCatching { String(bytes, Charset.forName("GB18030")) }.getOrNull(),
        )

        for (raw in candidates) {
            if (raw == null) continue
            val text = raw
                .replace("\u0000", "")
                .filter { ch -> ch == '\n' || ch == '\r' || ch >= ' ' }
                .trim()
            if (text.isNotBlank() && text.count { it == '\uFFFD' } < text.length / 4) {
                return text
            }
        }

        return "Lukice POS\n"
    }

    private fun unwrapReflectionError(error: Throwable): Throwable {
        var current = error

        while (current is InvocationTargetException && current.targetException != null) {
            current = current.targetException
        }

        return current
    }

    override fun onDestroy() {
        printerExecutor.shutdown()
        super.onDestroy()
    }
}
