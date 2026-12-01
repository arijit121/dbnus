import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart'
    as network_info_plus
    show NetworkInfo;

import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/core/services/value_handler.dart';
import 'package:dbnus/core/storage/local_preferences.dart';
import 'package:dbnus/core/network/api_client/imp/api_repo_imp.dart';
import 'package:dbnus/core/network/api_client/repo/api_repo.dart';
import 'package:dbnus/core/network/connection/connection_status.dart';

import '../../../services/JsService/provider/js_provider.dart';

class ConnectionUtils {
  Future<void> setIpV4(String ipV4) async {
    await LocalPreferences()
        .setString(key: LocalPreferences.ssIpV4, value: ipV4);
  }

  Future<String?> getIpV4() async {
    String? ssIpV4 = await LocalPreferences()
        .getString(key: LocalPreferences.ssIpV4);
    if (!ValueHandler.isTextNotEmptyOrNull(ssIpV4)) {
      ssIpV4 = await fetchWifiIpV4();
      if (ValueHandler.isTextNotEmptyOrNull(ssIpV4)) {
        await setIpV4(ssIpV4!);
      }
    }
    return ssIpV4;
  }

  Future<void> setIpV6(String ipV6) async {
    await LocalPreferences()
        .setString(key: LocalPreferences.ssIpV6, value: ipV6);
  }

  Future<String?> getIpV6() async {
    String? ssIpV6 = await LocalPreferences()
        .getString(key: LocalPreferences.ssIpV6);
    if (!ValueHandler.isTextNotEmptyOrNull(ssIpV6)) {
      ssIpV6 = await fetchWifiIpV6();
      if (ValueHandler.isTextNotEmptyOrNull(ssIpV6)) {
        await setIpV6(ssIpV6!);
      }
    }
    if (ssIpV6 != "NO-IP-V6") {
      return ssIpV6;
    }
    return null;
  }

  Future<void> setIp(String ip) async {
    await LocalPreferences()
        .setString(key: LocalPreferences.ssIp, value: ip);
  }

  Future<String?> getIp() async {
    String? ssIp = await LocalPreferences()
        .getString(key: LocalPreferences.ssIp);
    if (!ValueHandler.isTextNotEmptyOrNull(ssIp)) {
      ssIp = await fetchWifiIp();
      if (ValueHandler.isTextNotEmptyOrNull(ssIp)) {
        await setIp(ssIp!);
      }
    }
    return ssIp;
  }

  Future<String?> fetchWifiIp() async {
    String? wifiIp;
    try {
      if (kIsWeb) {
        wifiIp = await JsProvider.getIP();
      } else {
        final info = network_info_plus.NetworkInfo();
        wifiIp = await info.getWifiIP();
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return wifiIp ??
        await _getIpFromInternet(
            tag: 'WifiIp', uri: 'https://api64.ipify.org?format=json');
  }

  Future<String?> fetchWifiIpV4() async {
    String? wifiIpV4;
    try {
      if (kIsWeb) {
        wifiIpV4 = await JsProvider.getIPv4();
      } else {
        final info = network_info_plus.NetworkInfo();
        wifiIpV4 = await info.getWifiIP();
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return wifiIpV4 ??
        await _getIpFromInternet(
            tag: 'WifiIpV4', uri: 'https://api.ipify.org?format=json');
  }

  Future<String?> fetchWifiIpV6() async {
    String? wifiIpV6;
    try {
      if (kIsWeb) {
        wifiIpV6 = await JsProvider.getIPv6();
      } else {
        final info = network_info_plus.NetworkInfo();
        wifiIpV6 = await info.getWifiIPv6();
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return wifiIpV6 ??
        (kIsWeb
            ? "NO-IP-V6"
            : await _getIpFromInternet(
                tag: 'WifiIpV6', uri: 'https://api6.ipify.org?format=json'));
  }

  Future<String?> _getIpFromInternet(
      {required String tag, required String uri}) async {
    final connectionStatus = ConnectionStatus.getInstance;
    bool onlineStatus = await connectionStatus.checkConnection();
    if (onlineStatus) {
      final response = await ApiEngine.instance
          .callApi(tag: tag, uri: uri, method: Method.get);
      if (response?.responseString != null && response?.statusCode == 200) {
        var v = json.decode(response?.responseString ?? "");
        return v['ip'];
      }
    }
    return null;
  }
}
