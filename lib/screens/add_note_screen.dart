import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:uuid/uuid.dart';

import '../models/note_model.dart';
import '../providers/notes_provider.dart';
import '../services/media_storage_service.dart';
import '../services/storage_service.dart';
import '../services/voice_note_service.dart';
import '../utils/theme.dart';
import '../utils/media_utils.dart';
import '../widgets/category_chip.dart';
import '../widgets/color_picker.dart';
import '../widgets/media_image.dart';

class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({super.key, this.noteId});

  final String? noteId;
  bool get isEditing => noteId != null;

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final SpeechToText _speechToText = SpeechToText();
  final FlutterSoundPlayer _audioPreviewPlayer = FlutterSoundPlayer();

  AudioRecorder? _audioRecorder;
  Note? _existingNote;
  int _selectedColor = NoteColors.colors.first.toARGB32();
  String _category = NoteFields.personal;
  String? _imagePath;
  String? _videoPath;
  String? _voicePath;
  DateTime? _reminderAt;
  bool _isLocked = false;
  bool _isRecording = false;
  bool _isListening = false;
  bool _isPlayingVoice = false;
  final bool _isBusy = false;
  String _dictationSeed = '';
  List<String> _tags = <String>[];
  List<ChecklistItem> _checklistItems = <ChecklistItem>[];
  bool _isChecklistMode = false;
  final TextEditingController _newItemController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<NotesProvider>();
    if (widget.noteId != null) {
      _existingNote = provider.getById(widget.noteId!);
    }
    final note = _existingNote;
    if (note != null) {
      _titleController.text = note.title;
      _contentController.text = note.content;
      _selectedColor = note.colorValue;
      _category = note.category;
      _imagePath = note.imagePath;
      _videoPath = note.videoPath;
      _voicePath = note.voicePath;
      _reminderAt = note.reminderAt;
      _isLocked = note.isLocked;
      _tags = List<String>.from(note.tags);
      _checklistItems = List<ChecklistItem>.from(note.checklistItems);
      _isChecklistMode = note.isChecklist;
    }
    _initAudio();
  }

  Future<void> _initAudio() async {
    _audioRecorder = await VoiceNoteService.createRecorder();
    await _audioPreviewPlayer.openPlayer();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    _newItemController.dispose();
    _speechToText.cancel();
    _audioRecorder?.dispose();
    _audioPreviewPlayer.closePlayer();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source);
    if (file == null) return;
    final persistedPath = await MediaStorageService.persistPickedMedia(
      file: file,
      folderName: 'images',
    );
    setState(() => _imagePath = persistedPath);
  }

  Future<void> _pickVideo(ImageSource source) async {
    final file = await ImagePicker().pickVideo(source: source);
    if (file == null) return;
    final persistedPath = await MediaStorageService.persistPickedMedia(
      file: file,
      folderName: 'videos',
    );
    setState(() => _videoPath = persistedPath);
  }

  Future<void> _toggleRecording() async {
    final recorder = _audioRecorder;
    if (recorder == null) return;

    if (_isRecording) {
      final path = await recorder.stop();
      if (!mounted) return;
      setState(() {
        _voicePath = path;
        _isRecording = false;
      });
      return;
    }

    final hasPermission = await recorder.hasPermission();
    if (!hasPermission) {
      _showMessage('Microphone permission is required.');
      return;
    }

    final path = await VoiceNoteService.nextVoicePath();
    await recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: path,
    );
    if (!mounted) return;
    setState(() {
      _voicePath = path;
      _isRecording = true;
    });
  }

  Future<void> _toggleSpeechToText() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
      return;
    }

    final available = await _speechToText.initialize();
    if (!available) {
      _showMessage('Speech recognition is unavailable on this device.');
      return;
    }

    setState(() {
      _isListening = true;
      _dictationSeed = _contentController.text.trim();
    });
    await _speechToText.listen(
      onResult: (result) {
        if (!mounted) return;
        final spokenText = result.recognizedWords.trim();
        _contentController.text = _dictationSeed.isEmpty
            ? spokenText
            : '$_dictationSeed $spokenText';
        _contentController.selection = TextSelection.fromPosition(
          TextPosition(offset: _contentController.text.length),
        );
        if (result.finalResult) setState(() => _isListening = false);
      },
    );
  }



  Future<void> _toggleVoicePreview() async {
    if (_voicePath == null) return;
    if (_isPlayingVoice) {
      await _audioPreviewPlayer.stopPlayer();
      setState(() => _isPlayingVoice = false);
      return;
    }
    await _audioPreviewPlayer.startPlayer(
      fromURI: _voicePath,
      whenFinished: () {
        if (!mounted) return;
        setState(() => _isPlayingVoice = false);
      },
    );
    setState(() => _isPlayingVoice = true);
  }

  Future<void> _toggleLock() async {
    if (_isLocked) {
      setState(() => _isLocked = false);
      return;
    }
    if (!StorageService.hasPassword) {
      final controller = TextEditingController();
      final password = await showDialog<String>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Set app password'),
            content: TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Password'),
            ),
            actions: <Widget>[
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, controller.text.trim()),
                  child: const Text('Save')),
            ],
          );
        },
      );
      controller.dispose();
      if (password == null || password.isEmpty) return;
      await StorageService.setAppPassword(password);
    }
    setState(() => _isLocked = true);
  }

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      initialDate: _reminderAt ?? now,
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderAt ?? now),
    );
    if (time == null) return;
    setState(() {
      _reminderAt = DateTime(
          date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _addTag(String tag) {
    final trimmed = tag.trim();
    if (trimmed.isNotEmpty && !_tags.contains(trimmed)) {
      setState(() => _tags.add(trimmed));
    }
    _tagController.clear();
  }

  void _removeTag(String tag) => setState(() => _tags.remove(tag));

  void _addChecklistItem() {
    final text = _newItemController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklistItems.add(ChecklistItem(text: text));
      _newItemController.clear();
    });
  }

  void _toggleChecklistItem(int index) {
    setState(() {
      _checklistItems[index] = _checklistItems[index]
          .copyWith(isDone: !_checklistItems[index].isDone);
    });
  }

  void _removeChecklistItem(int index) {
    setState(() => _checklistItems.removeAt(index));
  }

  Future<void> _saveNote() async {
    final notesProvider = context.read<NotesProvider>();
    final navigator = Navigator.of(context);
    if (_isRecording) {
      await _toggleRecording();
      if (!mounted) return;
    }
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty &&
        content.isEmpty &&
        _imagePath == null &&
        _videoPath == null &&
        _voicePath == null &&
        _checklistItems.isEmpty) {
      navigator.pop();
      return;
    }

    final now = DateTime.now();
    final note = Note(
      id: _existingNote?.id ?? const Uuid().v4(),
      title: title,
      content: content,
      createdAt: _existingNote?.createdAt ?? now,
      updatedAt: now,
      colorValue: _selectedColor,
      category: _category,
      isPinned: _existingNote?.isPinned ?? false,
      imagePath: _imagePath,
      videoPath: _videoPath,
      voicePath: _voicePath,
      reminderAt: _reminderAt,
      isLocked: _isLocked,
      tags: _tags,
      checklistItems: _isChecklistMode ? _checklistItems : <ChecklistItem>[],
    );

    await notesProvider.saveNote(note);
    if (!mounted) return;
    navigator.pop();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(_selectedColor);

    return Scaffold(
      backgroundColor: color,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Note' : 'Add Note'),
        actions: <Widget>[
          IconButton(
            tooltip: _isListening ? 'Stop dictation' : 'Speech to text',
            onPressed: _toggleSpeechToText,
            icon: Icon(
              _isListening ? Icons.mic_off_rounded : Icons.mic_none_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Save note',
            onPressed: _saveNote,
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextField(
                    controller: _titleController,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    decoration: const InputDecoration(
                      hintText: 'Title',
                      fillColor: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Toggle checklist / text mode
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('Text'),
                        selected: !_isChecklistMode,
                        onSelected: (_) => setState(() => _isChecklistMode = false),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Checklist'),
                        selected: _isChecklistMode,
                        onSelected: (_) => setState(() => _isChecklistMode = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (!_isChecklistMode)
                    TextField(
                      controller: _contentController,
                      minLines: 10,
                      maxLines: null,
                      decoration: InputDecoration(
                        hintText: _isListening
                            ? 'Listening... start speaking'
                            : 'Write or dictate your note',
                        fillColor: Colors.white70,
                      ),
                    )
                  else
                    _SectionCard(
                      title: 'Checklist',
                      child: Column(
                        children: [
                          for (int i = 0; i < _checklistItems.length; i++)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Checkbox(
                                value: _checklistItems[i].isDone,
                                onChanged: (_) => _toggleChecklistItem(i),
                              ),
                              title: Text(
                                _checklistItems[i].text,
                                style: TextStyle(
                                  decoration: _checklistItems[i].isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              trailing: IconButton(
                                onPressed: () => _removeChecklistItem(i),
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _newItemController,
                                  decoration: const InputDecoration(
                                    hintText: 'Add item...',
                                    fillColor: Colors.white54,
                                  ),
                                  onSubmitted: (_) => _addChecklistItem(),
                                ),
                              ),
                              IconButton(
                                onPressed: _addChecklistItem,
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  _SectionCard(
                    title: 'Tags',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in _tags)
                              Chip(
                                label: Text(tag),
                                onDeleted: () => _removeTag(tag),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _tagController,
                                decoration: const InputDecoration(
                                  hintText: 'Add a tag...',
                                  fillColor: Colors.white54,
                                ),
                                onSubmitted: _addTag,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _addTag(_tagController.text),
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Category',
                    child: Wrap(
                      children: <Widget>[
                        for (final category in NoteFields.categories)
                          CategoryChip(
                            label: category,
                            selected: _category == category,
                            onTap: () => setState(() => _category = category),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Note color',
                    child: ColorPicker(
                      selectedColorValue: _selectedColor,
                      onColorSelected: (value) =>
                          setState(() => _selectedColor = value),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Attachments',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.image_outlined),
                              label: const Text('Image'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _pickVideo(ImageSource.gallery),
                              icon: const Icon(Icons.video_collection_outlined),
                              label: const Text('Video'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _toggleRecording,
                              icon: Icon(_isRecording
                                  ? Icons.stop_circle_outlined
                                  : Icons.mic_none_rounded),
                              label:
                                  Text(_isRecording ? 'Stop Voice' : 'Voice'),
                            ),

                          ],
                        ),
                        if (_imagePath != null) ...<Widget>[
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: MediaImage(
                              path: _imagePath!,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ],
                        if (_videoPath != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                  child: Icon(Icons.play_arrow_rounded)),
                              title: const Text('Video attached'),
                              subtitle: Text(mediaDisplayName(_videoPath!)),
                              trailing: IconButton(
                                onPressed: () =>
                                    setState(() => _videoPath = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ),
                          ),
                        if (_voicePath != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                child: Icon(_isPlayingVoice
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded),
                              ),
                              title: const Text('Voice note attached'),
                              subtitle: Text(mediaDisplayName(_voicePath!)),
                              onTap: _toggleVoicePreview,
                              trailing: IconButton(
                                onPressed: () =>
                                    setState(() => _voicePath = null),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Smart tools',
                    child: Column(
                      children: <Widget>[
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: _isLocked,
                          onChanged: (_) => _toggleLock(),
                          title: const Text('Lock this note'),
                          subtitle: const Text('Hide content until password unlock'),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Reminder'),
                          subtitle: Text(
                            _reminderAt == null
                                ? 'No reminder selected'
                                : DateFormat('dd MMM yyyy, hh:mm a').format(_reminderAt!),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: <Widget>[
                              IconButton(
                                onPressed: _pickReminder,
                                icon: const Icon(Icons.notifications_active_outlined),
                              ),
                              if (_reminderAt != null)
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _reminderAt = null),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isBusy)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
