import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/note_model.dart';
import 'media_image.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onLongPress,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final color = Color(note.colorValue);
    final textColor = color.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
    final dateColor = textColor.withValues(alpha: 0.7);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Card(
        color: color,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[color, color.withValues(alpha: 0.92)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (note.imagePath != null) ...<Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: MediaImage(
                    path: note.imagePath!,
                    height: 116,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: <Widget>[
                  if (note.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(Icons.push_pin_rounded, size: 18, color: textColor),
                    ),
                  Expanded(
                    child: Text(
                      note.title.isEmpty ? 'Untitled note' : note.title,
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700, color: textColor),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (note.isLocked) Icon(Icons.lock_rounded, size: 18, color: textColor),
                ],
              ),
              const SizedBox(height: 10),
              if (note.isChecklist)
                _ChecklistPreview(items: note.checklistItems, textColor: textColor)
              else
                Text(
                  note.isLocked ? 'Locked content hidden' : _previewText(note),
                  style: TextStyle(fontSize: 14, height: 1.4, color: dateColor),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  _MetaPill(label: note.category, foregroundColor: textColor),
                  for (final tag in note.tags.take(2))
                    _MetaPill(label: '#$tag', foregroundColor: textColor),
                  if (note.tags.length > 2)
                    _MetaPill(label: '+${note.tags.length - 2}', foregroundColor: textColor),
                  if (note.voicePath != null)
                    _MetaPill(label: 'Voice', foregroundColor: textColor),
                  if (note.videoPath != null)
                    _MetaPill(label: 'Video', foregroundColor: textColor),
                  if (note.reminderAt != null)
                    _MetaPill(label: 'Reminder', foregroundColor: textColor),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                DateFormat('dd MMM, hh:mm a').format(note.updatedAt),
                style: TextStyle(fontSize: 12, color: dateColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _previewText(Note note) {
    final preview = note.content.trim();
    if (preview.isNotEmpty) return preview;
    if (note.hasMedia) return 'Tap to view multimedia attachments and details.';
    return 'Start writing your thoughts, plans, and ideas.';
  }
}

class _ChecklistPreview extends StatelessWidget {
  const _ChecklistPreview({required this.items, required this.textColor});
  final List<ChecklistItem> items;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final preview = items.take(4).toList();
    final done = items.where((i) => i.isDone).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in preview)
          Row(
            children: [
              Icon(
                item.isDone ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                size: 16,
                color: textColor.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: textColor.withValues(alpha: item.isDone ? 0.5 : 0.85),
                    decoration: item.isDone ? TextDecoration.lineThrough : null,
                    decorationColor: textColor.withValues(alpha: 0.5),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        if (items.length > 4)
          Text('+${items.length - 4} more',
              style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.6))),
        const SizedBox(height: 4),
        Text('$done / ${items.length} done',
            style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.7))),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.foregroundColor});
  final String label;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: foregroundColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foregroundColor,
        ),
      ),
    );
  }
}
