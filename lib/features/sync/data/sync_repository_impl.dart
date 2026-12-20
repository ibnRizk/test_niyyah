import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/api_result.dart';
import '../../../core/network/cached_endpoint.dart';
import '../../../core/utils/log.dart';
import '../../adhkar/data/adhkar_data_sources.dart';
import '../../intentions/data/datasources/intentions_local_data_source.dart';
import '../domain/app_config.dart';
import '../domain/sync_repository.dart';
import 'app_config_json.dart';

/// Interface texts from `GET /strings`, per language.
class RemoteStrings {
  RemoteStrings(this.endpoint);

  final CachedEndpoint endpoint;

  Map<String, String> forLanguage(String languageCode) {
    final texts = endpoint.cached?[languageCode];
    if (texts is! Map<String, dynamic>) return const {};
    return {
      for (final MapEntry(:key, :value) in texts.entries)
        if (value is String) key: value,
    };
  }

  /// A body is usable when it holds texts per language.
  static bool accepts(Map<String, dynamic> body) =>
      body.values.every((v) => v is Map<String, dynamic>) &&
      body['ar'] is Map<String, dynamic>;
}

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl({
    required CachedEndpoint config,
    required CachedEndpoint content,
    required RemoteStrings strings,
    required IntentionsAssetDataSource intentions,
    required AdhkarAssetDataSource adhkar,
    required SharedPreferences prefs,
  }) : _configEndpoint = config,
       _content = content,
       _strings = strings,
       _intentions = intentions,
       _adhkar = adhkar,
       _prefs = prefs;

  final CachedEndpoint _configEndpoint;
  final CachedEndpoint _content;
  final RemoteStrings _strings;
  final IntentionsAssetDataSource _intentions;
  final AdhkarAssetDataSource _adhkar;
  final SharedPreferences _prefs;

  final _configChanges = StreamController<AppConfig>.broadcast();
  final _contentChanges = StreamController<void>.broadcast();
  AppConfig? _config;
  int _stringsRevision = 0;

  static const _skippedKey = 'update_skipped_version';

  @override
  AppConfig get config => _config ??= _parseCached();

  @override
  Stream<AppConfig> get configChanges => _configChanges.stream;

  @override
  Stream<void> get contentChanges => _contentChanges.stream;

  @override
  int get stringsRevision => _stringsRevision;

  @override
  Map<String, String> textsFor(String languageCode) =>
      _strings.forLanguage(languageCode);

  @override
  Future<ApiResult<bool>> refresh() => guard(() async {
    // Each part on its own: one failing must not hold back the others.
    final results = await Future.wait([
      _attempt(_refreshConfig),
      _attempt(_refreshContent),
      _attempt(_refreshStrings),
    ]);
    final errors = results.whereType<Exception>();
    if (errors.length == results.length) throw errors.first;
    return results.any((r) => r == true);
  });

  @override
  AppVersion? get skippedVersion =>
      AppVersion.tryParse(_prefs.getString(_skippedKey));

  @override
  Future<void> skipVersion(AppVersion version) =>
      _prefs.setString(_skippedKey, version.toString());

  /// `true`/`false` for changed or not, or the exception it threw.
  Future<Object> _attempt(Future<bool> Function() part) async {
    try {
      return await part();
    } on Exception catch (e) {
      return e;
    }
  }

  Future<bool> _refreshConfig() async {
    if (!await _configEndpoint.refresh()) return false;
    final next = _parseCached();
    if (next == _config) return false;
    _config = next;
    _configChanges.add(next);
    return true;
  }

  Future<bool> _refreshContent() async {
    final changed = await _content.refresh(accept: _contentIsUsable);
    if (!changed) return false;
    _intentions.reset();
    _adhkar.reset();
    _contentChanges.add(null);
    return true;
  }

  Future<bool> _refreshStrings() async {
    final changed = await _strings.endpoint.refresh(
      accept: RemoteStrings.accepts,
    );
    if (changed) _stringsRevision++;
    return changed;
  }

  AppConfig _parseCached() {
    final body = _configEndpoint.cached;
    if (body == null) return AppConfig.defaults;
    try {
      return AppConfigJson.parse(body);
    } catch (e) {
      Log.w('Cached config unreadable, using the defaults: $e');
      return AppConfig.defaults;
    }
  }

  /// Content is kept only if the app can read all of it.
  static bool _contentIsUsable(Map<String, dynamic> body) {
    try {
      final categories = IntentionsAssetDataSource.parseContent(body);
      AdhkarAssetDataSource.parseContent(body);
      return categories.isNotEmpty;
    } catch (e) {
      Log.w('Server content rejected: $e');
      return false;
    }
  }
}
