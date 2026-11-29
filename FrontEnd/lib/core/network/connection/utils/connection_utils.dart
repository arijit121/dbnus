import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart'
    deferred as network_info_plus
    show NetworkInfo;

import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/core/services/value_handler.dart'
    deferred as value_handler;
import 'package:dbnus/core/storage/local_preferences.dart'
    deferred as local_preferences;
import 'package:dbnus/core/network/api_client/imp/api_repo_imp.dart'
    deferred as api_repo_imp;
import 'package:dbnus/core/network/api_client/repo/api_repo.dart'
    deferred as api_repo;
import 'package:dbnus/core/network/connection/connection_status.dart'
    deferred as connection_status;

import '../../../services/JsService/provider/js_provider.dart'
    deferred as js_provider;

class ConnectionUtils {
  Future<void> setIpV4(String ipV4) async {
    await local_preferences.loadLibrary();
    await local_preferences.LocalPreferences()
        .setString(key: local_preferences.LocalPreferences.ssIpV4, value: ipV4);
  }

  Future<String?> getIpV4() async {
    await Future.wait(
        [local_preferences.loadLibrary(), value_handler.loadLibrary()]);
    String? ssIpV4 = await local_preferences.LocalPreferences()
        .getString(key: local_preferences.LocalPreferences.ssIpV4);
    if (!value_handler.ValueHandler.isTextNotEmptyOrNull(ssIpV4)) {
      ssIpV4 = await fetchWifiIpV4();
      if (value_handler.ValueHandler.isTextNotEmptyOrNull(ssIpV4)) {
        await setIpV4(ssIpV4!);
      }
    }
    return ssIpV4;
  }

  Future<void> setIpV6(String ipV6) async {
    await local_preferences.loadLibrary();
    await local_preferences.LocalPreferences()
        .setString(key: local_preferences.LocalPreferences.ssIpV6, value: ipV6);
  }

  Future<String?> getIpV6() async {
    await Future.wait(
        [local_preferences.loadLibrary(), value_handler.loadLibrary()]);
    String? ssIpV6 = await local_preferences.LocalPreferences()
        .getString(key: local_preferences.LocalPreferences.ssIpV6);
    if (!value_handler.ValueHandler.isTextNotEmptyOrNull(ssIpV6)) {
      ssIpV6 = await fetchWifiIpV6();
      if (value_handler.ValueHandler.isTextNotEmptyOrNull(ssIpV6)) {
        await setIpV6(ssIpV6!);
      }
    }
    if (ssIpV6 != "NO-IP-V6") {
      return ssIpV6;
    }
    return null;
  }

  Future<void> setIp(String ip) async {
    await local_preferences.loadLibrary();
    await local_preferences.LocalPreferences()
        .setString(key: local_preferences.LocalPreferences.ssIp, value: ip);
  }

  Future<String?> getIp() async {
    await Future.wait(
        [local_preferences.loadLibrary(), value_handler.loadLibrary()]);
    String? ssIp = await local_preferences.LocalPreferences()
        .getString(key: local_preferences.LocalPreferences.ssIp);
    if (!value_handler.ValueHandler.isTextNotEmptyOrNull(ssIp)) {
      ssIp = await fetchWifiIp();
      if (value_handler.ValueHandler.isTextNotEmptyOrNull(ssIp)) {
        await setIp(ssIp!);
      }
    }
    return ssIp;
  }

  Future<String?> fetchWifiIp() async {
    String? wifiIp;
    try {
      if (kIsWeb) {
        await js_provider.loadLibrary();
        wifiIp = await js_provider.JsProvider.getIP();
      } else {
        await network_info_plus.loadLibrary();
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
        await js_provider.loadLibrary();
        wifiIpV4 = await js_provider.JsProvider.getIPv4();
      } else {
        await network_info_plus.loadLibrary();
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
        await js_provider.loadLibrary();
        wifiIpV6 = await js_provider.JsProvider.getIPv6();
      } else {
        await network_info_plus.loadLibrary();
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
    await Future.wait([
      connection_status.loadLibrary(),
      api_repo.loadLibrary(),
      api_repo_imp.loadLibrary()
    ]);
    final connectionStatus = connection_status.ConnectionStatus.getInstance;
    bool onlineStatus = await connectionStatus.checkConnection();
    if (onlineStatus) {
      final response = await api_repo.ApiEngine.instance
          .callApi(tag: tag, uri: uri, method: api_repo_imp.Method.get);
      if (response?.responseString != null && response?.statusCode == 200) {
        var v = json.decode(response?.responseString ?? "");
        return v['ip'];
      }
    }
    return null;
  }
}
