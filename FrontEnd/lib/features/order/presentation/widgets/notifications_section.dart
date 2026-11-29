import 'package:material_ui/material_ui.dart';
import 'package:dbnus/shared/constants/assects_const.dart';

import 'package:dbnus/shared/constants/color_const.dart';
import 'package:dbnus/shared/constants/api_url_const.dart';
import 'package:dbnus/core/models/custom_notification_model.dart'
    deferred as custom_notification_model;
import 'package:dbnus/core/services/download_handler.dart'
    deferred as download_handler;
import 'package:dbnus/core/services/notification_handler.dart'
    deferred as notification_handler;

import '../../../../core/services/audio_service.dart'
    deferred as audio_service;
import '../../../../core/services/vibration_service.dart'
    deferred as vibration_service;
import 'order_tool_tile.dart';

class NotificationsSection extends StatefulWidget {
  const NotificationsSection({super.key});

  @override
  State<NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<NotificationsSection> {
  int? notificationId;

  Widget _buildDivider() =>
      const Divider(height: 1, indent: 56, color: ColorConst.lineGrey);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColorConst.cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          OrderToolTile(
            icon: AssetsConst.featherDownload,
            title: "Download PDF",
            subtitle: "Download sample 1MB PDF file",
            color: ColorConst.lightBlue,
            onTap: () async {
              await download_handler.loadLibrary();
              download_handler.DownloadHandler.download(
                  downloadUrl:
                      "https://file-examples.com/storage/fea01aba4069c2c9293af8d/2017/10/file-example_PDF_1MB.pdf");
            },
          ),
          _buildDivider(),
          OrderToolTile(
            icon: AssetsConst.featherBell,
            title: "Show Notification",
            subtitle: "Display a sample push notification",
            color: ColorConst.violate,
            onTap: () async {
              await Future.wait([
                notification_handler.loadLibrary(),
                custom_notification_model.loadLibrary(),
              ]);
              int? newId = await notification_handler
                  .NotificationHandler.showUpdateFlutterNotification(
                custom_notification_model.CustomNotificationModel(
                  title: "Silent Notification4",
                  message: "test",
                  bigText:
                      "<p>This is<sub> subscript</sub> and <sup>superscript</sup></p>",
                  imageUrl: ApiUrlConst.testImgUrl(),
                  sound: "slow_spring_board",
                ),
              );
              if (mounted) {
                setState(() {
                  notificationId = newId;
                });
              }
            },
          ),
          _buildDivider(),
          OrderToolTile(
            icon: AssetsConst.featherRefreshCw,
            title: "Update Notification",
            subtitle: "Update the last shown notification",
            color: const Color(0xFFE67E22),
            onTap: () async {
              await Future.wait([
                notification_handler.loadLibrary(),
                custom_notification_model.loadLibrary(),
              ]);
              notification_handler
                  .NotificationHandler.showUpdateFlutterNotification(
                custom_notification_model.CustomNotificationModel(
                  title: "Silent Notification update",
                  message: "test $notificationId",
                  bigText:
                      "<p>This is<sub> subscript</sub> and <sup>superscript</sup></p>",
                  imageUrl: ApiUrlConst.testImgUrl(),
                  sound: "slow_spring_board",
                ),
                notificationId: notificationId,
              );
            },
          ),
          _buildDivider(),
          OrderToolTile(
            icon: AssetsConst.featherLock,
            title: "Vibration",
            subtitle: "Haptic Feedback",
            color: const Color(0xFFE67E22),
            onTap: () async {
              await vibration_service.loadLibrary();
              vibration_service.VibrationService.heavy();
            },
          ),
          _buildDivider(),
          OrderToolTile(
            icon: AssetsConst.soundAlarm,
            title: "Audio",
            subtitle: "Play From Url",
            color: const Color(0xFFE67E22),
            onTap: () async {
              await audio_service.loadLibrary();
              audio_service.AudioService.getInstance.playFromUrl(
                  "https://asset.sastasundar.com/incom/asset/tone/success_v2.mp3");
            },
          ),
          _buildDivider(),
          OrderToolTile(
            icon: AssetsConst.soundAlarm,
            title: "Audio",
            subtitle: "Play From Asset",
            color: const Color(0xFFE67E22),
            onTap: () async {
              await audio_service.loadLibrary();
              audio_service.AudioService.getInstance
                  .playFromAsset("sound/slow_spring_board.mp3");
            },
          ),
        ],
      ),
    );
  }
}
