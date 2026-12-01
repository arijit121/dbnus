import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart'
    as device_info_plus
    show DeviceInfoPlugin;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_udid/flutter_udid.dart' as flutter_udid;
import 'package:geolocator/geolocator.dart';
import 'package:package_info_plus/package_info_plus.dart'
    as package_info_plus
    show PackageInfo;
import 'package:uuid/uuid.dart' as uuid;

import 'package:dbnus/core/network/connection/connection_status.dart';

// import 'package:dbnus/core/network/models/api_return_model.dart';
import 'package:dbnus/core/network/connection/utils/connection_utils.dart';
import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/core/services/JsService/provider/js_provider.dart';
import 'package:dbnus/core/services/value_handler.dart';
import 'package:dbnus/core/storage/local_preferences.dart';
import 'package:dbnus/shared/utils/screen_utils.dart';

import '../services/context_service.dart';

class AppConfig {
  Future<String?> getAppVersion() async {
    try {
      final packageInfo = await package_info_plus.PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getAppPackageName() async {
    try {
      final packageInfo = await package_info_plus.PackageInfo.fromPlatform();
      return packageInfo.packageName;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getAppVersionCode() async {
    try {
      final packageInfo = await package_info_plus.PackageInfo.fromPlatform();
      return packageInfo.buildNumber;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> _getBrowserId() async {
    try {
      String? browserId = await LocalPreferences()
          .getString(key: LocalPreferences.browserId);
      if (ValueHandler.isTextNotEmptyOrNull(browserId)) {
        return browserId;
      } else {
        String? browserId = await JsProvider.getDeviceId();
        await LocalPreferences().setString(
            key: LocalPreferences.browserId,
            value: browserId ?? uuid.Uuid().v4());
        return browserId;
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      String id = uuid.Uuid().v4();
      await LocalPreferences().setString(
          key: LocalPreferences.browserId, value: id);
      return id;
    }
  }

  Future<String?> getUserAgent() async {
    try {
      if (!kIsWeb) {
        final appName = await getAppPackageName();
        final appVersionName = await getAppVersion();
        final appVersionCode = await getAppVersionCode();
        final osName = getOsName();
        final osVersion = await getDeviceOsInfo();
        final deviceName = await getDeviceName();

        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        String deviceManufacturer = '';
        String deviceModel = '';

        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          deviceManufacturer = androidInfo.manufacturer;
          deviceModel = androidInfo.model;
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          deviceManufacturer = 'Apple';
          deviceModel = iosInfo.model;
        } else if (Platform.isMacOS) {
          final macOsInfo = await deviceInfo.macOsInfo;
          deviceManufacturer = 'Apple';
          deviceModel = macOsInfo.model;
        } else if (Platform.isWindows) {
          final windowsInfo = await deviceInfo.windowsInfo;
          deviceManufacturer = 'PC';
          deviceModel = windowsInfo.productName;
        } else if (Platform.isLinux) {
          final linuxInfo = await deviceInfo.linuxInfo;
          deviceManufacturer = 'Linux';
          deviceModel = linuxInfo.name;
        }

        final deviceResolution = '${getDeviceWidth()}x${getDeviceHeight()}';
        final devicePixelRatio =
            View.of(CurrentContext().context).devicePixelRatio;

        return '$appName/$appVersionName '
            '($osName $osVersion; $deviceName; build:$appVersionCode) '
            'oem/$deviceManufacturer '
            'model/$deviceModel '
            'screen/$deviceResolution/$devicePixelRatio';
      } else {
        return JsProvider.getUserAgent();
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getAppType() async {
    ///web, msite, android, ios
    try {
      if (kIsWeb) {
        if (JsProvider.isMobile()) {
          return "msite";
        } else {
          return "web";
        }
      } else {
        return Platform.operatingSystem;
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  String? getOsName() {
    try {
      if (kIsWeb) {
        return "web";
      } else {
        return Platform.operatingSystem;
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  Future<String?> getDeviceId() async {
    try {
      if (kIsWeb) {
        return await _getBrowserId();
      }
      String? deviceId;

      deviceId = await flutter_udid.FlutterUdid.udid;
      return deviceId;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getDeviceName() async {
    try {
      if (kIsWeb) {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final webInfo = await deviceInfo.webBrowserInfo;
        return '${webInfo.browserName.name} - ${webInfo.platform}';
      } else if (Platform.isAndroid) {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.model;
      } else {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final iosInfo = await deviceInfo.iosInfo;

        return iosInfo.utsname.machine;
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  Future<String?> getDeviceOsInfo() async {
    try {
      if (kIsWeb) {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final webInfo = await deviceInfo.webBrowserInfo;
        return '${webInfo.platform} ${webInfo.userAgent}';
      } else if (Platform.isAndroid) {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.version.release;
      } else {
        final deviceInfo = device_info_plus.DeviceInfoPlugin();
        final iosInfo = await deviceInfo.iosInfo;

        return iosInfo.systemVersion;
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  String? getDeviceWidth() {
    try {
      return ScreenUtils.aw().toString();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  String? getDeviceHeight() {
    try {
      return ScreenUtils.ah().toString();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getNetworkInfo() async {
    try {
      final connectionStatus = ConnectionStatus.getInstance;
      String networkInfo = await connectionStatus.getNetworkInfo();
      return networkInfo;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getWifiIp() async {
    try {
      return await ConnectionUtils().getIp();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getWifiIpV4() async {
    try {
      return await ConnectionUtils().getIpV4();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<String?> getWifiIpV6() async {
    try {
      return await ConnectionUtils().getIpV6();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }

  Future<Position?> getCurrentPosition({bool? handleDeniedForever}) async {
    try {
      LocationPermission permission;
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return Future.error('Location permissions are denied.');
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (kIsWeb || handleDeniedForever != true) {
          permission = await Geolocator.requestPermission();
        } else {
          await Geolocator.openAppSettings();
          permission = await Geolocator.checkPermission();
        }
        if (permission == LocationPermission.deniedForever) {
          return Future.error(
              'Location permissions are permanently denied, we cannot request permissions.');
        }
      }

      return await Geolocator.getCurrentPosition();
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      return null;
    }
  }
}
