import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:dbnus/core/network/models/razorpay_merchant_details.dart';
import 'package:dbnus/core/models/route_model.dart';
import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/features/payment_gateway/presentation/pages/rayzorpay/rayzorpay.dart'
    deferred as rayzorpay;
import 'package:dbnus/features/payment_gateway/data/models/web_view_payment_gateway_model.dart';
import 'package:dbnus/features/payment_gateway/presentation/pages/web_view_payment_gateway/web_view_payment_gateway.dart'
    deferred as web_view_payment_gateway;
import 'package:dbnus/core/services/JsService/provider/js_provider.dart'
    deferred as js_provider;
import 'package:dbnus/core/services/context_service.dart';
import 'package:dbnus/core/services/crash/ui/crash_ui.dart'
    deferred as crash_ui;
import 'package:dbnus/shared/ui/molecules/error/error_route_widget.dart'
    deferred as error_route_widget;
import 'package:dbnus/navigation/router_manager.dart';
import 'package:dbnus/navigation/router_name.dart';
import 'package:dbnus/navigation/custom_router/web/custom_router_web.dart';

class CustomRoute {
  /// Manually navigating back always returns `[1]` as the default value in `[App]`,
  /// ensuring a consistent behavior across the application.
  /// If a `result` is provided, it will be used instead of `[1]` on non-web platforms.
  static Future<void> back<T extends Object?>([T? result]) async {
    assert(!kIsWeb || result == null,
        'Passing a result is not allowed on the web.');

    try {
      if (kIsWeb) {
        bool canBack = await CustomRouterWeb().canBack();
        if (canBack) {
          // Remove history only if we are actually moving back
          if (RouterManager.getInstance.routeHistory.isNotEmpty) {
            RouterManager.getInstance.routeHistory.removeLast();
          }
          CustomRouterWeb().back();
        } else {
          await clearAndNavigateName(RouteName.initialView);
        }
      } else {
        final router = RouterManager.getInstance.router;
        final navState = RouterManager.rootNavigatorKey.currentState;

        // Ensure we don't pop during a frame build (fixes MIUI "jank" pops)
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (router.canPop()) {
            if (RouterManager.getInstance.routeHistory.isNotEmpty) {
              RouterManager.getInstance.routeHistory.removeLast();
            }
            router.pop(result ?? 1);
          } else if (navState != null && navState.canPop()) {
            if (RouterManager.getInstance.routeHistory.isNotEmpty) {
              RouterManager.getInstance.routeHistory.removeLast();
            }
            navState.pop(result ?? 1);
          } else {
            await clearAndNavigateName(RouteName.initialView);
          }
        });
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
      await clearAndNavigateName(RouteName.initialView);
    }
  }

  static Future<void> secBack() async {
    await back();
    await back();
  }

  static Future<void> clearAndNavigateName(String name,
      {Map<String, String> pathParameters = const <String, String>{},
      Map<String, dynamic> queryParameters = const <String, dynamic>{},
      Object? extra}) async {
    RouterManager.getInstance.routeHistory.clear();
    if (!kIsWeb) {
      RouterManager routerManager = RouterManager.getInstance;
      routerManager.router.goNamed(name,
          queryParameters: queryParameters,
          pathParameters: pathParameters,
          extra: extra);
    } else {
      await js_provider.loadLibrary();
      await js_provider.JsProvider.clearSessionStorageKey("routeHistory");
      RouterManager routerManager = RouterManager.getInstance;
      routerManager.router.goNamed(name,
          queryParameters: queryParameters,
          pathParameters: pathParameters,
          extra: extra);
    }
  }

  static Future<void> clearAndNavigateGo(String location,
      {Object? extra}) async {
    RouterManager.getInstance.routeHistory.clear();
    if (!kIsWeb) {
      RouterManager routerManager = RouterManager.getInstance;
      routerManager.router.go(location, extra: extra);
    } else {
      await js_provider.loadLibrary();
      await js_provider.JsProvider.clearSessionStorageKey("routeHistory");
      RouterManager routerManager = RouterManager.getInstance;
      routerManager.router.go(location, extra: extra);
    }
  }

  static Future<MaterialPageRoute> _getRoute(
      {required String name, dynamic arguments}) async {
    switch (name) {
      case RouteName.rayzorPay:
        await Future.wait(
            [rayzorpay.loadLibrary(), error_route_widget.loadLibrary()]);
        return MaterialPageRoute(builder: (_) {
          if (arguments is RazorpayMerchantDetails) {
            return rayzorpay.RayzorPay(razorpayMerchantDetails: arguments);
          } else {
            return error_route_widget.ErrorRouteWidget();
          }
        });
      case RouteName.webViewPaymentGateway:
        await Future.wait([
          web_view_payment_gateway.loadLibrary(),
          error_route_widget.loadLibrary()
        ]);
        return MaterialPageRoute(builder: (_) {
          if (arguments is WebViewPaymentGatewayModel) {
            return web_view_payment_gateway.WebViewPaymentGateway(
                webViewPaymentGatewayModel: arguments);
          } else {
            return error_route_widget.ErrorRouteWidget();
          }
        });
      case RouteName.error:
        await Future.wait(
            [crash_ui.loadLibrary(), error_route_widget.loadLibrary()]);
        return MaterialPageRoute(builder: (_) {
          if (arguments is Map<String, dynamic>) {
            return crash_ui.CrashUi(errorDetails: arguments);
          } else {
            return error_route_widget.ErrorRouteWidget();
          }
        });

      default:
        await error_route_widget.loadLibrary();
        return MaterialPageRoute(
            builder: (_) => error_route_widget.ErrorRouteWidget());
    }
  }

  static Future pushNamed({required String name, dynamic arguments}) async {
    RouterManager.getInstance.routeHistory
        .add(RouteModel(name: name, uri: Uri.parse(name)));
    final route = await CustomRoute._getRoute(name: name, arguments: arguments);
    await Navigator.push(CurrentContext().context, route);
    if (RouterManager.getInstance.routeHistory.isNotEmpty) {
      RouterManager.getInstance.routeHistory.removeLast();
    }
    return;
  }

  static String? currentRoute() {
    try {
      final String location =
          RouterManager.getInstance.routeHistory.last.uri.toString();
      return location;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  static RouteModel? previousRouteAtIndex({int index = 1}) {
    try {
      return RouterManager.getInstance.routeHistory.length >= (1 + index)
          ? RouterManager.getInstance.routeHistory[
              RouterManager.getInstance.routeHistory.length - (1 + index)]
          : null;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  static Future<void> navigateNamed(
    String name, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, dynamic> queryParameters = const <String, dynamic>{},
    Object? extra,
  }) async {
    GoRouter router = RouterManager.getInstance.router;
    if (kIsWeb) {
      router.goNamed(name,
          pathParameters: pathParameters,
          queryParameters: queryParameters,
          extra: extra);
    } else {
      await router.pushNamed(name,
          pathParameters: pathParameters,
          queryParameters: queryParameters,
          extra: extra);
    }
  }

  /// Navigates to the specified [location].
  ///
  /// Can navigate to a URI location with optional query parameters,
  /// e.g. `/family/f2/person/p1?color=blue`.
  ///
  /// On web platforms:
  /// - If [strPreRouteState] is `true`, it pushes the [location] onto the router stack
  ///   and schedules a post-frame callback to replace the browser URL after a 500ms delay.
  /// - Otherwise, it uses `go` to navigate directly to the [location].
  ///
  /// On non-web platforms:
  /// - It pushes the [location] onto the router stack.
  ///
  /// [extra] can be used to pass additional data/state to the destination route.
  static Future<void> navigate(
    String location, {
    bool? strPreRouteState,
    Object? extra,
  }) async {
    if (kIsWeb) {
      if (strPreRouteState == true) {
        RouterManager.getInstance.router.push(location, extra: extra);
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
          await Future.delayed(Duration(milliseconds: 500));
          await js_provider.loadLibrary();
          js_provider.JsProvider.replaceCurrentUrl(path: location);
        });
      } else {
        RouterManager.getInstance.router.go(location, extra: extra);
      }
    } else {
      await RouterManager.getInstance.router.push(location, extra: extra);
    }
  }
}
