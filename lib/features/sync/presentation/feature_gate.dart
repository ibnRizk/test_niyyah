import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_config.dart';
import 'app_gate_cubit.dart';

/// Shows [child] only while the dashboard keeps [feature] on.
class FeatureGate extends StatelessWidget {
  const FeatureGate({
    super.key,
    required this.feature,
    required this.child,
    this.otherwise = const SizedBox.shrink(),
  });

  final bool Function(AppFeatures features) feature;
  final Widget child;

  /// Shown instead of [child] while [feature] is off.
  final Widget otherwise;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AppGateCubit, AppGateState, bool>(
        selector: (s) => feature(s.config.features),
        builder: (_, on) => on ? child : otherwise,
      );
}
