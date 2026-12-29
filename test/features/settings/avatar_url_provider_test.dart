import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:investy/core/network/dio_client.dart';
import 'package:investy/features/settings/presentation/providers/avatar_upload_provider.dart';

/// B174: profile photos stopped being public, so the app no longer holds a
/// durable link — it asks the backend for a signed URL that expires.
///
/// These tests pin the three answers that decide what a user sees: a signed URL,
/// "no uploaded photo" (204 → the Google avatar, decision D3), and a failure,
/// which must surface instead of silently showing the wrong face.

const _uid = 'firebase-uid-1';
const _googlePhoto = 'https://lh3.googleusercontent.com/a/google-photo.jpg';
const _signed =
    'https://bucket.s3.us-east-1.amazonaws.com/avatars/u/p.jpg?X-Amz-Signature=abc';

/// A Dio whose adapter answers one canned response, so the provider is exercised
/// end to end (status handling included) without a network.
class _CannedAdapter implements HttpClientAdapter {
  _CannedAdapter(this.statusCode, this.body, {this.throwIt = false});
  final int statusCode;
  final Map<String, dynamic>? body;
  final bool throwIt;
  String? requestedPath;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? _, Future<void>? __) async {
    requestedPath = options.path;
    if (throwIt) {
      throw DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 500),
        type: DioExceptionType.badResponse,
      );
    }
    return ResponseBody.fromString(
      body == null ? '' : '{"url":"${body!['url']}","expiresAt":"2026-12-29T18:00:00Z"}',
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container({
  required _CannedAdapter adapter,
  String? uid = _uid,
  String? googlePhoto = _googlePhoto,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  final container = ProviderContainer(overrides: [
    dioProvider.overrideWithValue(dio),
    currentUserIdProvider.overrideWithValue(uid),
    firebasePhotoUrlProvider.overrideWithValue(googlePhoto),
  ]);
  addTearDown(container.dispose);
  return container;
}

/// Keeps a listener on the provider for the duration of the test.
///
/// This is not test scaffolding: it *is* the production shape. The avatar is
/// watched by the dashboard header and the settings screen for as long as they
/// are mounted. Without a listener the provider is autoDispose, so it is thrown
/// away the moment a one-shot read resolves and the next read starts loading
/// again — the test would then measure disposal, not behaviour.
void keepAlive(ProviderContainer container, ProviderListenable<Object?> p) {
  final sub = container.listen(p, (_, __) {});
  addTearDown(sub.close);
}

void main() {
  group('avatarUrlProvider', () {
    test('200 returns the signed URL the backend produced', () async {
      final adapter = _CannedAdapter(200, {'url': _signed});
      final container = _container(adapter: adapter);

      final url = await container.read(avatarUrlProvider.future);

      expect(url, _signed);
      expect(adapter.requestedPath, '/api/v1/users/$_uid/avatar');
    });

    test('204 means no uploaded photo, so the Google photo is used (D3)', () async {
      final container = _container(adapter: _CannedAdapter(204, null));

      final url = await container.read(avatarUrlProvider.future);

      expect(url, _googlePhoto);
    });

    test('204 with no Google photo either yields null, not a placeholder', () async {
      final container =
          _container(adapter: _CannedAdapter(204, null), googlePhoto: null);

      expect(await container.read(avatarUrlProvider.future), isNull);
    });

    test('a backend failure surfaces as an error instead of a wrong face', () async {
      final container =
          _container(adapter: _CannedAdapter(500, null, throwIt: true));

      await expectLater(
        container.read(avatarUrlProvider.future),
        throwsA(isA<DioException>()),
      );
    });

    test('signed out: no request is made at all', () async {
      final adapter = _CannedAdapter(200, {'url': _signed});
      final container = _container(adapter: adapter, uid: null);

      expect(await container.read(avatarUrlProvider.future), isNull);
      expect(adapter.requestedPath, isNull);
    });
  });

  group('displayAvatarUrlProvider', () {
    test('shows the Google photo while the signed URL is still loading', () {
      // Nothing has resolved yet: the header must not flash an initial.
      final container = _container(adapter: _CannedAdapter(200, {'url': _signed}));

      expect(container.read(displayAvatarUrlProvider), _googlePhoto);
    });

    test('switches to the signed URL once it arrives', () async {
      final container = _container(adapter: _CannedAdapter(200, {'url': _signed}));
      keepAlive(container, displayAvatarUrlProvider);

      await container.read(avatarUrlProvider.future);

      expect(container.read(displayAvatarUrlProvider), _signed);
    });

    test('falls back to the Google photo when the read fails', () async {
      final container =
          _container(adapter: _CannedAdapter(500, null, throwIt: true));
      keepAlive(container, displayAvatarUrlProvider);

      await container.read(avatarUrlProvider.future).catchError((_) => null);

      expect(container.read(displayAvatarUrlProvider), _googlePhoto);
    });
  });
}
