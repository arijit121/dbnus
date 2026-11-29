import 'package:permission_handler/permission_handler.dart';

/// All permissions supported by `package:permission_handler`.
enum AppPermission {
  @Deprecated('Use calendarWriteOnly and calendarFullAccess.')
  calendar,
  camera,
  contacts,
  location,
  locationAlways,
  locationWhenInUse,
  mediaLibrary,
  microphone,
  phone,
  photos,
  photosAddOnly,
  reminders,
  sensors,
  sms,
  speech,
  storage,
  ignoreBatteryOptimizations,
  notification,
  accessMediaLocation,
  activityRecognition,
  unknown,
  bluetooth,
  manageExternalStorage,
  systemAlertWindow,
  requestInstallPackages,
  appTrackingTransparency,
  criticalAlerts,
  accessNotificationPolicy,
  bluetoothScan,
  bluetoothAdvertise,
  bluetoothConnect,
  nearbyWifiDevices,
  videos,
  audio,
  scheduleExactAlarm,
  sensorsAlways,
  calendarWriteOnly,
  calendarFullAccess,
  assistant,
  backgroundRefresh,
  accessLocalNetwork,
}

/// Status model mirroring `PermissionStatus` without exporting extensions,
/// allowing callers to import `permission_service` with `deferred as`.
enum AppPermissionStatus {
  denied,
  granted,
  restricted,
  limited,
  permanentlyDenied,
  provisional;

  bool get isDenied => this == AppPermissionStatus.denied;
  bool get isGranted => this == AppPermissionStatus.granted;
  bool get isRestricted => this == AppPermissionStatus.restricted;
  bool get isLimited => this == AppPermissionStatus.limited;
  bool get isPermanentlyDenied => this == AppPermissionStatus.permanentlyDenied;
  bool get isProvisional => this == AppPermissionStatus.provisional;
}

/// Wrapper around `package:permission_handler` so callers can defer-load
/// permission logic without importing extension declarations directly.
class PermissionService {
  static AppPermissionStatus _mapStatus(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.denied:
        return AppPermissionStatus.denied;
      case PermissionStatus.granted:
        return AppPermissionStatus.granted;
      case PermissionStatus.restricted:
        return AppPermissionStatus.restricted;
      case PermissionStatus.limited:
        return AppPermissionStatus.limited;
      case PermissionStatus.permanentlyDenied:
        return AppPermissionStatus.permanentlyDenied;
      case PermissionStatus.provisional:
        return AppPermissionStatus.provisional;
    }
  }

  static Permission _resolve(AppPermission permission) {
    switch (permission) {
      // ignore: deprecated_member_use_from_same_package
      case AppPermission.calendar:
        // ignore: deprecated_member_use
        return Permission.calendar;
      case AppPermission.camera:
        return Permission.camera;
      case AppPermission.contacts:
        return Permission.contacts;
      case AppPermission.location:
        return Permission.location;
      case AppPermission.locationAlways:
        return Permission.locationAlways;
      case AppPermission.locationWhenInUse:
        return Permission.locationWhenInUse;
      case AppPermission.mediaLibrary:
        return Permission.mediaLibrary;
      case AppPermission.microphone:
        return Permission.microphone;
      case AppPermission.phone:
        return Permission.phone;
      case AppPermission.photos:
        return Permission.photos;
      case AppPermission.photosAddOnly:
        return Permission.photosAddOnly;
      case AppPermission.reminders:
        return Permission.reminders;
      case AppPermission.sensors:
        return Permission.sensors;
      case AppPermission.sms:
        return Permission.sms;
      case AppPermission.speech:
        return Permission.speech;
      case AppPermission.storage:
        return Permission.storage;
      case AppPermission.ignoreBatteryOptimizations:
        return Permission.ignoreBatteryOptimizations;
      case AppPermission.notification:
        return Permission.notification;
      case AppPermission.accessMediaLocation:
        return Permission.accessMediaLocation;
      case AppPermission.activityRecognition:
        return Permission.activityRecognition;
      case AppPermission.unknown:
        return Permission.unknown;
      case AppPermission.bluetooth:
        return Permission.bluetooth;
      case AppPermission.manageExternalStorage:
        return Permission.manageExternalStorage;
      case AppPermission.systemAlertWindow:
        return Permission.systemAlertWindow;
      case AppPermission.requestInstallPackages:
        return Permission.requestInstallPackages;
      case AppPermission.appTrackingTransparency:
        return Permission.appTrackingTransparency;
      case AppPermission.criticalAlerts:
        return Permission.criticalAlerts;
      case AppPermission.accessNotificationPolicy:
        return Permission.accessNotificationPolicy;
      case AppPermission.bluetoothScan:
        return Permission.bluetoothScan;
      case AppPermission.bluetoothAdvertise:
        return Permission.bluetoothAdvertise;
      case AppPermission.bluetoothConnect:
        return Permission.bluetoothConnect;
      case AppPermission.nearbyWifiDevices:
        return Permission.nearbyWifiDevices;
      case AppPermission.videos:
        return Permission.videos;
      case AppPermission.audio:
        return Permission.audio;
      case AppPermission.scheduleExactAlarm:
        return Permission.scheduleExactAlarm;
      case AppPermission.sensorsAlways:
        return Permission.sensorsAlways;
      case AppPermission.calendarWriteOnly:
        return Permission.calendarWriteOnly;
      case AppPermission.calendarFullAccess:
        return Permission.calendarFullAccess;
      case AppPermission.assistant:
        return Permission.assistant;
      case AppPermission.backgroundRefresh:
        return Permission.backgroundRefresh;
      case AppPermission.accessLocalNetwork:
        return Permission.accessLocalNetwork;
    }
  }

  static Future<bool> isGranted(AppPermission permission) async {
    return _resolve(permission).isGranted;
  }

  static Future<bool> isDenied(AppPermission permission) async {
    return _resolve(permission).isDenied;
  }

  static Future<bool> isPermanentlyDenied(AppPermission permission) async {
    return _resolve(permission).isPermanentlyDenied;
  }

  static Future<bool> isRestricted(AppPermission permission) async {
    return _resolve(permission).isRestricted;
  }

  static Future<bool> isLimited(AppPermission permission) async {
    return _resolve(permission).isLimited;
  }

  static Future<bool> isProvisional(AppPermission permission) async {
    return _resolve(permission).isProvisional;
  }

  static Future<bool> shouldShowRequestRationale(AppPermission permission) async {
    return _resolve(permission).shouldShowRequestRationale;
  }

  static Future<bool> request(AppPermission permission) async {
    final result = await _resolve(permission).request();
    return result.isGranted;
  }

  static Future<AppPermissionStatus> requestStatus(
      AppPermission permission) async {
    final result = await _resolve(permission).request();
    return _mapStatus(result);
  }

  static Future<AppPermissionStatus> status(AppPermission permission) async {
    final current = await _resolve(permission).status;
    return _mapStatus(current);
  }

  static Future<Map<AppPermission, AppPermissionStatus>> requestMultiple(
      List<AppPermission> permissions) async {
    final resolved = {for (final p in permissions) _resolve(p): p};
    final results = await resolved.keys.toList().request();
    return {
      for (final entry in resolved.entries)
        entry.value: _mapStatus(results[entry.key] ?? PermissionStatus.denied),
    };
  }

  static Future<bool> openSettings() => openAppSettings();
}
