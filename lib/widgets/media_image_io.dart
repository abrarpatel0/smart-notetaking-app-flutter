import 'dart:io';

import 'package:flutter/material.dart';

Widget buildMediaImage({
  required String path,
  double? height,
  double? width,
  BoxFit fit = BoxFit.cover,
}) {
  return Image.file(
    File(path),
    height: height,
    width: width,
    fit: fit,
    errorBuilder: (context, error, stackTrace) {
      return SizedBox(
        height: height,
        width: width,
        child: const Center(child: Icon(Icons.broken_image_outlined)),
      );
    },
  );
}
