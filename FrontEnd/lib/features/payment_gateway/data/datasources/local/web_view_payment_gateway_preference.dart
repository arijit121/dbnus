import 'dart:convert';

import 'package:dbnus/core/storage/local_preferences.dart';
import 'package:dbnus/features/payment_gateway/data/models/web_view_payment_gateway_model.dart';

class WebViewPaymentGatewayPreference {
  Future<void> set(
      WebViewPaymentGatewayModel webViewPaymentGatewayModel) async {
    await LocalPreferences().setString(
        key: LocalPreferences.webTryCatchPaymentData,
        value: json.encode(webViewPaymentGatewayModel.toJson()));
  }

  Future<WebViewPaymentGatewayModel> get() async {
    return WebViewPaymentGatewayModel.fromJson(
      json.decode(await LocalPreferences().getString(
              key: LocalPreferences.webTryCatchPaymentData) ??
          ""),
    );
  }

  Future<void> clear() async {
    await LocalPreferences().clearKey(
        key: LocalPreferences.webTryCatchPaymentData);
  }
}
