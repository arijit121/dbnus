import 'dart:async';
import 'dart:ui' as ui;

import 'package:app_links/app_links.dart' deferred as app_links show AppLinks;
import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:dbnus/firebase_options.dart' deferred as firebase_options;
import 'package:firebase_core/firebase_core.dart'
    deferred as firebase_core
    show Firebase;
import 'package:firebase_crashlytics/firebase_crashlytics.dart'
    deferred as firebase_crashlytics
    show FirebaseCrashlytics;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dbnus/shared/constants/theme_const.dart';
import 'package:dbnus/core/network/connection/bloc/connection_bloc.dart';
import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/navigation/custom_router/custom_route.dart';
import 'package:dbnus/navigation/router_manager.dart';
import 'package:dbnus/navigation/router_name.dart';
import 'package:dbnus/core/localization/bloc/localization_bloc.dart';
import 'package:dbnus/core/localization/app_localizations/app_localizations.dart';
import 'package:dbnus/core/localization/utils/localization_utils.dart';
import 'package:dbnus/core/services/app_updater.dart' deferred as app_updater;
import 'package:dbnus/core/services/crash/utils/crash_utils.dart'
    deferred as crash_utils;
import 'package:dbnus/core/services/download_handler.dart'
    deferred as download_handler;
import 'package:dbnus/core/services/firebase_service.dart'
    deferred as firebase_service;
import 'package:dbnus/core/services/notification_handler.dart'
    deferred as notification_handler;
import 'package:dbnus/core/services/redirect_engine.dart'
    deferred as redirect_engine;
import 'package:dbnus/core/storage/localCart/bloc/local_cart_bloc.dart';
import 'package:dbnus/shared/utils/pop_up_items.dart' deferred as pop_up_items;
import 'package:dbnus/shared/utils/text_utils.dart';
import 'core/services/crash/utils/crashlytics_error_classifier.dart'
    deferred as crashlytics_error_classifier;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Future.wait([
    firebase_core.loadLibrary(),
    firebase_options.loadLibrary(),
    firebase_service.loadLibrary(),
  ]);
  await firebase_core.Firebase.initializeApp(
      options: firebase_options.DefaultFirebaseOptions.currentPlatform);
  firebase_service.FirebaseService.showNotification(message);
  AppLog.i("On Background Message Id : ${message.messageId}");
}

Future<void> main() async {
   if (kDebugMode) {
    MarionetteBinding.ensureInitialized();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  await Future.wait([
    firebase_core.loadLibrary(),
    firebase_options.loadLibrary(),
    firebase_service.loadLibrary(),
    notification_handler.loadLibrary(),
    download_handler.loadLibrary(),
  ]);
  await firebase_core.Firebase.initializeApp(
      options: firebase_options.DefaultFirebaseOptions.currentPlatform);
  // await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  // FirebaseMessaging.instance.setAutoInitEnabled(false);
  FirebaseMessaging.onMessageOpenedApp.listen((event) async {
    if (event.data.containsKey("ActionURL")) {
      await redirect_engine.loadLibrary();
      redirect_engine.RedirectEngine.redirectRoutes(
        redirectUrl: Uri.parse(event.data["ActionURL"]),
        delayedSeconds: 4,
      );
    }
  });
  await firebase_service.FirebaseService.getInitialMessage();
  await notification_handler.NotificationHandler.initiateNotification();
  await download_handler.DownloadHandler().config();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const MyApp());
  await crash_utils.loadLibrary();
  crash_utils.CrashUtils.setValue(value: false);
  FlutterError.onError = (errorDetails) async {
    final exception = errorDetails.exception;
    final library = errorDetails.library;

    AppLog.e("library: $library | error: $exception",
        tag: "FlutterError.onError");

    // Exception-level classification: recoverable operational errors → non-fatal.
    await crashlytics_error_classifier.loadLibrary();
    final bool exceptionFatal = errorDetails.silent
        ? false
        : crashlytics_error_classifier.CrashlyticsErrorClassifier.isFatal(
            exception);
    if (exceptionFatal) {
      AppLog.e(
        "${errorDetails.exception}",
        tag: "Serious Error",
        error: errorDetails.exception,
        stackTrace: errorDetails.stack,
      );
      if (!kDebugMode) {
        await firebase_crashlytics.loadLibrary();
        firebase_crashlytics.FirebaseCrashlytics.instance
            .recordFlutterFatalError(errorDetails);
      }
      await crash_utils.loadLibrary();
      crash_utils.CrashUtils.navigateToCrashPage({
        "error": "${errorDetails.exception}",
        "stack": "${errorDetails.stack}",
      });
    } else {
      AppLog.e(
        "${errorDetails.exception}",
        tag: "Error",
        error: errorDetails.exception,
        stackTrace: errorDetails.stack,
      );
      if (!kDebugMode) {
        await firebase_crashlytics.loadLibrary();
        firebase_crashlytics.FirebaseCrashlytics.instance
            .recordFlutterError(errorDetails);
      }
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (!kDebugMode) {
      firebase_crashlytics.loadLibrary().then((_) {
        firebase_crashlytics.FirebaseCrashlytics.instance
            .recordError(error, stack);
      });
    }
    AppLog.e("$error", error: error, stackTrace: stack, tag: "Error");
    return true;
  };
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  ui.FlutterView? _view;
  static const double kOrientationLockBreakpoint = 600;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      SystemChrome.setSystemUIOverlayStyle(ThemeConst.systemOverlayStyle);
      BackButtonInterceptor.add(myInterceptor);
      await app_updater.loadLibrary();
      await app_updater.AppUpdater.startUpdate();
      FirebaseMessaging.onMessage.listen((message) async {
        AppLog.i("On Message Id : ${message.messageId}");
        await firebase_service.loadLibrary();
        firebase_service.FirebaseService.showNotification(message);
      });
      await app_links.loadLibrary();
      app_links.AppLinks().uriLinkStream.listen((uri) async {
        await redirect_engine.loadLibrary();
        redirect_engine.RedirectEngine.redirectRoutes(redirectUrl: uri);
      });
      Future.delayed(const Duration(seconds: 2), () {
        lateCall();
      });
    });
    WidgetsBinding.instance.addObserver(this);
    super.initState();
  }

  Future<void> lateCall() async {
    await Future.wait([
      firebase_crashlytics.loadLibrary(),
      firebase_service.loadLibrary(),
      notification_handler.loadLibrary(),
    ]);
    await firebase_crashlytics.FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(true);
    await firebase_service.FirebaseService.setAnalyticsCollectionEnabled();
    await notification_handler.NotificationHandler.requestPermissions();
    await firebase_service.FirebaseService.generateToken();
  }

  @override
  void dispose() {
    BackButtonInterceptor.remove(myInterceptor);
    WidgetsBinding.instance.removeObserver(this);
    _view = null;
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _view = View.maybeOf(context);
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final ui.Display? display = _view?.display;
    if (display == null) {
      return;
    }
    if (display.size.width / display.devicePixelRatio <
        kOrientationLockBreakpoint) {
      SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  bool _isExitAppDialogOpen = false;

  bool myInterceptor(bool stopDefaultButtonEvent, RouteInfo info) {
    if (CustomRoute.currentRoute() == RouteName.initialView) {
      if (!_isExitAppDialogOpen) {
        _isExitAppDialogOpen = true;
        pop_up_items.loadLibrary().then((_) {
          pop_up_items.PopUpItems.cupertinoPopup(
              cancelBtnPresses: () {
                _isExitAppDialogOpen = false;
              },
              okBtnPressed: () {
                SystemChannels.platform.invokeMethod('SystemNavigator.pop');
              },
              title: "Confirm Exit",
              content: "Do you want to close the app?",
              okBtnText: "Yes");
        });
      }
      return true;
    } else if (RouterManager.getInstance.router.canPop() == true) {
      return false;
    } else {
      CustomRoute.clearAndNavigateName(RouteName.initialView);
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (BuildContext context) =>
              LocalCartBloc()..add(InItLocalCartEvent()),
        ),
        BlocProvider(
          lazy: false,
          create: (BuildContext context) =>
              LocalizationBloc()..add(InitLocalization()),
        ),
        BlocProvider(
          lazy: false,
          create: (BuildContext context) =>
              ConnectionBloc()..add(InitConnection()),
        ),
      ],
      child: BlocBuilder<LocalizationBloc, LocalizationState>(
        builder: (context, localizationState) {
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            locale: localizationState.locale.value ??
                LocalizationUtils.supportedLocales.first,
            localizationsDelegates: const [
              ...AppLocalizations.localizationsDelegates,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: LocalizationUtils.supportedLocales,
            title: TextUtils.appTitle,
            themeMode: ThemeMode.light,
            theme: ThemeConst.theme,
            darkTheme: ThemeConst.darkTheme,
            routerConfig: RouterManager.getInstance.router,
          );
        },
      ),
    );
  }
}
