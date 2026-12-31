import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Preview of an image the user picked, on every platform. On the web `XFile.path` is a
/// `blob:` URL and `dart:io` files do not exist, so `FileImage`/`Image.file` show nothing;
/// on Android/iOS it is a local file path.
class PickedImageHelper {
  PickedImageHelper._();

  static ImageProvider provider(XFile file) =>
      kIsWeb ? NetworkImage(file.path) as ImageProvider : FileImage(File(file.path));
}
