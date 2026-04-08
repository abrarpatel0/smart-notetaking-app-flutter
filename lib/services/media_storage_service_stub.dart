import 'package:image_picker/image_picker.dart';

Future<String> persistPickedMedia({
  required XFile file,
  required String folderName,
}) async {
  return file.path;
}
