import 'dart:io';

import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createVideoController(String path) async {
  return VideoPlayerController.file(File(path));
}
