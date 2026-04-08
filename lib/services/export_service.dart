import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/note_model.dart';

class ExportService {
  ExportService._();

  static Future<void> exportAsText(Note note) async {
    final content = _buildTextContent(note);
    if (kIsWeb) {
      // Web: share as text directly
      await Share.share(content);
      return;
    }
    final file = File('${(await _exportDirectory()).path}/${_safeFileName(note)}.txt');
    await file.writeAsString(content);
    await Share.shareXFiles([XFile(file.path)]);
  }

  static Future<void> exportAsPdf(Note note) async {
    if (kIsWeb) {
      // Web: fall back to text share
      await exportAsText(note);
      return;
    }
    final file = File('${(await _exportDirectory()).path}/${_safeFileName(note)}.pdf');
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        build: (_) => <pw.Widget>[
          pw.Text(
            note.title.isEmpty ? 'Untitled Note' : note.title,
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Category: ${note.category}'),
          if (note.tags.isNotEmpty) pw.Text('Tags: ${note.tags.join(', ')}'),
          if (note.reminderAt != null) pw.Text('Reminder: ${note.reminderAt}'),
          pw.SizedBox(height: 18),
          pw.Text(note.content.isEmpty ? 'No content' : note.content),
          if (note.checklistItems.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Checklist:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            for (final item in note.checklistItems)
              pw.Text('${item.isDone ? '[x]' : '[ ]'} ${item.text}'),
          ],
        ],
      ),
    );
    await file.writeAsBytes(await document.save());
    await Share.shareXFiles([XFile(file.path)]);
  }

  static String _buildTextContent(Note note) {
    final buffer = StringBuffer()
      ..writeln(note.title)
      ..writeln()
      ..writeln(note.content);
    if (note.checklistItems.isNotEmpty) {
      buffer.writeln();
      for (final item in note.checklistItems) {
        buffer.writeln('${item.isDone ? '[x]' : '[ ]'} ${item.text}');
      }
    }
    buffer
      ..writeln()
      ..writeln('Category: ${note.category}');
    if (note.tags.isNotEmpty) buffer.writeln('Tags: ${note.tags.join(', ')}');
    buffer.writeln('Updated: ${note.updatedAt}');
    return buffer.toString();
  }

  static Future<Directory> _exportDirectory() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${baseDir.path}/exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  static String _safeFileName(Note note) {
    final seed = note.title.trim().isEmpty ? 'smart_note' : note.title.trim();
    return seed.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }
}
