import 'package:hive/hive.dart';

class NoteFields {
  static const String personal = 'Personal';
  static const String study = 'Study';
  static const String work = 'Work';
  static const String ideas = 'Ideas';
  static const String tasks = 'Tasks';

  static const List<String> categories = <String>[
    personal,
    study,
    work,
    ideas,
    tasks,
  ];
}

class ChecklistItem {
  const ChecklistItem({required this.text, this.isDone = false});
  final String text;
  final bool isDone;

  ChecklistItem copyWith({String? text, bool? isDone}) =>
      ChecklistItem(text: text ?? this.text, isDone: isDone ?? this.isDone);

  Map<String, dynamic> toJson() => {'text': text, 'isDone': isDone};
  factory ChecklistItem.fromJson(Map<String, dynamic> j) =>
      ChecklistItem(text: j['text'] as String, isDone: (j['isDone'] as bool?) ?? false);
}

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    required this.colorValue,
    required this.category,
    this.isPinned = false,
    this.imagePath,
    this.videoPath,
    this.voicePath,
    this.reminderAt,
    this.isLocked = false,
    this.tags = const <String>[],
    this.checklistItems = const <ChecklistItem>[],
    this.deletedAt,
  });

  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int colorValue;
  final String category;
  final bool isPinned;
  final String? imagePath;
  final String? videoPath;
  final String? voicePath;
  final DateTime? reminderAt;
  final bool isLocked;
  final List<String> tags;
  final List<ChecklistItem> checklistItems;
  final DateTime? deletedAt;

  bool get hasMedia =>
      imagePath != null || videoPath != null || voicePath != null;

  bool get isDeleted => deletedAt != null;

  bool get isChecklist => checklistItems.isNotEmpty;

  Note copyWith({
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? colorValue,
    String? category,
    bool? isPinned,
    String? imagePath,
    String? videoPath,
    String? voicePath,
    DateTime? reminderAt,
    bool clearReminder = false,
    bool? isLocked,
    List<String>? tags,
    List<ChecklistItem>? checklistItems,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      colorValue: colorValue ?? this.colorValue,
      category: category ?? this.category,
      isPinned: isPinned ?? this.isPinned,
      imagePath: imagePath ?? this.imagePath,
      videoPath: videoPath ?? this.videoPath,
      voicePath: voicePath ?? this.voicePath,
      reminderAt: clearReminder ? null : reminderAt ?? this.reminderAt,
      isLocked: isLocked ?? this.isLocked,
      tags: tags ?? this.tags,
      checklistItems: checklistItems ?? this.checklistItems,
      deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
    );
  }
}

class NoteAdapter extends TypeAdapter<Note> {
  @override
  final int typeId = 0;

  @override
  Note read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{};
    for (var index = 0; index < fieldCount; index++) {
      fields[reader.readByte()] = reader.read();
    }

    DateTime? readDate(int key) {
      final value = fields[key];
      if (value == null) return null;
      if (value is DateTime) return value;
      return DateTime.fromMillisecondsSinceEpoch(value as int);
    }

    List<String> readTags() {
      final raw = fields[13];
      if (raw == null) return <String>[];
      if (raw is List) return raw.cast<String>();
      return <String>[];
    }

    List<ChecklistItem> readChecklist() {
      final raw = fields[14];
      if (raw == null) return <ChecklistItem>[];
      if (raw is List) {
        return raw.map((e) {
          if (e is Map) {
            return ChecklistItem.fromJson(Map<String, dynamic>.from(e));
          }
          return const ChecklistItem(text: '');
        }).toList();
      }
      return <ChecklistItem>[];
    }

    return Note(
      id: fields[0] as String,
      title: (fields[1] as String?) ?? '',
      content: (fields[2] as String?) ?? '',
      createdAt: readDate(3) ?? DateTime.now(),
      updatedAt: readDate(4) ?? DateTime.now(),
      colorValue: (fields[5] as int?) ?? 0xFFF6E7CB,
      category: (fields[6] as String?) ?? NoteFields.personal,
      isPinned: (fields[7] as bool?) ?? false,
      imagePath: fields[8] as String?,
      videoPath: fields[9] as String?,
      voicePath: fields[10] as String?,
      reminderAt: readDate(11),
      isLocked: (fields[12] as bool?) ?? false,
      tags: readTags(),
      checklistItems: readChecklist(),
      deletedAt: readDate(15),
    );
  }

  @override
  void write(BinaryWriter writer, Note obj) {
    writer
      ..writeByte(16)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.createdAt.millisecondsSinceEpoch)
      ..writeByte(4)
      ..write(obj.updatedAt.millisecondsSinceEpoch)
      ..writeByte(5)
      ..write(obj.colorValue)
      ..writeByte(6)
      ..write(obj.category)
      ..writeByte(7)
      ..write(obj.isPinned)
      ..writeByte(8)
      ..write(obj.imagePath)
      ..writeByte(9)
      ..write(obj.videoPath)
      ..writeByte(10)
      ..write(obj.voicePath)
      ..writeByte(11)
      ..write(obj.reminderAt?.millisecondsSinceEpoch)
      ..writeByte(12)
      ..write(obj.isLocked)
      ..writeByte(13)
      ..write(obj.tags)
      ..writeByte(14)
      ..write(obj.checklistItems.map((e) => e.toJson()).toList())
      ..writeByte(15)
      ..write(obj.deletedAt?.millisecondsSinceEpoch);
  }
}
