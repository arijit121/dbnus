import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/core/services/JsService/provider/js_provider.dart';

class DownloadHandler {
  static Future<void> download(
      {required String downloadUrl,
      String? fileName,
      bool? inGroup,
      Map<String, String>? headers,
      Map<String, String>? urlQueryParameters}) async {
    try {
      Uri uri = urlQueryParameters?.isNotEmpty == true
          ? Uri.parse(downloadUrl).replace(queryParameters: urlQueryParameters)
          : Uri.parse(downloadUrl);
      await JsProvider.download(
          url: uri.toString(),
          filename: fileName ?? downloadUrl.split("/").last,
          headers: headers);
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
  }

  /// background_downloader is not used on web, so there is nothing to configure.
  Future<void> config() async {}

  /// Web downloads have no file system path.
  static Future<String> downloadPath() async {
    return "";
  }
}
