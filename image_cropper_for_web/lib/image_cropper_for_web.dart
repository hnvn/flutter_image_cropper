library;

import 'dart:ui_web' as ui;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:image_cropper_for_web/src/crop_session.dart';
import 'package:image_cropper_for_web/src/cropper_dialog.dart';
import 'package:image_cropper_for_web/src/cropper_page.dart';
import 'package:image_cropper_platform_interface/image_cropper_platform_interface.dart';
import 'package:material_ui/material_ui.dart';

/// The web implementation of [ImageCropperPlatform].
class ImageCropperPlugin extends ImageCropperPlatform {
  /// Registers this class as the default instance of [ImageCropperPlatform].
  static void registerWith(Registrar registrar) {
    ImageCropperPlatform.instance = ImageCropperPlugin();
  }

  ///
  /// Launch cropper UI for an image.
  ///
  ///
  /// **parameters:**
  ///
  /// * sourcePath: the absolute path of an image file.
  ///
  /// * maxWidth: maximum cropped image width.
  ///
  /// * maxHeight: maximum cropped image height.
  ///
  /// * aspectRatio: controls the aspect ratio of crop bounds. If this values is set,
  /// the cropper is locked and user can't change the aspect ratio of crop bounds.
  ///
  /// * compressFormat: the format of result image, png or jpg
  ///
  /// * compressQuality: the value [0 - 100] to control JPEG quality
  ///
  /// * uiSettings: controls UI customization on specific platform (android, ios, web,...).
  /// This field is required and must provide [WebUiSettings]
  ///
  /// **return:**
  ///
  /// A result file of the cropped image.
  ///
  ///
  @override
  Future<CroppedFile?> cropImage({
    required String sourcePath,
    int? maxWidth,
    int? maxHeight,
    CropAspectRatio? aspectRatio,
    ImageCompressFormat compressFormat = ImageCompressFormat.jpg,
    int compressQuality = 90,
    List<PlatformUiSettings>? uiSettings,
  }) async {
    if (compressQuality < 0 || compressQuality > 100) {
      throw ArgumentError.value(
        compressQuality,
        'compressQuality',
        'Must be between 0 and 100.',
      );
    }

    WebUiSettings? webSettings;
    for (final settings in uiSettings ?? <PlatformUiSettings>[]) {
      if (settings is WebUiSettings) {
        webSettings = settings;
        break;
      }
    }
    if (webSettings == null) {
      throw ArgumentError(
        'WebUiSettings is required to crop an image on the web.',
      );
    }

    final context = webSettings.context;
    if (!context.mounted) {
      throw StateError(
        'WebUiSettings.context is unmounted. Pass a context that is still '
        'in the widget tree.',
      );
    }
    ensureCropperJsPresent();

    final cropperWidth = (webSettings.size?.width ?? 500).toDouble();
    final cropperHeight = (webSettings.size?.height ?? 500).toDouble();
    final session = CropSession(
      sourcePath: sourcePath,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      mimeType: compressFormat == ImageCompressFormat.png
          ? 'image/png'
          : 'image/jpeg',
      quality: compressQuality / 100,
      fillColor: compressFormat == ImageCompressFormat.jpg
          ? '#fff'
          : 'transparent',
      settings: webSettings,
      aspectRatio: aspectRatio,
    );
    session.mount();

    ui.platformViewRegistry.registerViewFactory(session.viewType, (
      int viewId,
    ) {
      return session.host;
    });

    final cropperWidget = HtmlElementView(
      key: ValueKey<String>(session.viewType),
      viewType: session.viewType,
    );

    void initCropper() {
      session.ensureOpen().ignore();
    }

    void rotate(RotationAngle angle) {
      session.rotate(rotationAngleToNumber(angle));
    }

    void scale(num value) {
      session.zoomBySlider(value);
    }

    final navigator = Navigator.of(context);
    try {
      final String? result;
      if (webSettings.presentStyle == WebPresentStyle.page) {
        final PageRoute<String> pageRoute;
        if (webSettings.customRouteBuilder != null) {
          pageRoute = webSettings.customRouteBuilder!(
            cropperWidget,
            initCropper,
            session.exportPath,
            rotate,
            scale,
          );
        } else {
          pageRoute = MaterialPageRoute<String>(
            builder: (c) => CropperPage(
              cropper: cropperWidget,
              initCropper: initCropper,
              crop: session.exportPath,
              rotate: rotate,
              scale: scale,
              cropperContainerWidth: cropperWidth,
              cropperContainerHeight: cropperHeight,
              translations:
                  webSettings?.translations ?? const WebTranslations.en(),
              themeData: webSettings?.themeData,
              onDispose: session.dispose,
            ),
          );
        }
        result = await navigator.push<String>(pageRoute);
      } else {
        final Widget cropperDialog;
        if (webSettings.customDialogBuilder != null) {
          cropperDialog = webSettings.customDialogBuilder!(
            cropperWidget,
            initCropper,
            session.exportPath,
            rotate,
            scale,
          );
        } else {
          cropperDialog = CropperDialog(
            cropper: cropperWidget,
            initCropper: initCropper,
            crop: session.exportPath,
            rotate: rotate,
            scale: scale,
            cropperContainerWidth: cropperWidth,
            cropperContainerHeight: cropperHeight,
            translations:
                webSettings.translations ?? const WebTranslations.en(),
            themeData: webSettings.themeData,
            onDispose: session.dispose,
          );
        }
        result = await showDialog<String?>(
          context: context,
          barrierColor: webSettings.barrierColor,
          barrierDismissible: webSettings.barrierDismissible,
          builder: (_) => cropperDialog,
        );
      }

      if (result == null) {
        return null;
      }
      return session.consume(result);
    } finally {
      session.dispose();
    }
  }

  ///
  /// Not applicable on web, see Android implementation.
  ///
  @override
  Future<CroppedFile?> recoverImage() async {
    return null;
  }
}
