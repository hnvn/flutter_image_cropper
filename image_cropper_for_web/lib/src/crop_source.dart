/// Whether Cropper.js should treat [sourcePath] as a cross-origin image.
///
/// Blob and data URLs are same-origin to the page. Asking Cropper.js to check
/// them adds a `crossorigin` attribute and a cache-busting query, which turns
/// a local image into a blank canvas.
bool defaultCheckCrossOrigin(String sourcePath) {
  final scheme = Uri.tryParse(sourcePath)?.scheme;
  return scheme != 'blob' && scheme != 'data';
}
