import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

class VoiceNoteService {
  VoiceNoteService._();

  static Future<AudioRecorder> createRecorder() async {
    return AudioRecorder();
  }

  static Future<String> nextVoicePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final voiceDir = Directory('${directory.path}/voice_notes');
    if (!await voiceDir.exists()) {
      await voiceDir.create(recursive: true);
    }
    return '${voiceDir.path}/${const Uuid().v4()}.m4a';
  }
}
