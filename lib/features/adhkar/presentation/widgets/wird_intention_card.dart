import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../intentions/domain/entities/intention.dart';
import '../cubit/wird_intention_cubit.dart';
import '../wird_style.dart';

/// Calls up the intentions that go with the wird before it; shrinks to a line once done.
class WirdIntentionCard extends StatelessWidget {
  const WirdIntentionCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WirdIntentionCubit, WirdIntentionState>(
      listenWhen: (prev, next) =>
          next is WirdIntentionReady &&
          (next.saveFailed ||
              (next.intended && prev is WirdIntentionReady && !prev.intended)),
      listener: (context, state) {
        final s = state as WirdIntentionReady;
        if (s.saveFailed) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.tr('save_failed'))));
        } else {
          HapticFeedback.mediumImpact();
        }
      },
      builder: (context, state) => AnimatedSize(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: switch (state) {
          WirdIntentionHidden() => const SizedBox(width: double.infinity),
          WirdIntentionReady(intended: true) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _Intended(count: state.selected.length),
          ),
          WirdIntentionReady() => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _Picker(state: state),
          ),
        },
      ),
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({required this.state});
  final WirdIntentionReady state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone('gold');
    final cubit = context.read<WirdIntentionCubit>();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: 20,
                  color: tone.foreground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('wird_intention_title'),
                      style: AppTextStyles.title.copyWith(color: c.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(cubit.period.intentionBodyKey),
                      style: AppTextStyles.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in state.intentions)
                _IntentionChip(
                  intention: i,
                  selected: state.isSelected(i),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    cubit.toggle(i.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: context.tr('intend'),
            icon: Icons.check_rounded,
            height: 48,
            loading: state.saving,
            onPressed: state.selected.isEmpty ? null : cubit.intend,
          ),
        ],
      ),
    );
  }
}

class _IntentionChip extends StatelessWidget {
  const _IntentionChip({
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
    final tone = context.tone('gold');
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tone.background : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? tone.foreground : c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsetsDirectional.fromSTEB(
              selected ? 10 : 14,
              8,
              14,
              8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: tone.foreground),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    intention.title.of(context.lang),
                    style: AppTextStyles.label.copyWith(
                      color: selected ? tone.foreground : c.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Intended extends StatelessWidget {
  const _Intended({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = context.tone('gold');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, size: 20, color: tone.foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.tr('wird_intended', {
                'n': context.tr('n_intentions', {'n': count}),
              }),
              style: AppTextStyles.label.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
