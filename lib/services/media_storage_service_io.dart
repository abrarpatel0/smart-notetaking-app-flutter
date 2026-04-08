import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

Future<String> persistPickedMedia({
  required XFile file,
  required String folderName,
}) async {
  final source = File(file.path);
  if (!await source.exists()) {
    return file.path;
  }

  final rootDir = await getApplicationDocumentsDirectory();
  final mediaDir = Directory(
    '${rootDir.path}${Platform.pathSeparator}$folderName',
  );
  if (!await mediaDir.exists()) {
    await mediaDir.create(recursive: true);
  }

  final extension = _extensionFromPath(file.path);
  final fileName = extension.isEmpty
      ? const Uuid().v4()
      : '${const Uuid().v4()}.$extension';
  final destinationPath = '${mediaDir.path}${Platform.pathSeparator}$fileName';
  final copied = await source.copy(destinationPath);
  return copied.path;
}

String _extensionFromPath(String path) {
  final fileName = path.split(RegExp(r'[\\/]')).last;
  final dotIndex = fileName.lastIndexOf('.');
  if (dotIndex < 0 || dotIndex == fileName.length - 1) {
    return '';
  }
  return fileName.substring(dotIndex + 1);
}
