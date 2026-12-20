import 'package:flutter_bloc/flutter_bloc.dart';

import 'log.dart';

/// Logs cubit errors in debug builds.
class AppBlocObserver extends BlocObserver {
  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    Log.e('${bloc.runtimeType} failed', error, stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
