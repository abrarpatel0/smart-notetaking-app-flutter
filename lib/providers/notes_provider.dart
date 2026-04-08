import 'package:flutter/foundation.dart';

import '../models/note_model.dart';
import '../services/media_deletion_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

enum SortOption { updatedDesc, updatedAsc, titleAZ, titleZA, createdDesc }

class NotesProvider extends ChangeNotifier {
  NotesProvider() {
    loadNotes();
    _purgeTrashed();
  }

  List<Note> _notes = <Note>[];
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final Set<String> _unlockedNoteIds = <String>{};
  SortOption _sortOption = SortOption.updatedDesc;

  List<Note> get notes => List<Note>.unmodifiable(_filteredNotes);
  String get selectedCategory => _selectedCategory;
  SortOption get sortOption => _sortOption;

  List<Note> get pinnedNotes =>
      _filteredNotes.where((note) => note.isPinned).toList(growable: false);

  List<Note> get unpinnedNotes =>
      _filteredNotes.where((note) => !note.isPinned).toList(growable: false);

  /// Notes in the trash (soft-deleted)
  List<Note> get trashedNotes => _notes
      .where((n) => n.isDeleted)
      .toList(growable: false)
        ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

  List<Note> get _filteredNotes {
    final active = _notes.where((note) => !note.isDeleted);
    final filtered = active.where((note) {
      final matchesQuery = _searchQuery.isEmpty ||
          (!note.isLocked &&
              (note.title
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()) ||
                  note.content
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()) ||
                  note.tags.any((t) =>
                      t.toLowerCase().contains(_searchQuery.toLowerCase()))));
      final matchesCategory =
          _selectedCategory == 'All' || note.category == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList(growable: true);

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return _compareNotes(a, b);
    });
    return filtered;
  }

  int _compareNotes(Note a, Note b) {
    switch (_sortOption) {
      case SortOption.updatedDesc:
        return b.updatedAt.compareTo(a.updatedAt);
      case SortOption.updatedAsc:
        return a.updatedAt.compareTo(b.updatedAt);
      case SortOption.titleAZ:
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      case SortOption.titleZA:
        return b.title.toLowerCase().compareTo(a.title.toLowerCase());
      case SortOption.createdDesc:
        return b.createdAt.compareTo(a.createdAt);
    }
  }

  void setSortOption(SortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void loadNotes() {
    _notes = StorageService.getNotes();
    notifyListeners();
  }

  Future<void> saveNote(Note note) async {
    await StorageService.saveNote(note);
    await _syncReminder(note);
    if (!note.isLocked) {
      _unlockedNoteIds.remove(note.id);
    }
    loadNotes();
  }

  /// Soft delete — moves note to trash
  Future<void> moveToTrash(String id) async {
    final note = StorageService.getNoteById(id);
    if (note == null) return;
    await NotificationService.cancelReminder(
      NotificationService.reminderIdFromNoteId(id),
    );
    await StorageService.saveNote(
      note.copyWith(deletedAt: DateTime.now()),
    );
    _unlockedNoteIds.remove(id);
    loadNotes();
  }

  /// Restore from trash
  Future<void> restoreFromTrash(String id) async {
    final note = StorageService.getNoteById(id);
    if (note == null) return;
    await StorageService.saveNote(note.copyWith(clearDeletedAt: true));
    loadNotes();
  }

  /// Permanently delete (also deletes media files)
  Future<void> deleteNotePermanently(String id) async {
    final note = StorageService.getNoteById(id);
    if (note != null) {
      await MediaDeletionService.deleteNoteMedia(note);
    }
    await StorageService.deleteNote(id);
    await NotificationService.cancelReminder(
      NotificationService.reminderIdFromNoteId(id),
    );
    _unlockedNoteIds.remove(id);
    loadNotes();
  }

  /// Empty entire trash
  Future<void> emptyTrash() async {
    final trashed = List<Note>.from(trashedNotes);
    for (final note in trashed) {
      await MediaDeletionService.deleteNoteMedia(note);
      await StorageService.deleteNote(note.id);
    }
    loadNotes();
  }

  Future<void> togglePin(Note note) async {
    await saveNote(
      note.copyWith(isPinned: !note.isPinned, updatedAt: DateTime.now()),
    );
  }

  Future<void> toggleLock(Note note, bool isLocked) async {
    await saveNote(
      note.copyWith(isLocked: isLocked, updatedAt: DateTime.now()),
    );
  }

  void search(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  Note? getById(String id) => StorageService.getNoteById(id);

  bool isNoteUnlocked(String id) => _unlockedNoteIds.contains(id);

  void markNoteUnlocked(String id) {
    _unlockedNoteIds.add(id);
    notifyListeners();
  }

  Future<void> _syncReminder(Note note) async {
    final reminderId = NotificationService.reminderIdFromNoteId(note.id);
    await NotificationService.cancelReminder(reminderId);
    if (note.reminderAt == null) return;
    await NotificationService.scheduleNoteReminder(
      id: reminderId,
      title: note.title.isEmpty ? 'Smart note reminder' : note.title,
      body: note.content.isEmpty ? 'Open your note' : note.content,
      scheduledAt: note.reminderAt!,
    );
  }

  /// Auto-purge notes trashed more than 30 days ago
  void _purgeTrashed() {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final toDelete = _notes
        .where((n) => n.isDeleted && n.deletedAt!.isBefore(cutoff))
        .toList();
    for (final note in toDelete) {
      deleteNotePermanently(note.id);
    }
  }
}
