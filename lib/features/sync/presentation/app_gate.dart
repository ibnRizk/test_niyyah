import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/app_config.dart';
import 'app_gate_cubit.dart';

/// Shows maintenance or a required update instead of the app, and offers an
/// optional update on top of it, as the dashboard says.
class AppGate extends StatelessWidget {
  const AppGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppGateCubit, AppGateState>(
      buildWhen: (a, b) =>
          a.blocked != b.blocked ||
          a.offerUpdate != b.offerUpdate ||
          a.config != b.config,
      builder: (context, state) {
        final config = state.config;
        if (config.maintenance) {
          return _Blocked(
            icon: Icons.construction_rounded,
            title: context.tr('maintenance_title'),
            body:
                config.maintenanceMessage?.of(context.lang) ??
                context.tr('maintenance_body'),
          );
        }
        if (state.update case UpdateRequired(:final storeUrl)) {
          return _Blocked(
            icon: Icons.system_update_rounded,
            title: context.tr('update_required_title'),
            body:
                config.updateMessage?.of(context.lang) ??
                context.tr('update_required_body'),
            actionLabel: storeUrl == null ? null : context.tr('update_now'),
            onAction: storeUrl == null ? null : () => _openStore(storeUrl),
          );
        }
        return Stack(
          children: [
            child,
            if (state.offerUpdate)
              if (state.update case UpdateAvailable(:final storeUrl))
                _UpdateBanner(
                  body:
                      config.updateMessage?.of(context.lang) ??
                      context.tr('update_available_body'),
                  onUpdate: storeUrl == null
                      ? null
                      : () => _openStore(storeUrl),
                ),
          ],
        );
      },
    );
  }
}

Future<void> _openStore(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.background,
    child: SafeArea(
      child: MessageView(
        icon: icon,
        title: title,
        body: body,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    ),
  );
}

/// A dismissible card at the bottom: a newer version is out.
class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({required this.body, required this.onUpdate});

  final String body;
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 96),
          child: Material(
            color: c.surface,
            elevation: 6,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.tr('update_available_title'),
                    style: AppTextStyles.label.copyWith(color: c.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: AppTextStyles.caption.copyWith(color: c.textMuted),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () =>
                            context.read<AppGateCubit>().skipUpdate(),
                        child: Text(context.tr('update_later')),
                      ),
                      if (onUpdate != null)
                        TextButton(
                          onPressed: onUpdate,
                          child: Text(context.tr('update_now')),
                        ),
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
