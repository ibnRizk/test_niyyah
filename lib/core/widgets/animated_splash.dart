import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'star_rosette.dart';

/// Plays the logo animation over [child], then fades away.
///
/// It sits above the router rather than being a route, so a launch from a
/// notification or the home widget opens its screen underneath meanwhile.
/// The logo starts where the native splash left it (`splash.png`), so the
/// hand-over has no jump.
class AnimatedSplash extends StatefulWidget {
  const AnimatedSplash({super.key, required this.child});

  static const logo = AssetImage('assets/branding/logo_mark.png');

  /// Logo width on the native splash: 932 of 1152 px drawn at 288 dp.
  static const logoSize = 233.0;

  final Widget child;

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2600),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(() => _done = true);
      });

  bool _done = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.duration = const Duration(milliseconds: 700);
    }
    precacheImage(AnimatedSplash.logo, context).whenComplete(() {
      FlutterNativeSplash.remove();
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (!_done) Positioned.fill(child: _SplashView(animation: _controller)),
    ],
  );
}

class _SplashView extends StatelessWidget {
  const _SplashView({required this.animation});
  final Animation<double> animation;

  static double _span(
    double t,
    double from,
    double to, [
    Curve curve = Curves.easeOutCubic,
  ]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final tagline = context.tr('splash_tagline');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = animation.value;
            final exit = _span(t, 0.84, 1, Curves.easeInCubic);
            final rosette = _span(t, 0, 0.4);
            final dots = _span(t, 0.08, 0.62, Curves.easeInOut);
            final shine = _span(t, 0.3, 0.72, Curves.easeInOut);
            final text = _span(t, 0.42, 0.72);
            final logoScale = 1 + 0.05 * _span(t, 0, 0.6) + 0.12 * exit;

            return Opacity(
              opacity: 1 - exit,
              child: ColoredBox(
                color: BrandColors.night,
                // The logo stays exactly centred, as on the native splash.
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: AnimatedSplash.logoSize,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            left: -90,
                            right: -90,
                            top: -90,
                            bottom: -90,
                            child: Opacity(
                              opacity: 0.55 * rosette,
                              child: StarRosette(
                                size: AnimatedSplash.logoSize + 180,
                                color: BrandColors.line,
                                dotColor: BrandColors.gold.withValues(
                                  alpha: 0.7,
                                ),
                                rotation: t * math.pi / 8,
                                dots: dots,
                              ),
                            ),
                          ),
                          // Soft gold glow that breathes in.
                          Container(
                            width: AnimatedSplash.logoSize * 0.9,
                            height: AnimatedSplash.logoSize * 0.9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: BrandColors.gold.withValues(
                                    alpha: 0.16 * math.sin(math.pi * shine),
                                  ),
                                  blurRadius: 60,
                                  spreadRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          Transform.scale(
                            scale: logoScale,
                            child: _Shine(
                              progress: shine,
                              child: const Image(
                                image: AnimatedSplash.logo,
                                width: AnimatedSplash.logoSize,
                                height: AnimatedSplash.logoSize,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: text,
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          AnimatedSplash.logoSize / 2 + 48 + 12 * (1 - text),
                        ),
                        child: Text(
                          tagline,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.label.copyWith(
                            color: BrandColors.gold,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A diagonal light band that sweeps across [child] once.
class _Shine extends StatelessWidget {
  const _Shine({required this.progress, required this.child});
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0 || progress >= 1) return child;
    final x = -1.0 + 3.0 * progress;
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment(x - 1, -1),
        end: Alignment(x, 1),
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: 0.22),
          Colors.transparent,
        ],
        stops: const [0.35, 0.5, 0.65],
      ).createShader(rect),
      child: child,
    );
  }
}
