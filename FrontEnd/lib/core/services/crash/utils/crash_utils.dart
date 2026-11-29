import 'dart:convert';

import 'package:dbnus/navigation/custom_router/custom_route.dart'
    deferred as custom_route;
import 'package:shared_preferences/shared_preferences.dart'
    deferred as shared_preferences
    show SharedPreferences;

import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/navigation/router_name.dart';

class CrashUtils {
  static const String crashUiKey = "CrashUiKeyPref";
  static const String crashKey = "CrashKey";

  static Future<void> setValue({required bool value}) async {
    await shared_preferences.loadLibrary();
    final prefs = await shared_preferences.SharedPreferences.getInstance();
    prefs.setBool(crashUiKey, value);
  }

  static Future<void> navigateToCrashPage(Map<String, dynamic>? args) async {
    await Future.wait(
        [shared_preferences.loadLibrary(), custom_route.loadLibrary()]);
    final prefs = await shared_preferences.SharedPreferences.getInstance();
    bool nav = prefs.getBool(crashUiKey) ?? false;
    await CrashUtils.setValue(value: true);

    if (!nav) {
      custom_route.CustomRoute.pushNamed(
          name: RouteName.error, arguments: args);
    }
  }

  static Future<void> logCrash({Map<String, dynamic>? args}) async {
    await Future.wait(
        [shared_preferences.loadLibrary(), custom_route.loadLibrary()]);
    Map<String, dynamic> body = args ?? {};
    body.addAll({"current_route": custom_route.CustomRoute.currentRoute()});
    final prefs = await shared_preferences.SharedPreferences.getInstance();
    await prefs.setString(crashKey, json.encode(body));
    AppLog.i(body, tag: "Log Crash");
  }
}
