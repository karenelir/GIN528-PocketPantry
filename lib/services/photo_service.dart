import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Takes or chooses an optional product photo and keeps a copy in the app's
/// own documents folder, so it is still there after the app restarts.
class PhotoService {
  final ImagePicker _picker = ImagePicker();

  /// Returns the saved file path, or null if the user cancelled or the
  /// camera/gallery is not available.
  Future<String?> pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024, // keep files small
        imageQuality: 80,
      );
      if (picked == null) return null; // user cancelled
      final dir = await getApplicationDocumentsDirectory();
      final path =
          '${dir.path}/photo_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(picked.path).copy(path);
      return path;
    } catch (_) {
      return null; // e.g. no camera on the emulator, permission refused
    }
  }
}
