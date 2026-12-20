import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/star_rosette.dart';
import '../../settings/domain/settings_repository.dart';
import '../../settings/presentation/cubit/app_settings_cubit.dart';

/// The first screen of a new install: language and light or dark look.
/// Each choice applies at once, so the user sees what they pick.
class FirstLaunchSetup extends StatelessWidget {
  const FirstLaunchSetup({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<AppSettingsCubit>();
    // What is on screen now, also while the mode still follows the phone.
    final shown = Theme.of(context).brightness;
    final language = context.select(
      (AppSettingsCubit s) => s.state.locale.languageCode,
    );

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
              children: [
                Center(child: StarRosette(size: 56, color: c.primary)),
                const SizedBox(height: 20),
                Text(
                  context.tr('setup_title'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display.copyWith(color: c.text),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('setup_subtitle'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: 32),
                _Heading(context.tr('language')),
                Row(
                  children: [
                    for (final (code, name, sample) in const [
                      ('ar', 'العربية', 'ع'),
                      ('en', 'English', 'Aa'),
                    ]) ...[
                      if (code == 'en') const SizedBox(width: 12),
                      Expanded(
                        child: _Option(
                          key: ValueKey('language_$code'),
                          selected: language == code,
                          onTap: () => cubit.setLanguage(code),
                          label: name,
                          preview: Text(
                            sample,
                            style: AppTextStyles.display.copyWith(
                              color: language == code ? c.primary : c.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 28),
                _Heading(context.tr('appearance')),
                Row(
                  children: [
                    for (final (mode, brightness) in const [
                      (AppThemeMode.light, Brightness.light),
                      (AppThemeMode.dark, Brightness.dark),
                    ]) ...[
                      if (mode == AppThemeMode.dark) const SizedBox(width: 12),
                      Expanded(
                        child: _Option(
                          key: ValueKey('theme_${mode.name}'),
                          selected: shown == brightness,
                          onTap: () => cubit.setThemeMode(mode),
                          label: context.tr('theme_${mode.name}'),
                          preview: _ThemePreview(
                            mode == AppThemeMode.dark
                                ? AppColors.dark
                                : AppColors.light,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: context.tr('setup_continue'),
                onPressed: () async {
                  await cubit.keepThemeShown(shown);
                  if (context.mounted) onContinue();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
    child: Text(
      text,
      style: AppTextStyles.label.copyWith(color: context.colors.textMuted),
    ),
  );
}

/// One choice: a preview above its name, outlined when chosen.
class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.selected,
    required this.onTap,
    required this.label,
    required this.preview,
  });

  final bool selected;
  final VoidCallback onTap;
  final String label;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? c.primary : c.border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
            child: Column(
              children: [
                SizedBox(height: 64, child: Center(child: preview)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        key: ValueKey(selected),
                        size: 18,
                        color: selected ? c.primary : c.borderStrong,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label.copyWith(
                          color: selected ? c.primary : c.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tiny screen in the colors of one look.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview(this.palette);

  final AppColors palette;

  @override
  Widget build(BuildContext context) {
    Widget line(double width, Color color) => Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return Container(
      width: 88,
      height: 64,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          line(40, palette.text),
          line(60, palette.textMuted),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: line(28, palette.primary),
          ),
        ],
      ),
    );
  }
}
