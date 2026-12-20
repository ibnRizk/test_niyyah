import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/widgets/app_buttons.dart';
import '../adhkar/domain/adhkar.dart';
import '../settings/presentation/cubit/app_settings_cubit.dart';
import 'widgets/first_launch_setup.dart';
import 'widgets/onboarding_art.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  /// Language and look come first, before the slides.
  bool _setUp = false;

  static const _slides = [
    ('onboarding_title_1', 'onboarding_body_1'),
    ('onboarding_title_2', 'onboarding_body_2'),
    ('onboarding_title_3', 'onboarding_body_3'),
  ];

  Widget _art(int i) => switch (i) {
    0 => const OrbitArt(),
    1 => IntentionsArt(active: _index == 1),
    _ => ReminderArt(active: _index == 2),
  };

  bool get _last => _index == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<AppSettingsCubit>().completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.home);
    unawaited(sl<AdhkarRepository>().requestPermissionOnce());
  }

  void _next() => _last
      ? _finish()
      : _pages.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!_setUp) {
      return Scaffold(
        body: FirstLaunchSetup(onContinue: () => setState(() => _setUp = true)),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: TextButton(
                  onPressed: _last ? null : _finish,
                  child: Text(
                    _last ? '' : context.tr('skip'),
                    style: AppTextStyles.label.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final (title, body) = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(child: _art(i)),
                        const SizedBox(height: 28),
                        Text(
                          context.tr(title),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.display.copyWith(color: c.text),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(body),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: c.textMuted,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      width: i == _index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? c.primary : c.borderStrong,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const Spacer(),
                  PrimaryButton(
                    label: context.tr(_last ? 'get_started' : 'next'),
                    onPressed: _next,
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
