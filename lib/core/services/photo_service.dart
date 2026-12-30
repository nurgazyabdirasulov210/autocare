import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class PhotoService {
  final _picker = ImagePicker();

  /// Picks and compresses a photo to stay compact (< 1 MB) for local/Storage use.
  Future<String?> pickBase64({
    ImageSource source = ImageSource.gallery,
    double maxWidth = 900,
    int quality = 70,
  }) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth,
      imageQuality: quality,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return base64Encode(bytes);
  }
}
