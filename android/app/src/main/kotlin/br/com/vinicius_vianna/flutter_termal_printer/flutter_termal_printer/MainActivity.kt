package br.com.vinicius_vianna.flutter_termal_printer.flutter_termal_printer

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream
import java.util.UUID
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val channelName = "br.com.vinicius_vianna.flutter_termal_printer/bluetooth"
    private val sppUuid: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")

    private var socket: BluetoothSocket? = null
    private var outputStream: OutputStream? = null

    private fun getBluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        return manager.adapter
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
    }

    @SuppressLint("MissingPermission")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPairedDevices" -> {
                        if (!hasPermission(Manifest.permission.BLUETOOTH_CONNECT)) {
                            result.error("PERM_ERR", "Permissão BLUETOOTH_CONNECT não concedida", null)
                            return@setMethodCallHandler
                        }
                        val adapter = getBluetoothAdapter()
                        if (adapter == null || !adapter.isEnabled) {
                            result.error("BT_OFF", "Bluetooth desligado ou indisponível", null)
                            return@setMethodCallHandler
                        }
                        val devices = adapter.bondedDevices.map {
                            mapOf(
                                "name" to (it.name ?: "Desconhecido"),
                                "address" to it.address
                            )
                        }
                        result.success(devices)
                    }

                    "connect" -> {
                        if (!hasPermission(Manifest.permission.BLUETOOTH_CONNECT)) {
                            result.error("PERM_ERR", "Permissão BLUETOOTH_CONNECT não concedida", null)
                            return@setMethodCallHandler
                        }
                        val address = call.argument<String>("address")
                        if (address.isNullOrBlank()) {
                            result.error("INVALID_ARG", "Endereço MAC não informado", null)
                            return@setMethodCallHandler
                        }
                        thread {
                            try {
                                disconnectSocket()
                                val adapter = getBluetoothAdapter()
                                    ?: throw IllegalStateException("Adaptador Bluetooth indisponível")

                                val hasScan = hasPermission(Manifest.permission.BLUETOOTH_SCAN)
                                if (hasScan && adapter.isDiscovering) {
                                    adapter.cancelDiscovery()
                                }

                                val device = adapter.getRemoteDevice(address)
                                val newSocket = device.createRfcommSocketToServiceRecord(sppUuid)
                                newSocket.connect()
                                socket = newSocket
                                outputStream = newSocket.outputStream
                                runOnUiThread { result.success(true) }
                            } catch (e: Exception) {
                                disconnectSocket()
                                runOnUiThread {
                                    result.error("CONN_ERR", e.message ?: "Falha ao conectar", null)
                                }
                            }
                        }
                    }

                    "probePrinter" -> {
    val activeSocket = socket
    if (activeSocket == null || !activeSocket.isConnected) {
        result.error("NOT_CONNECTED", "Impressora não conectada", null)
        return@setMethodCallHandler
    }
    thread {
        try {
            val out = activeSocket.outputStream
            val input = activeSocket.inputStream

            fun flushInput() {
                val leftover = input.available()
                if (leftover > 0) {
                    input.skip(leftover.toLong())
                }
            }

            fun queryCommand(label: String, cmd: ByteArray, waitMs: Long = 500): String {
                flushInput()
                out.write(cmd)
                out.flush()

                val deadline = System.currentTimeMillis() + waitMs
                while (input.available() == 0 && System.currentTimeMillis() < deadline) {
                    Thread.sleep(40)
                }

                val count = input.available()
                val hex = if (count > 0) {
                    val buf = ByteArray(count)
                    val read = input.read(buf)
                    buf.copyOf(read).joinToString(" ") { "%02X".format(it) }
                } else {
                    "--"
                }
                return "$label=[$hex]"
            }

            val r1 = queryCommand("DLE_EOT_1", byteArrayOf(0x10, 0x04, 0x01), 450)
            val r2 = queryCommand("DLE_EOT_2", byteArrayOf(0x10, 0x04, 0x02), 550)
            val r3 = queryCommand("GS_R_1", byteArrayOf(0x1D, 0x72, 0x01), 650)

            val summary = listOf(r1, r2, r3).joinToString(" | ")
            runOnUiThread { result.success(summary) }
        } catch (e: Exception) {
            runOnUiThread {
                result.error("PROBE_ERR", e.message ?: "Falha na sonda", null)
            }
        }
    }
}

                    "writeBytes" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val out = outputStream
                        if (bytes == null || out == null) {
                            result.error("NOT_CONNECTED", "Impressora não conectada ou bytes vazios", null)
                            return@setMethodCallHandler
                        }
                        thread {
                            try {
                                val chunkSize = 512
                                var offset = 0
                                while (offset < bytes.size) {
                                    val end = minOf(offset + chunkSize, bytes.size)
                                    out.write(bytes, offset, end - offset)
                                    offset = end
                                    Thread.sleep(15)
                                }
                                out.flush()
                                runOnUiThread { result.success(true) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("WRITE_ERR", e.message ?: "Erro ao enviar bytes", null)
                                }
                            }
                        }
                    }

                    "disconnect" -> {
                        disconnectSocket()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun disconnectSocket() {
        try { outputStream?.close() } catch (_: Exception) {}
        try { socket?.close() } catch (_: Exception) {}
        outputStream = null
        socket = null
    }

    override fun onDestroy() {
        disconnectSocket()
        super.onDestroy()
    }
}