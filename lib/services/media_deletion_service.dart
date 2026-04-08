import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/note_model.dart';

class MediaDeletionService {
  MediaDeletionService._();

  static Future<void> deleteNoteMedia(Note note) async {
    if (kIsWeb) return;
    await _tryDelete(note.imagePath);
    await _tryDelete(note.videoPath);
    await _tryDelete(note.voicePath);
  }

  static Future<void> _tryDelete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Silently ignore — file may have been moved or already deleted
    }
  }
}
