import 'package:material_ui/material_ui.dart';
import 'package:in_app_review/in_app_review.dart' deferred as in_app_review;
import 'package:open_file/open_file.dart' deferred as open_file;
import 'package:dbnus/core/services/permission_service.dart'
    deferred as permission_service;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/shared/ui/organisms/file_viewers/pdf_viewer_widget.dart'
    deferred as pdf_viewer_widget;
import 'package:dbnus/core/services/context_service.dart';

class OpenService {
  static void openWhatsApp({required String contactNo, String? message}) {
    try {
      Uri whatsAppUrl = Uri.parse('https://wa.me/$contactNo')
          .replace(queryParameters: message != null ? {"text": message} : null);
      openUrl(uri: whatsAppUrl, mode: LaunchMode.externalApplication);
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
  }

  static void callNumber({required String contactNo}) {
    try {
      Uri callUrl = Uri(scheme: 'tel', path: contactNo);
      openUrl(uri: callUrl, mode: LaunchMode.externalApplication);
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
  }

  static Future<void> sendEmail(
      {required String toEmail, String? subject, String? body}) async {
    try {
      final Uri emailLaunchUri = Uri(
        scheme: 'mailto',
        path: toEmail,
        queryParameters: {'subject': subject, 'body': body},
      );
      await openUrl(uri: emailLaunchUri, mode: LaunchMode.externalApplication);
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
  }

  static Future<bool?> openUrl(
      {required Uri uri, LaunchMode mode = LaunchMode.platformDefault}) async {
    try {
      AppLog.i("OpenUrl==> $uri");
      return await launchUrl(uri, mode: mode);
    } catch (e) {
      AppLog.e('Could not launch $uri', error: e);
    }
    return null;
  }

  static Future<void> requestReview() async {
    try {
      await in_app_review.loadLibrary();
      final inAppReview = in_app_review.InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
  }

  static Future<void> openFile(String filePath) async {
    await Future.wait(
        [open_file.loadLibrary(), permission_service.loadLibrary()]);
    await permission_service.PermissionService.request(
        permission_service.AppPermission.storage);
    await permission_service.PermissionService.request(
        permission_service.AppPermission.manageExternalStorage);
    await permission_service.PermissionService.request(
        permission_service.AppPermission.accessMediaLocation);
    await open_file.OpenFile.open(filePath);
  }

  static Future<ShareResultStatus> share(
      {required ShareParams shareParams}) async {
    final result = await SharePlus.instance.share(shareParams);
    return result.status;
  }

  static Future<void> openAddressInMap(
      {required String address, bool? direction}) async {
    String url = direction == true
        ? "https://www.google.com/maps/dir/?api=1&layer=traffic&destination=$address"
        : "https://www.google.com/maps/search/?api=1&query=$address";
    await openUrl(
      uri: Uri.parse(url),
    );
  }

  static Future<void> openCoordinatesInMap(
      {required double latitude,
      required double longitude,
      bool? direction}) async {
    String url = direction == true
        ? "https://www.google.com/maps/dir/?api=1&layer=traffic&destination=$latitude,$longitude"
        : "https://www.google.com/maps/search/?api=1&query=$latitude,$longitude";
    await openUrl(
      uri: Uri.parse(url),
    );
  }

  static Future<void> openPdf(
      {required String pdfUrl,
      String? title,
      Map<String, String>? headers}) async {
    await pdf_viewer_widget.loadLibrary();
    Navigator.push(
      CurrentContext().context,
      MaterialPageRoute(
        builder: (context) => pdf_viewer_widget.PdfViewerWidget(
          pdfUrl: pdfUrl,
          title: title,
          headers: headers,
        ),
      ),
    );
  }
}
