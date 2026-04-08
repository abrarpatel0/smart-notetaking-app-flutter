import 'package:image_picker/image_picker.dart';

import 'media_storage_service_stub.dart'
    if (dart.library.io) 'media_storage_service_io.dart'
    if (dart.library.html) 'media_storage_service_web.dart'
    as media_storage_impl;

class MediaStorageService {
  MediaStorageService._();

  static Future<String> persistPickedMedia({
    required XFile file,
    required String folderName,
  }) {
    return media_storage_impl.persistPickedMedia(
      file: file,
      folderName: folderName,
    );
  }
}
