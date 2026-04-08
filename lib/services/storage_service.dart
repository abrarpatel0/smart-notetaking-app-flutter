import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/note_model.dart';

class StorageService {
  StorageService._();

  static const String notesBoxName = 'notes_box';
  static const String settingsBoxName = 'settings_box';
  static const String darkModeKey = 'dark_mode';
  static const String passwordLegacyKey = 'app_lock_password';
  static const String passwordHashKey = 'app_lock_password_hash';
  static const String passwordSaltKey = 'app_lock_password_salt';

  static late Box<Note> _notesBox;
  static late Box<dynamic> _settingsBox;

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(NoteAdapter());
    }
    _notesBox = await Hive.openBox<Note>(notesBoxName);
    _settingsBox = await Hive.openBox<dynamic>(settingsBoxName);
  }

  static List<Note> getNotes() {
    final notes = _notesBox.values.toList(growable: false);
    notes.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return notes;
  }

  static Note? getNoteById(String id) => _notesBox.get(id);

  static Future<void> saveNote(Note note) async {
    await _notesBox.put(note.id, note);
  }

  static Future<void> deleteNote(String id) async {
    await _notesBox.delete(id);
  }

  static bool get isDarkMode =>
      (_settingsBox.get(darkModeKey, defaultValue: false) as bool?) ?? false;

  static Future<void> setDarkMode(bool value) async {
    await _settingsBox.put(darkModeKey, value);
  }

  static String? get _legacyPassword =>
      _settingsBox.get(passwordLegacyKey) as String?;
  static String? get _passwordHash =>
      _settingsBox.get(passwordHashKey) as String?;
  static String? get _passwordSalt =>
      _settingsBox.get(passwordSaltKey) as String?;

  static bool get hasPassword =>
      ((_passwordHash ?? '').isNotEmpty && (_passwordSalt ?? '').isNotEmpty) ||
      ((_legacyPassword ?? '').isNotEmpty);

  static Future<void> setAppPassword(String password) async {
    final salt = _createSalt();
    final hash = _hashWithSalt(password: password, salt: salt);
    await _settingsBox.put(passwordSaltKey, salt);
    await _settingsBox.put(passwordHashKey, hash);
    await _settingsBox.delete(passwordLegacyKey);
  }

  static bool verifyPassword(String input) {
    final storedHash = _passwordHash;
    final storedSalt = _passwordSalt;
    if ((storedHash ?? '').isNotEmpty && (storedSalt ?? '').isNotEmpty) {
      final computed = _hashWithSalt(password: input, salt: storedSalt!);
      return computed == storedHash;
    }

    final legacy = _legacyPassword;
    if ((legacy ?? '').isEmpty || legacy != input) {
      return false;
    }

    // Seamless migration for previously stored plaintext passwords.
    setAppPassword(input);
    return true;
  }

  static String _createSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashWithSalt({
    required String password,
    required String salt,
  }) {
    final encoded = utf8.encode('$salt::$password');
    return sha256.convert(encoded).toString();
  }
}
