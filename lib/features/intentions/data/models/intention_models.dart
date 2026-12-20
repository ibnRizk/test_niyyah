import '../../domain/entities/intention.dart';

/// Parses `assets/data/intentions.json` (and, later, the same shape from the
/// backend).
abstract final class IntentionJson {
  static List<IntentionCategory> categories(Map<String, dynamic> json) {
    final list = json['categories'] as List<dynamic>? ?? const [];
    return list
        .map((c) => category(c as Map<String, dynamic>))
        .toList(growable: false);
  }

  static IntentionCategory category(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final intentions = (json['intentions'] as List<dynamic>? ?? const [])
        .map((i) => intention(i as Map<String, dynamic>, id))
        .toList(growable: false);
    return IntentionCategory(
      id: id,
      icon: json['icon'] as String? ?? id,
      tone: json['tone'] as String? ?? 'emerald',
      title: text(json['title']),
      moment: text(json['moment'] ?? json['title']),
      intro: text(json['intro'] ?? const {'ar': '', 'en': ''}),
      intentions: intentions,
    );
  }

  static Intention intention(Map<String, dynamic> json, String categoryId) {
    final evidence = json['evidence'] as Map<String, dynamic>?;
    return Intention(
      id: json['id'] as String,
      categoryId: categoryId,
      title: text(json['title']),
      evidence: evidence == null
          ? null
          : Evidence(
              type: evidence['type'] == 'quran'
                  ? EvidenceType.quran
                  : EvidenceType.hadith,
              text: evidence['text'] as String,
              source: text(evidence['source']),
            ),
    );
  }

  static LocalizedText text(Object? json) {
    final map = json as Map<String, dynamic>;
    final ar = map['ar'] as String? ?? '';
    return LocalizedText(ar: ar, en: map['en'] as String? ?? ar);
  }
}

/// A row of the `custom_intentions` table.
abstract final class CustomIntentionRow {
  static Intention toEntity(Map<String, Object?> row) => Intention(
    id: row['id'] as String,
    categoryId: row['category_id'] as String,
    title: LocalizedText.same(row['title'] as String),
    isCustom: true,
  );

  static Map<String, Object?> fromEntity(Intention intention, DateTime at) => {
    'id': intention.id,
    'category_id': intention.categoryId,
    'title': intention.title.ar,
    'created_at': at.millisecondsSinceEpoch,
  };
}
