import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart' deferred as camera;
import 'package:dbnus/shared/ui/atoms/images/custom_image.dart';
import 'package:file_picker/file_picker.dart' deferred as file_picker;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart'
    deferred as flutter_image_compress;
import 'package:image_picker/image_picker.dart' deferred as image_picker;
import 'package:path_provider/path_provider.dart' deferred as path_provider;
import 'package:dbnus/core/services/permission_service.dart'
    deferred as permission_service;

import 'package:dbnus/shared/constants/color_const.dart';
import 'package:dbnus/core/models/custom_file.dart';
import 'package:dbnus/shared/extensions/logger_extension.dart';
import 'package:dbnus/shared/extensions/spacing.dart';
import 'package:dbnus/core/services/context_service.dart';
import 'package:dbnus/shared/utils/pop_up_items.dart';
import 'package:dbnus/shared/utils/screen_utils.dart';
import 'package:dbnus/shared/ui/atoms/text/custom_text.dart';
import 'package:dbnus/shared/ui/atoms/indicators/loading_widget.dart';
import 'package:dbnus/core/services/JsService/provider/js_provider.dart'
    deferred as js_provider;

import '../../shared/constants/assects_const.dart';

class CustomFilePicker {
  static const int _maxFileSize = 5;

  static Future<CustomFile?> pickSingleFile(
      {List<String>? allowedExtensions, bool? noMaxSize}) async {
    try {
      if (!kIsWeb && Platform.isIOS) {
        await permission_service.loadLibrary();
        final isGranted = await _fileManagerPermission(
            permission: permission_service.AppPermission.storage,
            name: 'File');
        if (!isGranted) {
          return null;
        }
      }
      await file_picker.loadLibrary();

      List<String> allowedExtensionsFinal =
          allowedExtensions ?? ['jpeg', 'jpg', 'pdf'];
      final result = await file_picker.FilePicker.pickFiles(
        type: file_picker.FileType.custom,
        allowedExtensions: allowedExtensionsFinal,
        withData: kIsWeb,
      );

      if (result != null) {
        final platformFile = result.files.single;
        int sizeInBytes = platformFile.size;
        double sizeInMb = sizeInBytes / (1024 * 1024);
        if (!allowedExtensionsFinal.contains(platformFile.extension)) {
          PopUpItems.toastMessage("Invalid file type.", ColorConst.red,
              durationSeconds: 4);
        } else if (['jpeg', 'jpg', 'heic', 'png']
            .contains(platformFile.extension)) {
          if (sizeInMb > _maxFileSize && noMaxSize != true) {
            CustomFile? compressFile = await _compressAndResizeImage(CustomFile(
              name: platformFile.name,
              path: kIsWeb ? null : platformFile.path,
              bytes: platformFile.bytes,
            ));
            if (compressFile != null) {
              return CustomFile(
                name: compressFile.name,
                path: kIsWeb ? null : compressFile.path,
                bytes: kIsWeb ? compressFile.bytes : null,
              );
            }
          } else {
            if (platformFile.extension == 'jpg' ||
                platformFile.extension == 'jpeg') {
              return CustomFile(
                name: platformFile.name,
                path: kIsWeb ? null : platformFile.path,
                bytes: kIsWeb ? platformFile.bytes : null,
              );
            } else {
              CustomFile? compressFile =
                  await _compressAndResizeImage(CustomFile(
                name: platformFile.name,
                path: kIsWeb ? null : platformFile.path,
                bytes: platformFile.bytes,
              ));
              if (compressFile != null) {
                return CustomFile(
                  name: compressFile.name,
                  path: kIsWeb ? null : compressFile.path,
                  bytes: kIsWeb ? compressFile.bytes : null,
                );
              }
            }
          }
        } else if (sizeInMb > _maxFileSize) {
          PopUpItems.toastMessage(
              "File limit exceeded. Please try again by uploading a file of size 5 MB or less.",
              Colors.red,
              durationSeconds: 4);
        } else {
          CustomFile customFile = CustomFile(
            name: platformFile.name,
            path: kIsWeb ? null : platformFile.path,
            bytes: kIsWeb ? platformFile.bytes : null,
          );
          return customFile;
        }
      } else {
        AppLog.t("User canceled the picker");
      }
    } catch (e) {
      AppLog.e(e, error: e);
    }
    return null;
  }

  static Future<List<CustomFile>?> pickMultipleFile(
      {List<String>? allowedExtensions}) async {
    try {
      if (!kIsWeb && Platform.isIOS) {
        await permission_service.loadLibrary();
        final isGranted = await _fileManagerPermission(
            permission: permission_service.AppPermission.storage,
            name: 'File');
        if (!isGranted) {
          return null;
        }
      }
      await file_picker.loadLibrary();
      final result = await file_picker.FilePicker.pickFiles(
          type: file_picker.FileType.custom,
          allowedExtensions: allowedExtensions ?? ['jpeg', 'jpg', 'pdf'],
          allowMultiple: true,
          withData: kIsWeb);

      if (result != null) {
        final platformFiles = result.files;

        return List.generate(platformFiles.length, (index) {
          final platformFile = platformFiles.elementAt(index);
          return CustomFile(
            name: platformFile.name,
            path: kIsWeb ? null : platformFile.path,
            bytes: kIsWeb ? platformFile.bytes : null,
          );
        });
      } else {
        AppLog.t("User canceled the picker");
      }
    } catch (e) {
      AppLog.e(e, error: e);
    }
    return null;
  }

  static Future<CustomFile?> cameraPicker() async {
    try {
      await permission_service.loadLibrary();
      final isGranted = await _fileManagerPermission(
          permission: permission_service.AppPermission.camera, name: 'Camera');
      if (!isGranted) {
        return null;
      }
      await image_picker.loadLibrary();
      final picker = image_picker.ImagePicker();
      final image =
          await picker.pickImage(source: image_picker.ImageSource.camera);
      int sizeInBytes = (await image?.length()) ?? 0;
      double sizeInMb = sizeInBytes / (1024 * 1024);
      if (image != null) {
        if (sizeInMb > _maxFileSize) {
          CustomFile? compressFile = await _compressAndResizeImage(CustomFile(
              bytes: await image.readAsBytes(),
              name: image.name,
              path: image.path));
          if (compressFile != null) {
            return CustomFile(
              name: compressFile.name,
              path: kIsWeb ? null : compressFile.path,
              bytes: kIsWeb ? compressFile.bytes : null,
            );
          }
        } else {
          if (image.name.endsWith('jpg') || image.name.endsWith('jpeg')) {
            return CustomFile(
              name: image.name,
              path: kIsWeb ? null : image.path,
              bytes: kIsWeb ? await image.readAsBytes() : null,
            );
          } else {
            CustomFile? compressFile = await _compressAndResizeImage(CustomFile(
              name: image.name,
              path: kIsWeb ? null : image.path,
              bytes: kIsWeb ? await image.readAsBytes() : null,
            ));
            if (compressFile != null) {
              return CustomFile(
                name: compressFile.name,
                path: kIsWeb ? null : compressFile.path,
                bytes: kIsWeb ? compressFile.bytes : null,
              );
            }
          }
        }
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  static Future<CustomFile?> galleryPicker() async {
    try {
      if (!kIsWeb && Platform.isIOS) {
        await permission_service.loadLibrary();
        final isGranted = await _fileManagerPermission(
            permission: permission_service.AppPermission.photos,
            name: 'Gallery');
        if (!isGranted) {
          return null;
        }
      }
      await image_picker.loadLibrary();
      final picker = image_picker.ImagePicker();
      final image =
          await picker.pickImage(source: image_picker.ImageSource.gallery);
      int sizeInBytes = (await image?.length()) ?? 0;
      double sizeInMb = sizeInBytes / (1024 * 1024);
      if (image != null) {
        if (sizeInMb > _maxFileSize) {
          CustomFile? compressFile = await _compressAndResizeImage(CustomFile(
              bytes: await image.readAsBytes(),
              name: image.name,
              path: image.path));
          if (compressFile != null) {
            return CustomFile(
              name: compressFile.name,
              path: kIsWeb ? null : compressFile.path,
              bytes: kIsWeb ? compressFile.bytes : null,
            );
          }
        } else {
          if (image.name.endsWith('jpg') || image.name.endsWith('jpeg')) {
            return CustomFile(
              name: image.name,
              path: kIsWeb ? null : image.path,
              bytes: kIsWeb ? await image.readAsBytes() : null,
            );
          } else {
            CustomFile? compressFile = await _compressAndResizeImage(CustomFile(
              name: image.name,
              path: kIsWeb ? null : image.path,
              bytes: kIsWeb ? await image.readAsBytes() : null,
            ));
            if (compressFile != null) {
              return CustomFile(
                name: compressFile.name,
                path: kIsWeb ? null : compressFile.path,
                bytes: kIsWeb ? compressFile.bytes : null,
              );
            }
          }
        }
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    return null;
  }

  static Future<CustomFile?> customFilePicker(
      {bool? noDocs, bool? noCamera}) async {
    int tag = 3;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      await camera.loadLibrary();
      List cameraDescription = [];
      if (noCamera != true) {
        try {
          cameraDescription = await camera.availableCameras();
        } catch (e) {
          AppLog.i(e);
        }
      }
      if (cameraDescription.isEmpty || noCamera == true) {
        tag = 2;
      }
      BuildContext context = CurrentContext().context;
      double paddingBottom = ScreenUtils.paddingBottom();
      if (context.mounted) {
        String? result = await showModalBottomSheet<String>(
          backgroundColor: Colors.white,
          context: context,
          builder: (BuildContext context) {
            return Container(
              height: 156 + paddingBottom,
              padding: EdgeInsets.only(
                  top: 16, left: 8, right: 8, bottom: 8 + paddingBottom),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  if (tag == 3)
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(context, 'Camera');
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CustomSvgAssetImageView(
                              path: AssetsConst.photoCameraSolid,
                              color: Colors.blueGrey,
                              height: 40,
                              width: 40,
                            ),
                            8.ph,
                            SizedBox(
                              height: 36,
                              child: CustomText(
                                "Capture Photo.",
                                color: ColorConst.primaryDark,
                                size: 14,
                                fontWeight: FontWeight.w500,
                                textAlign: TextAlign.center,
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context, 'Gallery');
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CustomSvgAssetImageView(
                            path: AssetsConst.photo,
                            color: Colors.blueGrey,
                            height: 40,
                            width: 40,
                          ),
                          8.ph,
                          SizedBox(
                            height: 36,
                            child: CustomText(
                              "Choose from Gallery.",
                              color: ColorConst.primaryDark,
                              size: 14,
                              fontWeight: FontWeight.w500,
                              textAlign: TextAlign.center,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context, 'Folder');
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CustomSvgAssetImageView(
                            path: AssetsConst.folderSolid,
                            color: Colors.blueGrey,
                            height: 40,
                            width: 40,
                          ),
                          8.ph,
                          SizedBox(
                            height: 36,
                            child: CustomText(
                              "Choose file from device.",
                              color: ColorConst.primaryDark,
                              size: 14,
                              fontWeight: FontWeight.w500,
                              textAlign: TextAlign.center,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
        if (result == "Camera") {
          return await cameraPicker();
        } else if (result == "Gallery") {
          return await galleryPicker();
        } else if (result == "Folder") {
          return await pickSingleFile(
              allowedExtensions:
                  noDocs == true ? ['jpeg', 'jpg'] : ['jpeg', 'jpg', 'pdf']);
        }
      }
    } catch (e) {
      AppLog.e(e, error: e);
    }
    return null;
  }

  static Future<CustomFile?> _compressAndResizeImage(CustomFile file) async {
    showLoading();
    CustomFile? customFile;
    try {
      await Future.wait([
        js_provider.loadLibrary(),
        flutter_image_compress.loadLibrary(),
        path_provider.loadLibrary(),
      ]);

      await js_provider.JsProvider.loadJs(
          jsPath: "https://cdn.jsdelivr.net/npm/pica@9.0.1/dist/pica.min.js");
      file.bytes ??= await File(file.path!).readAsBytes();
      ui.Image image = await decodeImageFromList(file.bytes!);

      // Resize the image to have the longer side be 800 pixels
      int width;
      int height;

      int maxHeightWidth = 1600;

      if (image.width > image.height) {
        width = maxHeightWidth;
        height = (image.height / image.width * maxHeightWidth).round();
      } else {
        height = maxHeightWidth;
        width = (image.width / image.height * maxHeightWidth).round();
      }

      Uint8List compressedJpegBytes =
          await flutter_image_compress.FlutterImageCompress.compressWithList(
              file.bytes!,
              minWidth: width,
              minHeight: height,
              quality: 100,
              format: flutter_image_compress.CompressFormat.jpeg);
      String? extension = file.name?.split(".").last;
      String? name = file.name?.split(".$extension").first;
      name = "${name ?? ""}_compressed.jpg";
      if (kIsWeb) {
        customFile = CustomFile(bytes: compressedJpegBytes, name: name);
      } else {
        final Directory tempDir =
            await path_provider.getApplicationCacheDirectory();
        // Ensure the directory exists, if not create it
        if (!await tempDir.exists()) {
          await tempDir.create(recursive: true);
        }
        String path = tempDir.path + name;
        File compressedFile = File(path);
        compressedFile.writeAsBytesSync(compressedJpegBytes);
        customFile = CustomFile(path: compressedFile.path, name: name);
      }
    } catch (e, stacktrace) {
      AppLog.e(e.toString(), error: e, stackTrace: stacktrace);
    }
    BuildContext context = CurrentContext().context;
    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
    }

    return customFile;
  }

  static Future<bool> _fileManagerPermission(
      {required dynamic permission, required String name}) async {
    await permission_service.loadLibrary();
    final permissionStatus =
        await permission_service.PermissionService.requestStatus(permission);
    if (!permissionStatus.isGranted) {
      final currentStatus =
          await permission_service.PermissionService.status(permission);
      bool permanentlyDenied = currentStatus.isPermanentlyDenied;
      if (permanentlyDenied) {
        await PopUpItems.cupertinoPopup(
          title: "$name permission Required",
          content:
              "$name access is permanently denied. Please enable it in settings to use this feature.",
          cancelBtnPresses: () {},
          okBtnPressed: () async {
            await permission_service.PermissionService.openSettings();
          },
        );
      } else {
        PopUpItems.toastMessage(
          "$name access is required to use this feature. Please grant permission to continue.",
          ColorConst.baseHexColor,
          durationSeconds: 3,
        );
      }
      final updatedStatus =
          await permission_service.PermissionService.status(permission);
      return updatedStatus.isGranted;
    } else {
      return permissionStatus.isGranted;
    }
  }
}
