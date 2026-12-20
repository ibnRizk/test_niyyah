import 'package:share_plus/share_plus.dart';

import '../../features/intentions/domain/entities/intention.dart';

/// Shares an intention with its evidence, so others take it up too.
Future<void> shareIntention({
  required Intention intention,
  required String languageCode,
  required String footer,
}) {
  final e = intention.evidence;
  final text = [
    intention.title.of(languageCode),
    if (e != null) '${e.text}\n(${e.source.of(languageCode)})',
    footer,
  ].join('\n\n');
  return SharePlus.instance.share(ShareParams(text: text));
}
