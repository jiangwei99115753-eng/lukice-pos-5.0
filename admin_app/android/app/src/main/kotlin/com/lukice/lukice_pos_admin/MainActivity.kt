package com.lukice.lukice_pos_admin

import android.content.Context
import android.os.IBinder
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.lang.reflect.InvocationTargetException
import java.util.concurrent.Executors

/**
 * P9 built-in print via system Binder `ThermalPrinter`
 * (same path as merchant 4.0, admin channel name only).
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "AdminBuiltInPrinter"
        private const val CHANNEL = "com.lukice.lukice_pos_admin/built_in_printer"
        private const val SERVICE_NAME = "ThermalPrinter"
        private const val MANAGER_CLASS = "com.common.sdk.thermalprinter.ThermalPrinterServiceManager"
        private const val SERVICE_IFACE = "com.common.sdk.thermalprinter.IThermalPrinterService"
        private const val SERVICE_STUB = "com.common.sdk.thermalprinter.IThermalPrinterService\$Stub"
    }

    private val printerExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> runPrinterTask(result) {
                    getThermalPrinterBinder() != null &&
                        runCatching { Class.forName(MANAGER_CLASS) }.isSuccess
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

                else -> result.notImplemented()
            }
        }
    }

    private fun runPrinterTask(result: MethodChannel.Result, block: () -> Boolean) {
        printerExecutor.execute {
            try {
                result.success(block())
            } catch (error: Throwable) {
                Log.e(TAG, "printer task failed", unwrap(error))
                result.error("PRINTER", unwrap(error).message, null)
            }
        }
    }

    private fun printText(text: String) {
        val (manager, managerClass) = resolveThermalManager()
        var started = false
        try {
            invokeStart(manager, managerClass)
            started = true
            invokeNoArg(manager, managerClass, "reset")
            invokeOptionalInt(manager, managerClass, "setGray", 7)
            invokeOptionalInt(manager, managerClass, "setAlgin", 0)
            invokeOptionalInt(manager, managerClass, "setChinese", 1)
            invokeOptionalInt(manager, managerClass, "setFontSize", 2)
            val addString = managerClass.getMethod("addString", String::class.java)
            val printString = managerClass.getMethod("printString")
            val normalized = text.replace("\r\n", "\n").replace('\r', '\n')
            for (line in normalized.split('\n')) {
                addString.invoke(manager, "$line\n")
                printString.invoke(manager)
            }
            invokeOptionalInt(manager, managerClass, "walkPaper", 80)
        } finally {
            if (started) {
                try {
                    invokeNoArg(manager, managerClass, "stop")
                } catch (error: Throwable) {
                    Log.w(TAG, "printer stop failed", unwrap(error))
                }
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

    private fun unwrap(error: Throwable): Throwable {
        var current = error
        while (current is InvocationTargetException && current.targetException != null) {
            current = current.targetException!!
        }
        return current
    }
}
