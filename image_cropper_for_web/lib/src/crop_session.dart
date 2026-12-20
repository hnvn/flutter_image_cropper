import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image_cropper_for_web/src/crop_source.dart';
import 'package:image_cropper_for_web/src/interop/cropper_interop.dart';
import 'package:image_cropper_platform_interface/image_cropper_platform_interface.dart';
import 'package:web/web.dart' as web;

/// Throws when `web/index.html` does not load Cropper.js.
void ensureCropperJsPresent() {
  final ctor = globalContext.getProperty<JSAny?>('Cropper'.toJS);
  if (ctor == null || ctor.typeofEquals('undefined')) {
    throw StateError(
      'Cropper.js is not loaded. Add cropper.css and cropper.min.js to '
      'web/index.html before the Flutter app starts. See the image_cropper '
      'README.',
    );
  }
}

/// One Cropper.js instance tied to a single platform view.
///
/// The view type is unique per session. Flutter keeps every registered factory
/// for the life of the page, and registering the same type twice throws, which
/// is why a second crop of the same file used to fail.
class CropSession {
  CropSession({
    required this.sourcePath,
    required this.maxWidth,
    required this.maxHeight,
    required this.mimeType,
    required this.quality,
    required this.fillColor,
    required WebUiSettings settings,
    CropAspectRatio? aspectRatio,
  }) : _settings = settings,
       _aspectRatio = aspectRatio;

  static int _nextViewId = 0;

  final String sourcePath;
  final int? maxWidth;
  final int? maxHeight;
  final String mimeType;
  final double quality;
  final String? fillColor;

  final WebUiSettings _settings;
  final CropAspectRatio? _aspectRatio;

  final String viewType = 'plugins.hunghd.vn/image_cropper_${_nextViewId++}';

  late final web.HTMLDivElement host = web.HTMLDivElement()
    ..id = viewType
    ..style.width = '100%'
    ..style.height = '100%';

  late final web.HTMLImageElement image = web.HTMLImageElement()
    ..src = sourcePath
    ..style.maxWidth = '100%'
    ..style.maxHeight = '100%'
    ..style.display = 'block'
    ..draggable = false;

  Cropper? _cropper;
  Future<void>? _opening;
  bool _disposed = false;
  double? _baseZoom;
  CroppedFile? _exported;

  void mount() {
    host.appendChild(image);
  }

  /// Builds Cropper.js after the image has decoded and the host has a real size.
  Future<void> ensureOpen() {
    if (_disposed) {
      return Future<void>.error(
        StateError('The cropper was closed before it finished opening.'),
      );
    }
    return _opening ??= _open();
  }

  void whenReady(void Function(Cropper cropper) action) {
    ensureOpen().then((_) {
      final cropper = _cropper;
      if (cropper != null && !_disposed) {
        action(cropper);
      }
    }, onError: (Object _) {});
  }

  void rotate(int degrees) {
    whenReady((cropper) => cropper.rotate(degrees));
  }

  /// [sliderValue] is a multiple of the zoom Cropper.js chose when it fitted
  /// the image. `1` restores that fit.
  void zoomBySlider(num sliderValue) {
    whenReady((cropper) {
      // Keep the fitted ratio from the first layout. Reading the canvas again
      // after a zoom would make the slider a multiple of the current zoom, so
      // dragging it back toward 1 would not zoom out.
      _captureBaseZoom(cropper);
      final base = _baseZoom;
      if (base == null || base <= 0 || sliderValue <= 0) {
        return;
      }
      cropper.zoomTo(base * sliderValue);
    });
  }

  Future<String?> exportPath() async {
    await ensureOpen();
    final cropper = _cropper;
    if (_disposed || cropper == null) {
      throw StateError('The cropper is not ready.');
    }

    final data = cropper.getData(false);
    final cropWidth = data.width;
    final cropHeight = data.height;
    if (cropWidth <= 0 || cropHeight <= 0) {
      throw StateError('Cropper.js returned an empty crop box.');
    }

    // Omit null max sizes. Passing null into the JS options object is cast to
    // a non-nullable number and throws.
    final canvasOptions = GetCroppedCanvasOptions(
      width: cropWidth,
      height: cropHeight,
      fillColor: fillColor,
      imageSmoothingEnabled: true,
      imageSmoothingQuality: 'high',
    );
    final limitWidth = maxWidth;
    final limitHeight = maxHeight;
    if (limitWidth != null) {
      canvasOptions.maxWidth = limitWidth.toDouble();
    }
    if (limitHeight != null) {
      canvasOptions.maxHeight = limitHeight.toDouble();
    }
    final canvas = cropper.getCroppedCanvas(canvasOptions);
    final blob = await _canvasToBlob(canvas, mimeType, quality);
    final buffer = await blob.arrayBuffer().toDart;
    final bytes = Uint8List.fromList(buffer.toDart.asUint8List());
    // Keep the object URL. CroppedFile.path is what apps pass to an image
    // widget. The bytes are stored so readAsBytes does not fetch the URL again.
    final url = web.URL.createObjectURL(blob);
    final file = CroppedFile(url, bytes: bytes);
    _exported = file;
    return url;
  }

  CroppedFile consume(String path) {
    final exported = _exported;
    if (exported != null && exported.path == path) {
      return exported;
    }
    return CroppedFile(path);
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    final cropper = _cropper;
    _cropper = null;
    cropper?.destroy();
  }

  Future<void> _open() async {
    ensureCropperJsPresent();
    await Future.wait<void>([_waitForImage(), _waitForStableSize()]);
    if (_disposed) {
      return;
    }

    final width = host.clientWidth.toDouble();
    final height = host.clientHeight.toDouble();
    final cropper = Cropper(image, _options(width, height));
    if (_disposed) {
      cropper.destroy();
      return;
    }
    _cropper = cropper;
    _captureBaseZoom(cropper);
    if (_baseZoom == null && !_disposed) {
      await Future<void>.delayed(const Duration(milliseconds: 32));
      final ready = _cropper;
      if (ready != null && !_disposed) {
        _captureBaseZoom(ready);
      }
    }
  }

  CropperOptions _options(double containerWidth, double containerHeight) {
    final settings = _settings;
    final ratio = _aspectRatio;
    final minWidth = math.min(
      (settings.minContainerWidth ?? 200).toDouble(),
      containerWidth,
    );
    final minHeight = math.min(
      (settings.minContainerHeight ?? 100).toDouble(),
      containerHeight,
    );
    return CropperOptions(
      dragMode: settings.dragMode?.value ?? 'crop',
      viewMode: settings.effectiveViewMode?.value ?? 1,
      initialAspectRatio: settings.initialAspectRatio,
      aspectRatio: ratio != null ? ratio.ratioX / ratio.ratioY : null,
      checkCrossOrigin:
          settings.checkCrossOrigin ?? defaultCheckCrossOrigin(sourcePath),
      checkOrientation: settings.checkOrientation ?? true,
      modal: settings.modal ?? true,
      guides: settings.guides ?? true,
      center: settings.center ?? true,
      highlight: settings.highlight ?? true,
      background: settings.background ?? true,
      movable: settings.movable ?? true,
      rotatable: settings.rotatable ?? true,
      scalable: settings.scalable ?? true,
      zoomable: settings.zoomable ?? true,
      zoomOnTouch: settings.zoomOnTouch ?? true,
      zoomOnWheel: settings.zoomOnWheel ?? true,
      wheelZoomRatio: settings.wheelZoomRatio ?? 0.1,
      cropBoxMovable: settings.cropBoxMovable ?? true,
      cropBoxResizable: settings.cropBoxResizable ?? true,
      toggleDragModeOnDblclick: settings.toggleDragModeOnDblclick ?? false,
      minContainerWidth: minWidth,
      minContainerHeight: minHeight,
      minCropBoxWidth: settings.minCropBoxWidth ?? 0,
      minCropBoxHeight: settings.minCropBoxHeight ?? 0,
    );
  }

  void _captureBaseZoom(Cropper cropper) {
    if (_baseZoom != null) {
      return;
    }
    // getImageData() omits naturalWidth until Cropper.js finishes layout, and
    // reading that missing field throws. The decoded element already has it.
    final canvasWidth = _optionalNum(() => cropper.getCanvasData().width);
    final naturalWidth = image.naturalWidth;
    if (canvasWidth == null || canvasWidth <= 0 || naturalWidth <= 0) {
      return;
    }
    _baseZoom = canvasWidth / naturalWidth;
  }

  double? _optionalNum(num Function() read) {
    try {
      return read().toDouble();
    } catch (_) {
      return null;
    }
  }

  Future<void> _waitForImage() async {
    if (image.complete && image.naturalWidth > 0) {
      return;
    }
    try {
      await image.decode().toDart.timeout(const Duration(seconds: 30));
      return;
    } catch (_) {
      if (image.complete && image.naturalWidth > 0) {
        return;
      }
    }

    final completer = Completer<void>();
    late final JSFunction onLoad;
    late final JSFunction onError;
    onLoad = ((web.Event _) {
      image.removeEventListener('load', onLoad);
      image.removeEventListener('error', onError);
      if (!completer.isCompleted) {
        completer.complete();
      }
    }).toJS;
    onError = ((web.Event _) {
      image.removeEventListener('load', onLoad);
      image.removeEventListener('error', onError);
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('The image failed to load: $sourcePath'),
        );
      }
    }).toJS;
    image.addEventListener('load', onLoad);
    image.addEventListener('error', onError);
    await completer.future.timeout(const Duration(seconds: 30));
  }

  Future<void> _waitForStableSize() async {
    var lastWidth = -1;
    var lastHeight = -1;
    var stableFrames = 0;
    for (var frame = 0; frame < 180; frame++) {
      if (_disposed) {
        return;
      }
      final width = host.clientWidth;
      final height = host.clientHeight;
      final sized = host.isConnected && width > 0 && height > 0;
      if (sized && width == lastWidth && height == lastHeight) {
        stableFrames += 1;
        if (stableFrames >= 2) {
          return;
        }
      } else {
        stableFrames = 0;
      }
      lastWidth = width;
      lastHeight = height;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    throw StateError(
      'The cropper container did not get a size. The crop surface was not '
      'attached to the page.',
    );
  }
}

Future<web.Blob> _canvasToBlob(
  web.HTMLCanvasElement canvas,
  String mimeType,
  double quality,
) {
  final completer = Completer<web.Blob>();
  canvas.toBlob(
    (web.Blob? blob) {
      if (blob == null) {
        completer.completeError(
          StateError('The browser produced no image data for the crop.'),
        );
        return;
      }
      completer.complete(blob);
    }.toJS,
    mimeType,
    quality.toJS,
  );
  return completer.future;
}
