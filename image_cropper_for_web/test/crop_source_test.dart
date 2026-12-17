import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper_for_web/src/crop_source.dart';

void main() {
  test('blob and data URLs are not treated as cross-origin', () {
    expect(
      defaultCheckCrossOrigin('blob:http://localhost/8d0c4a1e-1'),
      isFalse,
    );
    expect(
      defaultCheckCrossOrigin('data:image/png;base64,aaaa'),
      isFalse,
    );
  });

  test('network URLs stay cross-origin checked', () {
    expect(
      defaultCheckCrossOrigin('https://example.com/photo.jpg'),
      isTrue,
    );
    expect(defaultCheckCrossOrigin('/tmp/photo.jpg'), isTrue);
  });
}
