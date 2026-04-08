import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/notes_provider.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: [
          Consumer<NotesProvider>(
            builder: (context, provider, _) {
              if (provider.trashedNotes.isEmpty) return const SizedBox.shrink();
              return TextButton(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Empty trash?'),
                      content: const Text(
                          'All trashed notes will be permanently deleted. This cannot be undone.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Empty')),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    await context.read<NotesProvider>().emptyTrash();
                  }
                },
                child: const Text('Empty all'),
              );
            },
          ),
        ],
      ),
      body: Consumer<NotesProvider>(
        builder: (context, provider, _) {
          final trashed = provider.trashedNotes;
          if (trashed.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_outline_rounded, size: 54, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Trash is empty',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8),
                  Text('Notes deleted here are permanently removed after 30 days.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: trashed.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final note = trashed[index];
              final daysLeft = 30 -
                  DateTime.now()
                      .difference(note.deletedAt!)
                      .inDays
                      .clamp(0, 30);
              return Card(
                child: ListTile(
                  title: Text(note.title.isEmpty ? 'Untitled note' : note.title),
                  subtitle: Text(
                    'Deleted ${DateFormat('dd MMM yyyy').format(note.deletedAt!)} · '
                    'Permanent in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Restore',
                        onPressed: () => provider.restoreFromTrash(note.id),
                        icon: const Icon(Icons.restore_rounded),
                      ),
                      IconButton(
                        tooltip: 'Delete forever',
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete permanently?'),
                              content: const Text('This note cannot be recovered.'),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel')),
                                FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Delete')),
                              ],
                            ),
                          );
                          if (confirmed == true && context.mounted) {
                            await provider.deleteNotePermanently(note.id);
                          }
                        },
                        icon: Icon(Icons.delete_forever_rounded,
                            color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
