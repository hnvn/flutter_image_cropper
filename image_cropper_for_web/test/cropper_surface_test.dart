import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper_for_web/src/cropper_dialog.dart';
import 'package:image_cropper_for_web/src/cropper_page.dart';
import 'package:image_cropper_platform_interface/image_cropper_platform_interface.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const surfaceKey = Key('crop-surface');
  const surface = ColoredBox(
    key: surfaceKey,
    color: Color(0xFF112233),
    child: SizedBox.expand(),
  );

  Future<void> pumpSized(
    WidgetTester tester, {
    required Size view,
    required Widget home,
  }) async {
    tester.view.physicalSize = view;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pump();
  }

  testWidgets('page crop surface stays inside a short viewport', (tester) async {
    await pumpSized(
      tester,
      view: const Size(400, 640),
      home: CropperPage(
        cropper: surface,
        initCropper: () {},
        crop: () async => null,
        rotate: (_) {},
        scale: (_) {},
        cropperContainerWidth: 520,
        cropperContainerHeight: 520,
        translations: const WebTranslations.en(),
        onDispose: () {},
      ),
    );

    final box = tester.getSize(find.byKey(surfaceKey));
    expect(box.width, lessThanOrEqualTo(400));
    expect(box.height, lessThan(520));
    expect(box.height, greaterThan(100));
  });

  testWidgets('dialog crop surface stays inside a narrow viewport', (
    tester,
  ) async {
    await pumpSized(
      tester,
      view: const Size(360, 700),
      home: const Scaffold(body: SizedBox.shrink()),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return CropperDialog(
                cropper: surface,
                initCropper: () {},
                crop: () async => null,
                rotate: (_) {},
                scale: (_) {},
                cropperContainerWidth: 520,
                cropperContainerHeight: 520,
                translations: const WebTranslations.en(),
                onDispose: () {},
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    final box = tester.getSize(find.byKey(surfaceKey));
    expect(box.width, lessThanOrEqualTo(360));
    expect(box.height, lessThan(520));
    expect(box.width, greaterThan(100));
  });

  testWidgets('crop button uses onPrimary for its label', (tester) async {
    await pumpSized(
      tester,
      view: const Size(800, 800),
      home: CropperDialog(
        cropper: surface,
        initCropper: () {},
        crop: () async => null,
        rotate: (_) {},
        scale: (_) {},
        cropperContainerWidth: 320,
        cropperContainerHeight: 320,
        translations: const WebTranslations.en(),
        onDispose: () {},
      ),
    );

    final button = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Crop'));
    final background = button.style?.backgroundColor?.resolve(const <WidgetState>{});
    final foreground = button.style?.foregroundColor?.resolve(const <WidgetState>{});
    final scheme = Theme.of(tester.element(find.text('Crop'))).colorScheme;
    expect(background, scheme.primary);
    expect(foreground, scheme.onPrimary);
  });
}
