import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/home_widget_service.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/segmented_control.dart';
import '../../../sync/presentation/app_gate_cubit.dart';
import '../../domain/settings_repository.dart';
import '../cubit/app_settings_cubit.dart';
import '../widgets/home_widget_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final features = context.select(
      (AppGateCubit g) => g.state.config.features,
    );
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: Center(
            child: CircleIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: context.tr('back'),
              onPressed: () => context.pop(),
            ),
          ),
        ),
        leadingWidth: 68,
        title: Text(context.tr('settings')),
      ),
      body: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            _SectionTitle(context.tr('appearance')),
            _Group(
              children: [
                _Field(
                  icon: Icons.contrast_rounded,
                  label: context.tr('theme'),
                  child: SegmentedControl<AppThemeMode>(
                    selected: settings.themeMode,
                    onChanged: context.read<AppSettingsCubit>().setThemeMode,
                    options: {
                      AppThemeMode.system: context.tr('theme_system'),
                      AppThemeMode.light: context.tr('theme_light'),
                      AppThemeMode.dark: context.tr('theme_dark'),
                    },
                  ),
                ),
                _Field(
                  icon: Icons.translate_rounded,
                  label: context.tr('language'),
                  child: SegmentedControl<String>(
                    selected: settings.locale.languageCode,
                    onChanged: context.read<AppSettingsCubit>().setLanguage,
                    options: const {'ar': 'العربية', 'en': 'English'},
                  ),
                ),
              ],
            ),
            if (sl<HomeWidgetService>().isSupported && features.homeWidget) ...[
              _SectionTitle(context.tr('home_widget')),
              const HomeWidgetCard.intention(),
              if (features.salawat) ...[
                const SizedBox(height: 12),
                const HomeWidgetCard.salawat(),
              ],
            ],
            _SectionTitle(context.tr('more')),
            _Group(
              children: [
                _Row(
                  icon: Icons.info_outline_rounded,
                  title: context.tr('about_app'),
                  onTap: () => context.push(AppRoutes.about),
                ),
                _Row(
                  icon: Icons.ios_share_rounded,
                  title: context.tr('share_app'),
                  onTap: () => SharePlus.instance.share(
                    ShareParams(text: context.tr('share_app_text')),
                  ),
                ),
                _Row(
                  icon: Icons.mail_outline_rounded,
                  title: context.tr('contact_us'),
                  onTap: () => launchUrl(
                    Uri(
                      scheme: 'mailto',
                      path: context
                          .read<AppGateCubit>()
                          .state
                          .config
                          .supportEmail,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snap) => Text(
                snap.hasData
                    ? '${context.tr('app_name')} · ${context.tr('version')} '
                          '${snap.data!.version}'
                    : '',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 4, 10),
    child: Text(
      text,
      style: AppTextStyles.label.copyWith(
        color: context.colors.textMuted,
        fontSize: 13,
      ),
    ),
  );
}

/// A card that stacks its children with hairlines between them.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: 16, endIndent: 16, color: c.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: c.primary, size: 19),
    );
  }
}

/// A labelled control (e.g. the theme switch) inside a group.
class _Field extends StatelessWidget {
  const _Field({required this.icon, required this.label, required this.child});
  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _IconBox(icon),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.label.copyWith(color: context.colors.text),
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _IconBox(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.label.copyWith(color: c.text),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textMuted, size: 22),
          ],
        ),
      ),
    );
  }
}
