import 'package:equatable/equatable.dart';

/// Text in both supported languages.
class LocalizedText extends Equatable {
  const LocalizedText({required this.ar, required this.en});

  /// The same text for every language (user-written content).
  const LocalizedText.same(String text) : ar = text, en = text;

  final String ar;
  final String en;

  String of(String languageCode) => languageCode == 'ar' ? ar : en;

  bool contains(String query) {
    final q = query.trim().toLowerCase();
    return ar.toLowerCase().contains(q) || en.toLowerCase().contains(q);
  }

  @override
  List<Object?> get props => [ar, en];
}

enum EvidenceType { quran, hadith }

/// The Quran verse or hadith an intention rests on.
class Evidence extends Equatable {
  const Evidence({
    required this.type,
    required this.text,
    required this.source,
  });

  final EvidenceType type;

  /// Arabic text of the verse or hadith.
  final String text;

  /// Surah and verse, or the hadith collection.
  final LocalizedText source;

  @override
  List<Object?> get props => [type, text, source];
}

class Intention extends Equatable {
  const Intention({
    required this.id,
    required this.categoryId,
    required this.title,
    this.evidence,
    this.isCustom = false,
  });

  final String id;
  final String categoryId;
  final LocalizedText title;

  /// Null for intentions the user wrote.
  final Evidence? evidence;
  final bool isCustom;

  @override
  List<Object?> get props => [id, categoryId, title, evidence, isCustom];
}

/// A daily action ("eating", "sleep"…) and the intentions to call up for it.
class IntentionCategory extends Equatable {
  const IntentionCategory({
    required this.id,
    required this.icon,
    required this.tone,
    required this.title,
    required this.moment,
    required this.intro,
    required this.intentions,
  });

  final String id;

  /// Icon key, mapped to an icon in presentation.
  final String icon;

  /// Color tone key, mapped to colors in presentation.
  final String tone;

  /// Short name: "الطعام".
  final LocalizedText title;

  /// The moment it applies to: "قبل الطعام".
  final LocalizedText moment;
  final LocalizedText intro;
  final List<Intention> intentions;

  IntentionCategory copyWith({List<Intention>? intentions}) =>
      IntentionCategory(
        id: id,
        icon: icon,
        tone: tone,
        title: title,
        moment: moment,
        intro: intro,
        intentions: intentions ?? this.intentions,
      );

  @override
  List<Object?> get props => [id, icon, tone, title, moment, intro, intentions];
}
