import 'package:flutter/widgets.dart';

import 'media_image_stub.dart'
    if (dart.library.io) 'media_image_io.dart'
    if (dart.library.html) 'media_image_web.dart'
    as media_image_impl;

class MediaImage extends StatelessWidget {
  const MediaImage({
    super.key,
    required this.path,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  final String path;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return media_image_impl.buildMediaImage(
      path: path,
      height: height,
      width: width,
      fit: fit,
    );
  }
}
