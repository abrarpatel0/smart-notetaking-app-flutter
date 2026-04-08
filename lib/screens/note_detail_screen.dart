import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../models/note_model.dart';
import '../providers/notes_provider.dart';
import '../services/export_service.dart';
import '../services/summary_service.dart';
import '../services/translation_service.dart';
import '../utils/media_utils.dart';
import '../utils/video_controller_factory.dart';
import '../widgets/media_image.dart';
import 'add_note_screen.dart';
import 'locked_note_screen.dart';

class NoteDetailScreen extends StatefulWidget {
  const NoteDetailScreen({super.key, required this.noteId});
  final String noteId;

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  final FlutterSoundPlayer _voicePlayer = FlutterSoundPlayer();
  VideoPlayerController? _videoController;
  bool _isPlayingVoice = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _voicePlayer.openPlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncVideoController());
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _voicePlayer.closePlayer();
    super.dispose();
  }

  Future<void> _syncVideoController() async {
    final note = context.read<NotesProvider>().getById(widget.noteId);
    if (note?.videoPath == null) {
      _videoController?.dispose();
      _videoController = null;
      return;
    }
    final controller = await createVideoController(note!.videoPath!);
    try {
      await controller.initialize();
    } catch (_) {
      controller.dispose();
      if (!mounted) return;
      setState(() {
        _videoController?.dispose();
        _videoController = null;
      });
      return;
    }
    if (!mounted) {
      controller.dispose();
      return;
    }
    setState(() {
      _videoController?.dispose();
      _videoController = controller;
    });
  }

  Future<void> _translate(String languageCode) async {
    final provider = context.read<NotesProvider>();
    final note = provider.getById(widget.noteId);
    if (note == null) return;
    setState(() => _loading = true);
    try {
      final title = await TranslationService.translateText(note.title, languageCode);
      final content = await TranslationService.translateText(note.content, languageCode);
      await provider.saveNote(
          note.copyWith(title: title, content: content, updatedAt: DateTime.now()));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Translation failed. Check your connection.')),
        );
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showSummary() async {
    final note = context.read<NotesProvider>().getById(widget.noteId);
    if (note == null) return;
    setState(() => _loading = true);
    final summary = await SummaryService.summarize(note.content);
    if (!mounted) return;
    setState(() => _loading = false);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Key sentences',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Extracted from your note content',
                style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(height: 16),
            Text(summary.isEmpty ? 'Nothing to summarize.' : summary),
          ],
        ),
      ),
    );
  }

  Future<void> _export(bool asPdf) async {
    final note = context.read<NotesProvider>().getById(widget.noteId);
    if (note == null) return;
    setState(() => _loading = true);
    try {
      if (asPdf) {
        await ExportService.exportAsPdf(note);
      } else {
        await ExportService.exportAsText(note);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export failed.')),
        );
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _toggleVoice(String path) async {
    if (_isPlayingVoice) {
      await _voicePlayer.stopPlayer();
      setState(() => _isPlayingVoice = false);
      return;
    }
    await _voicePlayer.startPlayer(
      fromURI: path,
      whenFinished: () {
        if (!mounted) return;
        setState(() => _isPlayingVoice = false);
      },
    );
    setState(() => _isPlayingVoice = true);
  }

  @override
  Widget build(BuildContext context) {
    final notesProvider = context.watch<NotesProvider>();
    final note = notesProvider.getById(widget.noteId);
    if (note == null) {
      return const Scaffold(body: Center(child: Text('Note not found')));
    }
    if (note.isLocked && !notesProvider.isNoteUnlocked(note.id)) {
      return LockedNoteScreen(noteId: note.id);
    }

    final color = Color(note.colorValue);
    final onColor =
        color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

    return Scaffold(
      backgroundColor: color,
      appBar: AppBar(
        title: Text(note.title.isEmpty ? 'Note detail' : note.title),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => AddNoteScreen(noteId: note.id)),
            ).then((_) => _syncVideoController()),
            icon: const Icon(Icons.edit_note_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'summarize':
                  await _showSummary();
                  break;
                case 'translate_en':
                  await _translate('en');
                  break;
                case 'translate_hi':
                  await _translate('hi');
                  break;
                case 'translate_gu':
                  await _translate('gu');
                  break;
                case 'export_txt':
                  await _export(false);
                  break;
                case 'export_pdf':
                  await _export(true);
                  break;
                case 'pin':
                  await notesProvider.togglePin(note);
                  break;
                case 'trash':
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  await notesProvider.moveToTrash(note.id);
                  if (!mounted) return;
                  navigator.pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: const Text('Moved to trash'),
                      action: SnackBarAction(
                        label: 'Restore',
                        onPressed: () => notesProvider.restoreFromTrash(note.id),
                      ),
                    ),
                  );
                  break;
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(value: 'summarize', child: Text('Key sentences')),
              const PopupMenuItem<String>(value: 'translate_en', child: Text('Translate to English')),
              const PopupMenuItem<String>(value: 'translate_hi', child: Text('Translate to Hindi')),
              const PopupMenuItem<String>(value: 'translate_gu', child: Text('Translate to Gujarati')),
              const PopupMenuItem<String>(value: 'export_txt', child: Text('Share as text')),
              const PopupMenuItem<String>(value: 'export_pdf', child: Text('Share as PDF')),
              PopupMenuItem<String>(value: 'pin', child: Text(note.isPinned ? 'Unpin' : 'Pin note')),
              const PopupMenuItem<String>(value: 'trash', child: Text('Move to trash')),
            ],
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _DetailChip(label: note.category, onColor: onColor),
                      for (final tag in note.tags)
                        _DetailChip(label: '#$tag', onColor: onColor),
                      if (note.isPinned) _DetailChip(label: 'Pinned', onColor: onColor),
                      if (note.isLocked) _DetailChip(label: 'Locked', onColor: onColor),
                      if (note.reminderAt != null)
                        _DetailChip(
                          label: DateFormat('dd MMM, hh:mm a').format(note.reminderAt!),
                          onColor: onColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (note.imagePath != null) ...<Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: MediaImage(
                        path: note.imagePath!,
                        width: double.infinity,
                        height: 240,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (_videoController != null && _videoController!.value.isInitialized) ...<Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            VideoPlayer(_videoController!),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.24)),
                              child: const SizedBox.expand(),
                            ),
                            IconButton.filled(
                              onPressed: () {
                                setState(() {
                                  if (_videoController!.value.isPlaying) {
                                    _videoController!.pause();
                                  } else {
                                    _videoController!.play();
                                  }
                                });
                              },
                              icon: Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  Card(
                    color: Colors.white.withValues(alpha: 0.58),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            note.title.isEmpty ? 'Untitled note' : note.title,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 10),
                          if (note.isChecklist)
                            _ChecklistView(items: note.checklistItems, noteId: note.id)
                          else
                            Text(
                              note.content.isEmpty ? 'No content added yet.' : note.content,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Colors.black87,
                                    height: 1.55,
                                  ),
                            ),
                          const SizedBox(height: 18),
                          Text(
                            'Updated ${DateFormat('dd MMM yyyy, hh:mm a').format(note.updatedAt)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (note.voicePath != null) ...<Widget>[
                    const SizedBox(height: 18),
                    Card(
                      color: Colors.white.withValues(alpha: 0.58),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(
                            _isPlayingVoice ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          ),
                        ),
                        title: const Text('Voice note'),
                        subtitle: Text(mediaDisplayName(note.voicePath!)),
                        onTap: () => _toggleVoice(note.voicePath!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_loading)
            const ColoredBox(
              color: Color(0x55000000),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _ChecklistView extends StatelessWidget {
  const _ChecklistView({required this.items, required this.noteId});
  final List<ChecklistItem> items;
  final String noteId;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<NotesProvider>();
    return Column(
      children: [
        for (int i = 0; i < items.length; i++)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: items[i].isDone,
            title: Text(
              items[i].text,
              style: TextStyle(
                color: Colors.black87,
                decoration: items[i].isDone ? TextDecoration.lineThrough : null,
                decorationColor: Colors.black54,
              ),
            ),
            onChanged: (_) async {
              final note = provider.getById(noteId);
              if (note == null) return;
              final updated = List<ChecklistItem>.from(note.checklistItems);
              updated[i] = updated[i].copyWith(isDone: !updated[i].isDone);
              await provider.saveNote(note.copyWith(checklistItems: updated, updatedAt: DateTime.now()));
            },
          ),
      ],
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label, required this.onColor});
  final String label;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: onColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(color: onColor, fontWeight: FontWeight.w600)),
    );
  }
}
