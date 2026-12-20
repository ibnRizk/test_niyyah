import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../domain/adhkar.dart';
import '../../../../core/widgets/progress_ring.dart';

/// One dhikr: tap anywhere on it to count a repetition.
class DhikrCard extends StatelessWidget {
  const DhikrCard({
    super.key,
    required this.dhikr,
    required this.index,
    required this.count,
    required this.onTap,
    required this.onReset,
  });

  final Dhikr dhikr;
  final int index;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onReset;

  bool get _done => count >= dhikr.count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final remaining = dhikr.count - count;
    return Semantics(
      button: !_done,
      label: _done
          ? context.tr('adhkar_done')
          : context.tr('adhkar_remaining', {'n': remaining}),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: _done ? c.surfaceMuted : c.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _done ? c.primary.withValues(alpha: 0.45) : c.border,
            width: _done ? 1.4 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: _done ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _Chip(
                        text: context.numeral(index),
                        color: c.textMuted,
                        background: c.border,
                      ),
                      if (dhikr.isQuran) ...[
                        const SizedBox(width: 6),
                        _Chip(
                          text: context.tr('adhkar_quran'),
                          color: c.primary,
                          background: c.primarySoft,
                        ),
                      ],
                      const Spacer(),
                      Text(
                        dhikr.count == 1
                            ? context.tr('adhkar_once')
                            : context.tr('adhkar_times', {'n': dhikr.count}),
                        style: AppTextStyles.caption.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // The words stay Arabic, whatever the app language.
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      style: AppTextStyles.quote.copyWith(
                        fontSize: 20,
                        height: 2,
                        color: _done ? c.textMuted : c.text,
                      ),
                      child: Text(dhikr.text, textAlign: TextAlign.start),
                    ),
                  ),
                  if (dhikr.virtue != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: c.accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              dhikr.virtue!.of(lang),
                              style: AppTextStyles.caption.copyWith(
                                color: c.text,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dhikr.source.of(lang),
                          style: AppTextStyles.caption.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                      ),
                      if (count > 0)
                        IconButton(
                          tooltip: context.tr('adhkar_reset_one'),
                          onPressed: onReset,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.replay_rounded,
                            size: 18,
                            color: c.textMuted,
                          ),
                        ),
                      const SizedBox(width: 4),
                      _Counter(count: count, target: dhikr.count),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.count, required this.target});
  final int count;
  final int target;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = count >= target;
    // A small pulse on every count.
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: count == 0 ? 1 : 1.12, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: ProgressRing(
        value: count / target,
        size: 58,
        stroke: 4,
        color: c.primary,
        trackColor: c.border,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: done
              ? Icon(
                  Icons.check_rounded,
                  key: const ValueKey('done'),
                  color: c.primary,
                  size: 26,
                )
              // Counts down what is left, so a zero never shows.
              : Text(
                  context.numeral(target - count),
                  key: const ValueKey('count'),
                  style: AppTextStyles.label.copyWith(
                    color: c.text,
                    fontSize: target - count >= 100 ? 15 : 18,
                    height: 1,
                  ),
                ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.color,
    required this.background,
  });
  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: AppTextStyles.caption.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
