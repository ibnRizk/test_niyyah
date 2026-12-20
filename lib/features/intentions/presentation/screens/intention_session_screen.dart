import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/geometric_pattern.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../sync/presentation/app_gate_cubit.dart';
import '../../../adhkar/domain/adhkar.dart';
import '../../../adhkar/presentation/widgets/wird_buttons.dart';
import '../../domain/entities/intention.dart';
import '../cubit/intention_session_cubit.dart';
import '../widgets/evidence_text.dart';

class IntentionSessionScreen extends StatelessWidget {
  const IntentionSessionScreen({
    super.key,
    required this.categoryId,
    this.highlightId,
  });

  final String categoryId;
  final String? highlightId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        sl<IntentionSessionCubit>(param1: categoryId)
          ..load(highlightId: highlightId),
    child: const _SessionView(),
  );
}

class _SessionView extends StatelessWidget {
  const _SessionView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<IntentionSessionCubit, SessionState>(
      listenWhen: (_, s) => s is SessionSelecting && s.saveFailed,
      listener: (context, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('save_failed')))),
      builder: (context, state) => switch (state) {
        SessionLoading() => const Scaffold(body: LoadingView()),
        SessionError() => Scaffold(
          appBar: AppBar(),
          body: ErrorView(
            onRetry: () => context.read<IntentionSessionCubit>().load(),
          ),
        ),
        SessionSelecting() => _Selecting(state: state),
        SessionDone() => _Done(state: state),
      },
    );
  }
}

class _Selecting extends StatelessWidget {
  const _Selecting({required this.state});
  final SessionSelecting state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lang = context.lang;
    final category = state.category;
    final cubit = context.read<IntentionSessionCubit>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: context.tr('back'),
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Text(
                      category.title.of(lang),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: c.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text(
                    category.moment.of(lang),
                    style: AppTextStyles.display.copyWith(color: c.text),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    category.intro.of(lang),
                    style: AppTextStyles.body.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: 16),
                  for (final (i, intention) in category.intentions.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FadeInUp(
                        duration: const Duration(milliseconds: 350),
                        delay: Duration(milliseconds: 40 * i),
                        child: _IntentionOption(
                          intention: intention,
                          selected: state.isSelected(intention),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            cubit.toggle(intention.id);
                          },
                        ),
                      ),
                    ),
                  if (AdhkarPeriod.forCategory(category.id) case final wirds
                      when wirds.isNotEmpty &&
                          context.select(
                            (AppGateCubit g) => g.state.config.features.adhkar,
                          )) ...[
                    const SizedBox(height: 16),
                    Text(
                      context.tr('wird_start'),
                      style: AppTextStyles.title.copyWith(color: c.text),
                    ),
                    const SizedBox(height: 10),
                    WirdButtons(periods: wirds),
                  ],
                ],
              ),
            ),
            _BottomBar(state: state),
          ],
        ),
      ),
    );
  }
}

class _IntentionOption extends StatelessWidget {
  const _IntentionOption({
    required this.intention,
    required this.selected,
    required this.onTap,
  });

  final Intention intention;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final evidence = intention.evidence;

    return Semantics(
      checked: selected,
      child: TapCard(
        onTap: onTap,
        color: selected ? c.surface : c.surfaceMuted,
        borderColor: selected ? c.primary : c.borderStrong,
        borderWidth: 1.5,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? c.primary : c.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: selected ? c.primary : c.borderStrong,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, size: 18, color: c.onPrimary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    intention.title.of(context.lang),
                    style: AppTextStyles.label.copyWith(color: c.text),
                  ),
                  if (evidence != null) ...[
                    const SizedBox(height: 2),
                    EvidenceText(evidence: evidence, fontSize: 15),
                  ] else
                    Text(
                      context.tr('my_intention'),
                      style: AppTextStyles.caption.copyWith(color: c.textMuted),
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state});
  final SessionSelecting state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = state.selected.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.numeral(count),
                  style: AppTextStyles.number.copyWith(color: c.primary),
                ),
                Text(
                  context.tr('intentions_in_one_action'),
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PrimaryButton(
              label: context.tr('intend'),
              icon: Icons.check_rounded,
              loading: state.saving,
              onPressed: count == 0
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      context.read<IntentionSessionCubit>().confirm();
                    },
            ),
          ),
        ],
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.state});
  final SessionDone state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = state.selected.length;

    return Scaffold(
      backgroundColor: c.heroBackground,
      body: Stack(
        children: [
          Align(
            alignment: const Alignment(0, -0.55),
            child: GeometricPattern(
              color: Colors.white.withValues(alpha: 0.07),
              size: 280,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ZoomIn(
                    duration: const Duration(milliseconds: 450),
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 48,
                        color: c.heroBackground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.tr('accepted_title'),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display.copyWith(color: c.heroText),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('accepted_body', {
                      'n': count,
                      'action': state.category.moment.of(context.lang),
                    }),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: c.heroMuted,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.tr('quote_accepted'),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: AppTextStyles.quote.copyWith(
                      color: c.heroText,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    context.tr('source_muslim'),
                    style: AppTextStyles.caption.copyWith(color: c.heroMuted),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PrimaryButton(
                        label: context.tr('back_home'),
                        height: 50,
                        background: Colors.white,
                        foreground: c.heroBackground,
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.home),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () =>
                              context.read<IntentionSessionCubit>().edit(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.heroText,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            textStyle: AppTextStyles.label,
                          ),
                          child: Text(context.tr('edit')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
