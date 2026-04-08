import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notes_provider.dart';
import '../services/storage_service.dart';
import 'note_detail_screen.dart';

class LockedNoteScreen extends StatefulWidget {
  const LockedNoteScreen({super.key, required this.noteId});

  final String noteId;

  @override
  State<LockedNoteScreen> createState() => _LockedNoteScreenState();
}

class _LockedNoteScreenState extends State<LockedNoteScreen> {
  final TextEditingController _passwordController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _unlock() {
    if (!StorageService.verifyPassword(_passwordController.text.trim())) {
      setState(() {
        _error = 'Incorrect password';
      });
      return;
    }

    final notesProvider = context.read<NotesProvider>();
    final note = notesProvider.getById(widget.noteId);
    if (note == null || !mounted) {
      Navigator.pop(context);
      return;
    }
    notesProvider.markNoteUnlocked(note.id);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NoteDetailScreen(noteId: note.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unlock Note')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.lock_outline_rounded, size: 38),
                    const SizedBox(height: 16),
                    Text(
                      'This note is locked',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter the app password to reveal the note content.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        errorText: _error,
                      ),
                      onSubmitted: (_) => _unlock(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _unlock,
                        child: const Text('Unlock'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
