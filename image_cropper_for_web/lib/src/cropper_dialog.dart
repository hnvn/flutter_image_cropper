import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:image_cropper_for_web/src/cropper_actionbar.dart';
import 'package:image_cropper_platform_interface/image_cropper_platform_interface.dart';

class CropperDialog extends StatefulWidget {
  final Widget cropper;
  final Function() initCropper;
  final Future<String?> Function() crop;
  final void Function(RotationAngle) rotate;
  final void Function(num) scale;
  final double cropperContainerWidth;
  final double cropperContainerHeight;
  final WebTranslations translations;
  final WebThemeData? themeData;
  final VoidCallback onDispose;

  const CropperDialog({
    super.key,
    required this.cropper,
    required this.initCropper,
    required this.crop,
    required this.rotate,
    required this.scale,
    required this.cropperContainerWidth,
    required this.cropperContainerHeight,
    required this.translations,
    required this.onDispose,
    this.themeData,
  });

  @override
  State<CropperDialog> createState() => _CropperDialogState();
}

class _CropperDialogState extends State<CropperDialog> {
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    widget.initCropper();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxWidth = math.max(
      200.0,
      media.size.width - media.padding.horizontal - 80,
    );
    final maxHeight = math.max(
      240.0,
      media.size.height - media.padding.vertical - 48,
    );
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _header(context),
              const Divider(height: 1.0, thickness: 1.0),
              Flexible(child: _body(context)),
              const Divider(height: 1.0, thickness: 1.0),
              _footer(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          widget.translations.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 16.0),
        Flexible(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = _fit(
                widget.cropperContainerWidth,
                constraints.maxWidth,
              );
              final height = _fit(
                widget.cropperContainerHeight,
                constraints.maxHeight,
              );
              return SizedBox(
                width: width,
                height: height,
                child: ClipRect(
                  child: widget.cropper,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12.0),
        CropperActionBar(
          onRotate: (angle) {
            widget.rotate(angle);
          },
          onScale: (value) {
            widget.scale(value);
          },
          translations: widget.translations,
          themeData: widget.themeData,
        ),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    if (_processing) {
      return const Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: SizedBox(
            width: 24.0,
            height: 24.0,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
            ),
          ),
        ),
      );
    } else {
      return OverflowBar(
        alignment: MainAxisAlignment.end,
        spacing: 8.0,
        children: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Text(widget.translations.cancelButton),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ).merge(Theme.of(context).elevatedButtonTheme.style),
            onPressed: () => _doCrop(),
            child: Text(widget.translations.cropButton),
          ),
        ],
      );
    }
  }

  Future<void> _doCrop() async {
    if (_processing) return;
    setState(() {
      _processing = true;
    });
    try {
      final result = await widget.crop();
      if (!mounted) return;
      Navigator.of(context).pop(result);
      return;
    } catch (e, stack) {
      debugPrint('$e\n$stack');
    }
    if (!mounted) return;
    setState(() {
      _processing = false;
    });
  }
}

double _fit(double preferred, double maxConstraint) {
  if (!maxConstraint.isFinite || maxConstraint <= 0) {
    return preferred;
  }
  return math.min(preferred, maxConstraint);
}
