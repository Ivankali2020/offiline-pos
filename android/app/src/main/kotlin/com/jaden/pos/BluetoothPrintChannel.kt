package com.jaden.pos

import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.Timer
import java.util.UUID
import kotlin.concurrent.schedule
import kotlin.concurrent.thread

/**
 * Sends receipts to Bluetooth printers.
 *
 * It has a thread of its own, because a printer without paper stops reading and
 * would otherwise freeze the app.
 */
class BluetoothPrintChannel(context: Context) : MethodChannel.MethodCallHandler {
    private val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "print") {
            result.notImplemented()
            return
        }
        val address = call.argument<String>("address")!!
        val bytes = call.argument<ByteArray>("bytes")!!

        thread(name = "bluetooth-print") {
            try {
                send(address, bytes)
                mainThread.post { result.success(null) }
            } catch (e: IOException) {
                mainThread.post { result.error("offline", e.message, null) }
            } catch (e: Exception) {
                mainThread.post { result.error("failed", e.message, null) }
            }
        }
    }

    // The app asks for the permission before it prints.
    @SuppressLint("MissingPermission")
    private fun send(address: String, bytes: ByteArray) {
        val device = adapter?.getRemoteDevice(address) ?: throw IOException("No Bluetooth")
        val socket = device.createRfcommSocketToServiceRecord(SERIAL_PORT)

        // Closing the socket is the only way to stop a connect or write that hangs.
        val timer = Timer(true)
        timer.schedule(CONNECT_MILLIS + bytes.size / SLOWEST_BYTES_PER_MILLI) {
            runCatching { socket.close() }
        }
        try {
            socket.connect()
            val output = socket.outputStream
            for (start in bytes.indices step CHUNK) {
                output.write(bytes, start, minOf(CHUNK, bytes.size - start))
            }
            output.flush()
            // The last part may still be on its way, and closing would cut it off.
            Thread.sleep(LAST_PART_MILLIS)
        } finally {
            timer.cancel()
            runCatching { socket.close() }
        }
    }

    private companion object {
        /** The service that every Bluetooth receipt printer offers. */
        val SERIAL_PORT: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
        const val CONNECT_MILLIS = 30_000L
        const val SLOWEST_BYTES_PER_MILLI = 5
        const val CHUNK = 1024
        const val LAST_PART_MILLIS = 1_500L
    }
}
