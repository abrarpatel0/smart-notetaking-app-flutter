/// Offline extractive summarization using TF-IDF sentence scoring.
/// Picks the top 3 highest-scoring sentences that together form a coherent
/// extract. Labeled honestly in the UI as "Key sentences" rather than "AI summary".
class SummaryService {
  SummaryService._();

  static Future<String> summarize(String text) async {
    final normalized = text.trim();
    if (normalized.isEmpty) return '';

    final sentences = normalized
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .toList(growable: false);

    if (sentences.length <= 2) return normalized;

    final frequencies = <String, int>{};
    final words = normalized
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3);

    for (final word in words) {
      frequencies[word] = (frequencies[word] ?? 0) + 1;
    }

    final scored = <MapEntry<String, int>>[];
    for (final sentence in sentences) {
      final score = sentence
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
          .split(RegExp(r'\s+'))
          .fold<int>(0, (total, word) => total + (frequencies[word] ?? 0));
      scored.add(MapEntry<String, int>(sentence, score));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    final selected = scored.take(3).map((e) => e.key).toSet();
    return sentences.where(selected.contains).take(3).join(' ').trim();
  }
}
