import 'package:niyyah/core/error/exceptions.dart';
import 'package:niyyah/core/network/api_client.dart';

/// An [ApiClient] that answers from maps instead of the network.
class FakeApi implements ApiClient {
  /// Answers to `getIfChanged`, by path. A thrown [AppException] is thrown.
  final answers = <String, Object Function(String? etag)>{};

  /// The `If-None-Match` sent, by path.
  final sentEtags = <String, String?>{};

  /// Every POST: (path, body).
  final posts = <(String, Object?)>[];

  /// Makes every POST fail like a lost connection.
  bool offline = false;

  @override
  Future<ConditionalResponse> getIfChanged(String path, {String? etag}) async {
    sentEtags[path] = etag;
    final answer = answers[path];
    if (answer == null || offline) throw const NetworkException('offline');
    final result = answer(etag);
    if (result is AppException) throw result;
    return result as ConditionalResponse;
  }

  @override
  Future<dynamic> post(String path, {Object? body}) async {
    if (offline) throw const NetworkException('offline');
    posts.add((path, body));
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
