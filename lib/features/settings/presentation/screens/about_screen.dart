import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/geometric_pattern.dart';
import '../../../sync/presentation/app_gate_cubit.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
        title: Text(context.tr('about_app')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.heroBackground,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -50,
                  top: -40,
                  child: GeometricPattern(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('app_name'),
                        style: AppTextStyles.display.copyWith(
                          color: c.heroText,
                          fontSize: 34,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('quote_about'),
                        textDirection: TextDirection.rtl,
                        style: AppTextStyles.quote.copyWith(
                          color: c.heroText,
                          fontSize: 19,
                        ),
                      ),
                      Text(
                        context.tr('source_agreed'),
                        style: AppTextStyles.caption.copyWith(
                          color: c.heroMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Paragraph(
            title: context.tr('about_idea_title'),
            body: context.tr('about_idea_body'),
          ),
          _Paragraph(
            title: context.tr('about_how_title'),
            body: context.tr('about_how_body'),
          ),
          _Paragraph(
            title: context.tr('about_sources_title'),
            body: context.tr('about_sources_body'),
          ),
          _Paragraph(
            title: context.tr('about_privacy_title'),
            body: context.tr('about_privacy_body'),
          ),
          const _DeviceId(),
        ],
      ),
    );
  }
}

/// This install's id, to send a test notification to this phone from the
/// dashboard. Long-press copies it.
class _DeviceId extends StatefulWidget {
  const _DeviceId();

  @override
  State<_DeviceId> createState() => _DeviceIdState();
}

class _DeviceIdState extends State<_DeviceId> {
  String? _id;

  @override
  void initState() {
    super.initState();
    context.read<AppGateCubit>().deviceId().then((id) {
      if (mounted) setState(() => _id = id);
    });
  }

  Future<void> _copy() async {
    final id = _id;
    if (id == null) return;
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr('device_id_copied'))));
  }

  @override
  Widget build(BuildContext context) {
    final id = _id;
    if (id == null) return const SizedBox.shrink();
    final c = context.colors;
    return GestureDetector(
      onLongPress: _copy,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('device_id'),
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
            SelectableText(
              id,
              textDirection: TextDirection.ltr,
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.headline.copyWith(color: c.text)),
          const SizedBox(height: 4),
          Text(body, style: AppTextStyles.body.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}
