import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../domain/entities/intention.dart';

/// A verse or hadith in Amiri, with its source.
class EvidenceText extends StatelessWidget {
  const EvidenceText({
    super.key,
    required this.evidence,
    this.color,
    this.sourceColor,
    this.fontSize = 17,
    this.maxLines,
  });

  final Evidence evidence;
  final Color? color;
  final Color? sourceColor;
  final double fontSize;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          evidence.text,
          textDirection: TextDirection.rtl,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          style: AppTextStyles.quote.copyWith(
            color: color ?? c.quote,
            fontSize: fontSize,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          evidence.source.of(context.lang),
          style: AppTextStyles.caption.copyWith(
            color: sourceColor ?? c.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
