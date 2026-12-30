import 'dart:typed_data';
import 'package:flutter/services.dart';

class BtDevice {
  final String name;
  final String address;

  BtDevice({required this.name, required this.address});
}

class BtPrinterService {
  static const _channel = MethodChannel('br.com.vinicius_vianna.flutter_termal_printer/bluetooth');

  Future<List<BtDevice>> getPairedDevices() async {
    final List<dynamic> result = await _channel.invokeMethod('getPairedDevices');
    return result
        .map(
          (e) => BtDevice(
            name: e['name'] as String,
            address: e['address'] as String,
          ),
        )
        .toList();
  }

  Future<bool> connect(String address) async {
    final bool ok = await _channel.invokeMethod('connect', {'address': address});
    return ok;
  }

  Future<String> probePrinter() async {
    final String? response = await _channel.invokeMethod<String>('probePrinter');
    return response ?? '';
  }

  Future<bool> writeBytes(List<int> bytes) async {
    final bool ok = await _channel.invokeMethod('writeBytes', {
      'bytes': Uint8List.fromList(bytes),
    });
    return ok;
  }

  Future<void> disconnect() async {
    await _channel.invokeMethod('disconnect');
  }
}