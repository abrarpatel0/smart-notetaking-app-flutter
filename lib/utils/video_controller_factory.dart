import 'package:video_player/video_player.dart';

import 'video_controller_factory_stub.dart'
    if (dart.library.io) 'video_controller_factory_io.dart'
    if (dart.library.html) 'video_controller_factory_web.dart'
    as video_factory_impl;

Future<VideoPlayerController> createVideoController(String path) {
  return video_factory_impl.createVideoController(path);
}
