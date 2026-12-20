import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/home_widget_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/utils/hijri_date.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/progress_ring.dart';
import '../../../adhkar/domain/adhkar.dart';
import '../../../adhkar/presentation/wird_style.dart';
import '../../../sync/presentation/app_gate_cubit.dart';

/// Shows what one Android home widget looks like and how to add it.
class HomeWidgetCard extends StatelessWidget {
  const HomeWidgetCard._({
    required this.kind,
    required this.preview,
    required this.bodyKey,
    required this.features,
  });

  /// The intention of the hour, with the wird button.
  const HomeWidgetCard.intention({Key? key})
    : this._(
        kind: HomeWidgetKind.intention,
        preview: const HomeWidgetPreview(),
        bodyKey: 'add_widget_body',
        features: const [
          (Icons.schedule_rounded, 'widget_feature_time'),
          (Icons.calendar_month_rounded, 'widget_feature_hijri'),
          (Icons.auto_awesome_outlined, 'widget_feature_wird'),
          (Icons.touch_app_outlined, 'widget_feature_open'),
        ],
      );

  /// The salawat counter.
  const HomeWidgetCard.salawat({Key? key})
    : this._(
        kind: HomeWidgetKind.salawat,
        preview: const SalawatWidgetPreview(),
        bodyKey: 'salawat_widget_body',
        features: const [
          (Icons.touch_app_outlined, 'salawat_widget_feature_tap'),
          (Icons.sync_rounded, 'salawat_widget_feature_sync'),
          (Icons.donut_large_rounded, 'salawat_widget_feature_goal'),
        ],
      );

  final HomeWidgetKind kind;
  final Widget preview;
  final String bodyKey;

  /// An icon and a translation key per line.
  final List<(IconData, String)> features;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Backdrop(child: preview),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr(bodyKey),
                  style: AppTextStyles.label.copyWith(color: c.text),
                ),
                const SizedBox(height: 12),
                for (final (icon, key) in features)
                  _Feature(icon, context.tr(key)),
                const SizedBox(height: 16),
                _PinAction(kind: kind),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A preview of a home widget and the way to add it, opened from the
/// screen that widget belongs to so people learn it exists.
class HomeWidgetSheet extends StatelessWidget {
  const HomeWidgetSheet._(this.spec);

  /// What to show: the preview, text and features of one widget.
  final HomeWidgetCard spec;

  static Future<void> show(BuildContext context, HomeWidgetCard spec) =>
      showAppSheet<void>(context, (_) => HomeWidgetSheet._(spec));

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: context.tr('widget_sheet_title'),
      subtitle: context.tr(spec.bodyKey),
      footer: _PinAction(
        kind: spec.kind,
        onPlaced: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: _Backdrop(child: spec.preview),
          ),
          const SizedBox(height: 16),
          for (final (icon, key) in spec.features)
            _Feature(icon, context.tr(key)),
        ],
      ),
    );
  }
}

/// The button that puts [kind] on the home screen, or the steps to add it
/// by hand where the launcher will not let the app do it.
class _PinAction extends StatefulWidget {
  const _PinAction({required this.kind, this.onPlaced});
  final HomeWidgetKind kind;
  final VoidCallback? onPlaced;

  @override
  State<_PinAction> createState() => _PinActionState();
}

class _PinActionState extends State<_PinAction> {
  final _service = sl<HomeWidgetService>();
  late final Future<bool> _canPin = _service.canPin();
  bool _busy = false;
  bool _blocked = false;

  Future<void> _pin() async {
    setState(() => _busy = true);
    final outcome = await _service.pin(widget.kind);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _blocked = outcome == PinOutcome.blocked;
    });
    if (outcome != PinOutcome.placed) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(context.tr('widget_added'))));
    widget.onPlaced?.call();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _canPin,
    builder: (context, snap) => switch (snap.data) {
      null => const SizedBox(height: 56),
      false => _ManualSteps(text: context.tr('widget_manual_steps')),
      true when _blocked => _ManualSteps(
        key: const ValueKey('widget_pin_blocked'),
        text:
            '${context.tr('widget_pin_blocked')}\n'
            '${context.tr('widget_manual_steps')}',
      ),
      true => PrimaryButton(
        label: context.tr('add_widget'),
        icon: Icons.add_to_home_screen_rounded,
        onPressed: _busy ? null : _pin,
      ),
    },
  );
}

/// A soft "home screen" behind the preview.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: context.isDark
              ? [const Color(0xFF1C2E33), const Color(0xFF12201C)]
              : [const Color(0xFFE6EEF2), const Color(0xFFEEE8DC)],
        ),
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Column(
        children: [
          child,
          const SizedBox(height: 18),
          // Hints of app icons, so it reads as a home screen.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (context.isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The widget as Android draws it (see `niyyah_widget_layout.xml`).
class HomeWidgetPreview extends StatelessWidget {
  const HomeWidgetPreview({super.key});

  static const _logo = AssetImage('assets/branding/logo_mark.png');
  static const _date = Color(0xFFEFE3C6);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hijri = HijriDate.fromGregorian(now);
    final lang = context.lang;
    return AspectRatio(
      aspectRatio: 2.1,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [BrandColors.emerald, BrandColors.night],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: BrandColors.gold.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: BrandColors.night.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            const PositionedDirectional(
              end: -56,
              bottom: -64,
              child: Opacity(
                opacity: 0.1,
                child: Image(image: _logo, width: 180, height: 180),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _LogoBadge(size: 34),
                      const SizedBox(width: 8),
                      Flexible(
                        fit: FlexFit.tight,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: BrandColors.gold.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              '${context.numeral(hijri.day)} '
                              '${hijri.monthName(lang)} '
                              '${context.numeral(hijri.year)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(
                                color: _date,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _WirdPill(period: widgetWirdAt(now.hour)),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        width: 3,
                        height: 12,
                        decoration: BoxDecoration(
                          color: BrandColors.gold,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.tr('widget_preview_moment'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: BrandColors.gold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('widget_preview_intention'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headline.copyWith(
                      color: Colors.white,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The salawat widget as Android draws it (see `salawat_widget_layout.xml`).
class SalawatWidgetPreview extends StatelessWidget {
  const SalawatWidgetPreview({super.key});

  static const _caption = Color(0xFFBFDDD3);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 210,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [BrandColors.emerald, BrandColors.night],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: BrandColors.gold.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: BrandColors.night.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            const PositionedDirectional(
              end: -60,
              bottom: -60,
              child: Opacity(
                opacity: 0.1,
                child: Image(
                  image: HomeWidgetPreview._logo,
                  width: 160,
                  height: 160,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: BrandColors.gold.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      context.tr('salawat_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: BrandColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ProgressRing(
                    value: 0.33,
                    size: 90,
                    stroke: 5,
                    color: BrandColors.gold,
                    trackColor: Colors.white.withValues(alpha: 0.18),
                    child: Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: BrandColors.emerald,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: BrandColors.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        context.numeral(33),
                        style: AppTextStyles.headline.copyWith(
                          color: Colors.white,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('salawat_phrase'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                  Text(
                    context.tr('salawat_progress', {
                      'n': 33,
                      'm': context.select(
                        (AppGateCubit g) => g.state.config.salawatDailyGoal,
                      ),
                    }),
                    style: AppTextStyles.caption.copyWith(
                      color: _caption,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The wird the widget's button opens at [hour]; mirrors `wirdFor` in
/// `NiyyahWidgetProvider.kt`. There is always one, so the button never hides.
AdhkarPeriod widgetWirdAt(int hour) => switch (hour) {
  >= 4 && < 12 => AdhkarPeriod.morning,
  >= 12 && < 21 => AdhkarPeriod.evening,
  _ => AdhkarPeriod.sleep,
};

/// The widget's button to the wird that fits the time.
class _WirdPill extends StatelessWidget {
  const _WirdPill({required this.period});
  final AdhkarPeriod period;

  @override
  Widget build(BuildContext context) => Container(
    height: 32,
    padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 12, 0),
    decoration: BoxDecoration(
      color: BrandColors.gold,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(period.icon, size: 15, color: BrandColors.night),
        const SizedBox(width: 5),
        Text(
          context.tr(period.titleKey),
          style: AppTextStyles.caption.copyWith(
            color: BrandColors.night,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// The crescent and calligraphy of the logo in a gold ring, as on the widget.
class _LogoBadge extends StatelessWidget {
  const _LogoBadge({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: BrandColors.night,
      border: Border.all(color: BrandColors.gold, width: 0.8),
    ),
    child: ClipOval(
      child: Transform.scale(
        // The mark's crescent fills ~70% of the image.
        scale: 1.46,
        child: const Image(image: HomeWidgetPreview._logo),
      ),
    ),
  );
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body.copyWith(
                color: c.textMuted,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualSteps extends StatelessWidget {
  const _ManualSteps({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, size: 20, color: c.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body.copyWith(color: c.text, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
