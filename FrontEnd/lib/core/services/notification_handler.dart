import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:firebase_messaging/firebase_messaging.dart'
    deferred as firebase_messaging
    show FirebaseMessaging;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' deferred as http show get;
import 'package:path_provider/path_provider.dart'
    deferred as path_provider
    show getApplicationDocumentsDirectory;

import 'package:dbnus/core/models/custom_notification_model.dart';
import 'package:dbnus/core/services/redirect_engine.dart'
    deferred as redirect_engine;
import 'package:dbnus/core/services/value_handler.dart'
    deferred as value_handler;

AndroidNotificationChannel channel = const AndroidNotificationChannel(
    'dbnus_app', // id
    'dbnus_local_notification', // name
    description: 'dbnus app local notification', // description
    importance: Importance.high,
    ledColor: Colors.transparent);
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

final StreamController<String?> selectNotificationStream =
    StreamController<String?>.broadcast();
bool isFlutterLocalNotificationsInitialized = false;

String navigationActionId = 'id_3';
String darwinNotificationCategoryPlain = 'plainCategory';
String darwinNotificationCategoryText = 'textCategory';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  AppLog.i(notificationResponse.payload, tag: "Payload");
}

class NotificationHandler {
  static Future<void> initiateNotification() async {
    await NotificationHandler.setupFlutterNotifications();
    // await requestPermissions();
    NotificationHandler._configureSelectNotificationSubject();
  }

  static Future<void> setupFlutterNotifications() async {
    if (isFlutterLocalNotificationsInitialized) {
      return;
    }

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher_monochrome');

    final List<DarwinNotificationCategory> darwinNotificationCategories =
        <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        darwinNotificationCategoryText,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.text(
            'text_1',
            'Action 1',
            buttonTitle: 'Send',
            placeholder: 'Placeholder',
          ),
        ],
      ),
      DarwinNotificationCategory(
        darwinNotificationCategoryPlain,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('id_1', 'Action 1'),
          DarwinNotificationAction.plain(
            'id_2',
            'Action 2 (destructive)',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
            },
          ),
          DarwinNotificationAction.plain(
            navigationActionId,
            'Action 3 (foreground)',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            'id_4',
            'Action 4 (auth required)',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.authenticationRequired,
            },
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      )
    ];

    final DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: darwinNotificationCategories,
    );

    final InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
      macOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse:
          (NotificationResponse notificationResponse) {
        selectNotificationStream.add(notificationResponse.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    isFlutterLocalNotificationsInitialized = true;
  }

  static void _configureSelectNotificationSubject() {
    selectNotificationStream.stream.listen((String? payload) async {
      if (payload != null && payload.isNotEmpty) {
        await redirect_engine.loadLibrary();
        redirect_engine.RedirectEngine.redirectRoutes(
            redirectUrl: Uri.parse(payload), delayedSeconds: 3);
      }
    });

    flutterLocalNotificationsPlugin
        .getNotificationAppLaunchDetails()
        .then((value) async {
      var payload = value?.notificationResponse?.payload;

      if (payload != null && payload.isNotEmpty) {
        await redirect_engine.loadLibrary();
        redirect_engine.RedirectEngine.redirectRoutes(
            redirectUrl: Uri.parse(payload), delayedSeconds: 4);
      }
    });
  }

  static Future<void> requestPermissions() async {
    if (Platform.isIOS || Platform.isMacOS) {
      await firebase_messaging.loadLibrary();
      await firebase_messaging.FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (Platform.isIOS) {
        await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            );
      } else if (Platform.isMacOS) {
        await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            );
      }
    } else if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      final bool? granted =
          await androidImplementation?.requestNotificationsPermission();
    }
  }

  /// Return notification Id
  static Future<int?> showUpdateFlutterNotification(
      CustomNotificationModel notificationModel,
      {int? notificationId}) async {
    if (Platform.isAndroid && notificationModel.title != null) {
      return await NotificationHandler._showUpdateNotificationAndroid(
          notificationModel,
          notificationId: notificationId);
    } else if (Platform.isIOS && notificationModel.title != null) {
      return await NotificationHandler._showUpdateNotificationIos(
          notificationModel,
          notificationId: notificationId);
    }
    return null;
  }

  /// Return notification Id
  static Future<int> _showUpdateNotificationIos(
      CustomNotificationModel notificationModel,
      {int? notificationId}) async {
    await value_handler.loadLibrary();
    int tempNotificationId = notificationId ?? NotificationHandler.getId();
    bool isNotificationActive = (notificationId != null) &&
        (await NotificationHandler._isNotificationActive(notificationId));
    final String? bigPicturePath =
        value_handler.ValueHandler.isTextNotEmptyOrNull(
                notificationModel.imageUrl)
            ? await NotificationHandler._downloadAndSaveFile(
                notificationModel.imageUrl!, 'bigPicture.jpg')
            : null;

    final DarwinNotificationDetails darwinNotificationDetailsImage =
        DarwinNotificationDetails(
            subtitle: value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.bigText)
                ? value_handler.ValueHandler.parseHtmlToText(
                    notificationModel.message ?? "")
                : null,
            attachments: bigPicturePath != null
                ? <DarwinNotificationAttachment>[
                    DarwinNotificationAttachment(bigPicturePath,
                        hideThumbnail: false)
                  ]
                : null,
            sound: value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.sound)
                ? "${notificationModel.sound ?? ""}.aiff"
                : null,
            presentSound: !value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationId) &&
                value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.sound),
            presentAlert: !isNotificationActive,
            presentBadge: !isNotificationActive);
    final NotificationDetails notificationDetails = NotificationDetails(
      iOS: darwinNotificationDetailsImage,
    );

    await flutterLocalNotificationsPlugin.show(
        id: tempNotificationId,
        title: notificationModel.title ?? "",
        body: value_handler.ValueHandler.parseHtmlToText(
            notificationModel.bigText ?? notificationModel.message ?? ""),
        notificationDetails: notificationDetails,
        payload: notificationModel.actionURL);
    return tempNotificationId;
  }

  static Future<String> _downloadAndSaveFile(
      String url, String fileName) async {
    await Future.wait([path_provider.loadLibrary(), http.loadLibrary()]);
    final Directory directory =
        await path_provider.getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final response =
        await http.get(Uri.parse(url)).timeout(const Duration(minutes: 5));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static int getId() {
    int max = 2147483647;
    int min = 1000;
    Random rnd = Random();
    int r = min + rnd.nextInt(max - min);
    return r;
  }

  /// Return notification Id
  static Future<int> _showUpdateNotificationAndroid(
      CustomNotificationModel notificationModel,
      {int? notificationId}) async {
    await value_handler.loadLibrary();
    int tempNotificationId = notificationId ?? NotificationHandler.getId();
    bool isNotificationActive = (notificationId != null) &&
        (await NotificationHandler._isNotificationActive(notificationId));
    ByteArrayAndroidBitmap? bigPicture;
    if (value_handler.ValueHandler.isTextNotEmptyOrNull(
        notificationModel.imageUrl)) {
      Uint8List? byte = await NotificationHandler._getByteArrayFromUrl(
          notificationModel.imageUrl!);
      if (byte != null) {
        bigPicture = ByteArrayAndroidBitmap(byte);
      } else {
        bigPicture = null;
      }
    } else {
      bigPicture = null;
    }

    StyleInformation? styleInformation = bigPicture != null
        ? BigPictureStyleInformation(bigPicture,
            // largeIcon: largeIcon,
            contentTitle: notificationModel.title,
            summaryText: value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.bigText)
                ? notificationModel.bigText
                : notificationModel.message,
            htmlFormatContentTitle: true,
            htmlFormatSummaryText: true,
            htmlFormatContent: true,
            htmlFormatTitle: true)
        : value_handler.ValueHandler.isTextNotEmptyOrNull(
                notificationModel.bigText)
            ? BigTextStyleInformation(notificationModel.bigText ?? "",
                contentTitle: notificationModel.title,
                summaryText: notificationModel.message,
                htmlFormatTitle: true,
                htmlFormatBigText: true,
                htmlFormatContent: true,
                htmlFormatContentTitle: true,
                htmlFormatSummaryText: true)
            : null;

    AndroidNotificationChannel tempChannel = channel;
    if (value_handler.ValueHandler.isTextNotEmptyOrNull(
        notificationModel.sound)) {
      AndroidNotificationChannel dynamicChannel = AndroidNotificationChannel(
        "${channel.id}_${notificationModel.sound}", // id
        channel.name, // name
        description: "${channel.description}_sound_${notificationModel.sound}",
        // description
        importance: Importance.high,
        ledColor: Colors.transparent,
        sound: RawResourceAndroidNotificationSound(notificationModel.sound!),
        playSound: true,
      );
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(dynamicChannel);
      tempChannel = dynamicChannel;
    }

    AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(tempChannel.id, tempChannel.name,
            channelDescription: tempChannel.description,
            styleInformation: styleInformation,
            playSound: !isNotificationActive &&
                value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.sound),
            sound: value_handler.ValueHandler.isTextNotEmptyOrNull(
                    notificationModel.sound)
                ? RawResourceAndroidNotificationSound(notificationModel.sound!)
                : null,
            importance: isNotificationActive ? Importance.low : Importance.high,
            priority: isNotificationActive ? Priority.low : Priority.high,
            silent: isNotificationActive);

    NotificationDetails notificationDetails =
        NotificationDetails(android: androidNotificationDetails);

    await flutterLocalNotificationsPlugin.show(
        id: tempNotificationId,
        title: notificationModel.title ?? "",
        body: notificationModel.message ?? "",
        notificationDetails: notificationDetails,
        payload: notificationModel.actionURL);
    return tempNotificationId;
  }

  static Future<Uint8List?> _getByteArrayFromUrl(String url) async {
    try {
      await http.loadLibrary();
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(minutes: 5));
      return response.bodyBytes;
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  static Future<bool> _isNotificationActive(int notificationId) async {
    final List<ActiveNotification> activeNotifications =
        await flutterLocalNotificationsPlugin.getActiveNotifications();

    return activeNotifications.any((n) => n.id == notificationId);
  }

  static Future<bool> _isNotificationPending(int notificationId) async {
    final List<PendingNotificationRequest> pendingNotifications =
        await flutterLocalNotificationsPlugin.pendingNotificationRequests();

    return pendingNotifications.any((n) => n.id == notificationId);
  }
}
