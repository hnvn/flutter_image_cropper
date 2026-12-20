## 8.1.1

* Dragging the zoom slider back toward 1 restores the zoom Cropper.js used when it first fit the image.

## 8.1.0

* Open Cropper.js only after the image has decoded and the crop surface has a stable size, and destroy it when the cropper closes.
* Use a new platform view for every crop so the same image can be cropped again.
* Honor `compressQuality`. Export at the source crop size, then clamp with `maxWidth` and `maxHeight`, and attach the encoded bytes to `CroppedFile`.
* Keep the default dialog and page inside the viewport.
* Default `viewMode` to 1. Set `WebViewMode.mode_0` for an unrestricted crop box.
* Default `toggleDragModeOnDblclick` to false.
* The zoom slider calls Cropper.js `zoomTo` relative to the fitted image. `1` is the initial fit.
* Skip the cross-origin check for `blob:` and `data:` URLs unless `checkCrossOrigin` is set.
* Add `WebUiSettings.barrierDismissible` (default false).
* Throw `ArgumentError` or `StateError` for a missing `WebUiSettings`, a bad `compressQuality`, an unmounted context, or a missing Cropper.js script.

## 8.0.1

* fix padding issue on the cropper dialog

## 8.0.0

* update to the latest `image_cropper_platform_interface`

## 7.0.0

* update to the latest `image_cropper_platform_interface`

## 6.1.0

* update to the latest `image_cropper_platform_interface`

## 6.0.2

* correct constraints of flutter version (>= 3.22.0)

## 6.0.1

* use >=0.5.0 < 2.0.0 version range for package:web.

## 6.0.0

* upgrade `web` dependency
* relax flutter version constraints
* ugrapde `platform_intefrace` dependency

## 5.0.4

* support image compress type (jpg or png)

## 5.0.3

* update to the latest `image_cropper_platform_interface`

## 5.0.2

* improve cropper UI

## 5.0.1

* fix bug cropper not get correct container's size
* improve cropper UI

## 5.0.0

* refactor plugin to use `Cropperjs` instead of `croppie`
* **BREAKING CHANGES**: `WebUiSettings` is totally re-implemented. See plugin document for more details

## 4.0.0

* upgrade JS package to v0.7

## 3.0.0

* upgrade `http` to v1.0.0

## 2.0.0

* update SDK constraint
* refactor CHANGELOG

## 1.0.3

* support localization on Web

## 1.0.2

* correct `WebSettings` model

## 1.0.1

* correct default values of `WebUiSettings`

## 1.0.0

* **BREAKING CHANGE**: move all setting models to platform interface packages

## 0.0.4

* correct importing JS library

## 0.0.3

* fix missing pubspec config

## 0.0.2

* support rotate image

## 0.0.1

* initial release for web support