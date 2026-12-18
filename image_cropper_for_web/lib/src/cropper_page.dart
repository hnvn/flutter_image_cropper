import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:image_cropper_platform_interface/image_cropper_platform_interface.dart';

import 'cropper_actionbar.dart';

class CropperPage extends StatefulWidget {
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

  const CropperPage({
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
  State<CropperPage> createState() => _CropperPageState();
}

class _CropperPageState extends State<CropperPage> {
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.translations.title),
        leading: widget.themeData?.backIcon != null
            ? IconButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                icon: Icon(widget.themeData!.backIcon!),
              )
            : null,
        actions: [
          if (_processing)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Center(
                child: SizedBox(
                  width: 24.0,
                  height: 24.0,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                  ),
                ),
              ),
            )
          else
            IconButton(
              onPressed: () => _doCrop(),
              icon: Icon(widget.themeData?.doneIcon ?? Icons.done),
            ),
        ],
      ),
      body: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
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
                return Center(
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: ClipRect(child: widget.cropper),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 48.0,
              vertical: 24.0,
            ),
            child: CropperActionBar(
              onRotate: (angle) {
                widget.rotate(angle);
              },
              onScale: (value) {
                widget.scale(value);
              },
              translations: widget.translations,
              themeData: widget.themeData,
            ),
          ),
        ],
      ),
    );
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
  return math.min(preferred, math.max(maxConstraint, 0));
}
