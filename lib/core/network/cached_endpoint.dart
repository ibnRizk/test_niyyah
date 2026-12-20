import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../error/exceptions.dart';
import '../utils/log.dart';
import 'api_client.dart';

/// One read-only API resource kept on the phone: the last good body and its
/// `ETag`, so the app works offline and downloads only what changed.
class CachedEndpoint {
  CachedEndpoint(
    this._api,
    this._prefs, {
    required this.path,
    required String name,
  }) : _bodyKey = 'remote_${name}_body',
       _etagKey = 'remote_${name}_etag';

  final ApiClient _api;
  final SharedPreferences _prefs;
  final String path;
  final String _bodyKey;
  final String _etagKey;

  Map<String, dynamic>? _memo;
  bool _read = false;

  /// The last body the server sent and [refresh] accepted, or `null`.
  Map<String, dynamic>? get cached {
    if (_read) return _memo;
    _read = true;
    final raw = _prefs.getString(_bodyKey);
    if (raw == null) return null;
    try {
      return _memo = jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      Log.w('Cached $path is unreadable, using the bundled data: $e');
      return null;
    }
  }

  /// Asks the server for a newer body. Returns `true` when one was stored,
  /// `false` when the cached one is current. A body [accept] rejects is not
  /// stored. Throws an [AppException] when the server can't be reached.
  Future<bool> refresh({
    bool Function(Map<String, dynamic> body)? accept,
  }) async {
    // Without a body to keep, a 304 would leave the app with nothing.
    final etag = cached == null ? null : _prefs.getString(_etagKey);
    final response = await _api.getIfChanged(path, etag: etag);
    switch (response) {
      case NotModified():
        return false;
      case Modified(:final data, etag: final newEtag):
        if (data is! Map<String, dynamic>) {
          throw ServerException('Unexpected body from $path');
        }
        if (accept != null && !accept(data)) {
          throw ServerException('Rejected body from $path');
        }
        final saved = await _prefs.setString(_bodyKey, jsonEncode(data));
        if (!saved) throw CacheException('$path not saved');
        if (newEtag == null) {
          await _prefs.remove(_etagKey);
        } else {
          await _prefs.setString(_etagKey, newEtag);
        }
        _memo = data;
        _read = true;
        return true;
    }
  }
}
