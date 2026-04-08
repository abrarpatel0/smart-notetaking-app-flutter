// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';

import '../models/note_model.dart';
import '../providers/notes_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/category_chip.dart';
import '../widgets/note_card.dart';
import '../widgets/search_bar.dart';
import 'add_note_screen.dart';
import 'locked_note_screen.dart';
import 'note_detail_screen.dart';
import 'trash_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showSortSheet(BuildContext context, NotesProvider provider) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final options = {
          SortOption.updatedDesc: 'Last modified (newest)',
          SortOption.updatedAsc: 'Last modified (oldest)',
          SortOption.titleAZ: 'Title A → Z',
          SortOption.titleZA: 'Title Z → A',
          SortOption.createdDesc: 'Date created (newest)',
        };
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Sort notes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            for (final entry in options.entries)
              RadioListTile<SortOption>(
                title: Text(entry.value),
                value: entry.key,
                groupValue: provider.sortOption,
                onChanged: (v) {
                  if (v != null) {
                    provider.setSortOption(v);
                    Navigator.pop(ctx);
                  }
                },
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 4 : width >= 640 ? 3 : 2;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Consumer<NotesProvider>(
            builder: (context, notesProvider, child) {
              return CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Smart Multimedia Notes',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Capture ideas, reminders, images, voice, and quick summaries.',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sort',
                                onPressed: () => _showSortSheet(context, notesProvider),
                                icon: const Icon(Icons.sort_rounded),
                              ),
                              IconButton(
                                tooltip: 'Trash',
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(builder: (_) => const TrashScreen()),
                                ),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                              IconButton.filledTonal(
                                onPressed: themeProvider.toggleTheme,
                                icon: Icon(
                                  themeProvider.isDarkMode
                                      ? Icons.light_mode_rounded
                                      : Icons.dark_mode_rounded,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          CustomSearchBar(onChanged: notesProvider.search),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 42,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: <Widget>[
                                CategoryChip(
                                  label: 'All',
                                  selected: notesProvider.selectedCategory == 'All',
                                  onTap: () => notesProvider.setCategory('All'),
                                ),
                                for (final category in NoteFields.categories)
                                  CategoryChip(
                                    label: category,
                                    selected: notesProvider.selectedCategory == category,
                                    onTap: () => notesProvider.setCategory(category),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                      ),
                    ),
                  ),
                  if (notesProvider.notes.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.sticky_note_2_outlined,
                                size: 54,
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.7),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No notes yet',
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Create your first note with text, media, reminders, and smart tools.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                      sliver: SliverMasonryGrid.count(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childCount: notesProvider.notes.length,
                        itemBuilder: (context, index) {
                          final note = notesProvider.notes[index];
                          return Dismissible(
                            key: ValueKey<String>(note.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: Theme.of(context).colorScheme.onErrorContainer,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Trash',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Theme.of(context).colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            onDismissed: (_) async {
                              await notesProvider.moveToTrash(note.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Moved to trash'),
                                  action: SnackBarAction(
                                    label: 'Restore',
                                    onPressed: () => notesProvider.restoreFromTrash(note.id),
                                  ),
                                ),
                              );
                            },
                            child: NoteCard(
                              note: note,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => note.isLocked
                                      ? LockedNoteScreen(noteId: note.id)
                                      : NoteDetailScreen(noteId: note.id),
                                ),
                              ),
                              onLongPress: () => notesProvider.togglePin(note),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AddNoteScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Note'),
      ),
    );
  }
}
