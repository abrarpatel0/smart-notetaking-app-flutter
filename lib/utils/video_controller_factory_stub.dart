import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createVideoController(String path) async {
  return VideoPlayerController.networkUrl(Uri.parse(path));
}
