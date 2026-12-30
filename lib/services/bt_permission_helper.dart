import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

enum BtPermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
}

class BtPermissionHelper {
  static const List<Permission> _androidPermissions = [
    Permission.bluetoothConnect,
    Permission.bluetoothScan,
  ];

  static Future<BtPermissionOutcome> ensureBluetoothPermissions() async {
    if (!Platform.isAndroid) {
      return BtPermissionOutcome.granted;
    }

    final currentStatuses = await Future.wait(
      _androidPermissions.map((p) => p.status),
    );
    if (currentStatuses.every((s) => s.isGranted)) {
      return BtPermissionOutcome.granted;
    }

    final requested = await _androidPermissions.request();

    final allGranted = _androidPermissions.every(
      (p) => requested[p]?.isGranted == true,
    );
    if (allGranted) {
      return BtPermissionOutcome.granted;
    }

    final anyPermanentlyDenied = _androidPermissions.any(
      (p) => requested[p]?.isPermanentlyDenied == true,
    );
    if (anyPermanentlyDenied) {
      return BtPermissionOutcome.permanentlyDenied;
    }

    return BtPermissionOutcome.denied;
  }

  static Future<bool> isAnyPermanentlyDenied() async {
    if (!Platform.isAndroid) return false;
    final statuses = await Future.wait(
      _androidPermissions.map((p) => p.status),
    );
    return statuses.any((s) => s.isPermanentlyDenied);
  }
}