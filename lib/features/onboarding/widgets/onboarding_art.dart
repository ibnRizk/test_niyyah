import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/widgets/animated_splash.dart';
import '../../../core/widgets/star_rosette.dart';
import '../../intentions/presentation/widgets/category_visuals.dart';

/// Size of every onboarding illustration.
const _box = 300.0;
const _medallion = 210.0;

/// Distance of the orbiting icons' centres from the edge, so none is cut.
const _inset = 24.0;

/// Dark green disc with the logo's line art; the base of each illustration.
class _Medallion extends StatelessWidget {
  const _Medallion({this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: _medallion,
    height: _medallion,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        colors: [Color(0xFF0E3A2D), BrandColors.night],
      ),
      boxShadow: [
        BoxShadow(
          color: BrandColors.night.withValues(alpha: 0.25),
          blurRadius: 30,
          offset: const Offset(0, 14),
        ),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        StarRosette(
          size: _medallion - 16,
          color: BrandColors.line,
          dotColor: BrandColors.gold.withValues(alpha: 0.55),
        ),
        ?child,
      ],
    ),
  );
}

/// Slide 1: every action can be worship — the actions circle the intention.
class OrbitArt extends StatefulWidget {
  const OrbitArt({super.key});

  @override
  State<OrbitArt> createState() => _OrbitArtState();
}

class _OrbitArtState extends State<OrbitArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  static const _actions = [
    ('food', 'amber'),
    ('work', 'emerald'),
    ('book', 'violet'),
    ('moon', 'blue'),
    ('home', 'olive'),
    ('road', 'teal'),
    ('hand', 'rose'),
    ('mosque', 'indigo'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: _box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The orbit path.
          Container(
            width: _box - 2 * _inset,
            height: _box - 2 * _inset,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.borderStrong),
            ),
          ),
          const _Medallion(
            child: ClipOval(
              child: Image(image: AnimatedSplash.logo, width: 150, height: 150),
            ),
          ),
          AnimatedBuilder(
            animation: _spin,
            builder: (context, _) => Stack(
              children: [
                for (var i = 0; i < _actions.length; i++)
                  _orbiting(context, i, _spin.value * 2 * math.pi),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _orbiting(BuildContext context, int i, double turn) {
    final c = context.colors;
    final (icon, tone) = _actions[i];
    final t = context.tone(tone);
    final a = turn + i * 2 * math.pi / _actions.length - math.pi / 2;
    const r = _box / 2 - _inset;
    const s = 40.0;
    return Positioned(
      left: _box / 2 + math.cos(a) * r - s / 2,
      top: _box / 2 + math.sin(a) * r - s / 2,
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          border: Border.all(color: t.background, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(categoryIcon(icon), size: 20, color: t.foreground),
      ),
    );
  }
}

/// Slide 2: many intentions in one action — a card whose rows tick in turn.
class IntentionsArt extends StatelessWidget {
  const IntentionsArt({super.key, required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final food = context.tone('amber');
    return SizedBox.square(
      dimension: _box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(top: 0, child: _Medallion()),
          Positioned(
            bottom: 18,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(active),
              tween: Tween(begin: 0, end: active ? 1 : 0),
              duration: const Duration(milliseconds: 1600),
              builder: (context, t, _) => Container(
                width: 236,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: c.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: food.background,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            categoryIcon('food'),
                            size: 18,
                            color: food.foreground,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _Bar(width: 84, height: 10, color: c.text),
                      ],
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < 3; i++)
                      _CheckRow(
                        // Each row ticks a moment after the one before.
                        checked: t > 0.25 + i * 0.22,
                        width: [132.0, 104.0, 148.0][i],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.checked, required this.width});
  final bool checked;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: checked ? c.primary : Colors.transparent,
              border: Border.all(
                color: checked ? c.primary : c.borderStrong,
                width: 1.6,
              ),
            ),
            child: AnimatedScale(
              scale: checked ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: Icon(Icons.check_rounded, size: 14, color: c.onPrimary),
            ),
          ),
          const SizedBox(width: 10),
          _Bar(
            width: width,
            height: 8,
            color: checked ? c.textMuted : c.borderStrong,
          ),
        ],
      ),
    );
  }
}

/// Slide 3: a reminder at the right moment — a clock and a notification.
class ReminderArt extends StatelessWidget {
  const ReminderArt({super.key, required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: _box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            top: 6,
            child: _Medallion(
              child: SizedBox.square(
                dimension: 120,
                child: CustomPaint(painter: _ClockPainter()),
              ),
            ),
          ),
          Positioned(
            top: 18,
            right: 52,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: BrandColors.gold,
                shape: BoxShape.circle,
                border: Border.all(color: c.background, width: 4),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: BrandColors.night,
                size: 22,
              ),
            ),
          ),
          Positioned(
            bottom: 22,
            child: AnimatedSlide(
              offset: active ? Offset.zero : const Offset(0, 0.6),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: active ? 1 : 0,
                duration: const Duration(milliseconds: 400),
                child: Container(
                  width: 250,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: const Image(
                          image: AnimatedSplash.logo,
                          width: 38,
                          height: 38,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Bar(width: 90, height: 9, color: c.text),
                            const SizedBox(height: 7),
                            _Bar(width: 140, height: 7, color: c.borderStrong),
                          ],
                        ),
                      ),
                      _Bar(width: 22, height: 7, color: c.borderStrong),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final tick = Paint()
      ..color = BrandColors.gold
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final dir = Offset(math.sin(a), -math.cos(a));
      tick.strokeWidth = i % 3 == 0 ? 3 : 1.6;
      canvas.drawLine(
        c + dir * (r * (i % 3 == 0 ? 0.74 : 0.82)),
        c + dir * r * 0.94,
        tick,
      );
    }
    // 8:30, the morning before work.
    void hand(double turns, double length, double width) {
      final a = turns * 2 * math.pi;
      canvas.drawLine(
        c,
        c + Offset(math.sin(a), -math.cos(a)) * r * length,
        Paint()
          ..color = BrandColors.gold
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    hand(8.5 / 12, 0.45, 4);
    hand(0.5, 0.66, 2.6);
    canvas.drawCircle(c, 5, Paint()..color = BrandColors.gold);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => false;
}

/// A rounded line that stands in for text.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height, required this.color});
  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(height),
    ),
  );
}
