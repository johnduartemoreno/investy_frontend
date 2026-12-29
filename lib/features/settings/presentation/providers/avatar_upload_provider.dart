import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/dio_client.dart';

part 'avatar_upload_provider.g.dart';

// ---------------------------------------------------------------------------
// Current avatar URL.
//
// B174: profile photos are no longer public. The backend stores the S3 object
// key and signs a short-lived read URL on demand, so there is no durable link to
// keep around — the URL has to be asked for, and it expires.
//
// This also fixes the bug that made the feature half-useless: before B174 the
// uploaded photo lived only in memory, because no endpoint ever returned the
// stored photo_url. Closing the app brought back the Google avatar. Now the
// provider reads it from the backend, so the upload survives a restart.
//
// 204 means "no uploaded photo": the user falls back to their Google photo from
// Firebase, which is what they saw before (decision D3, 2026-12-29). That is a
// real value for that user, not a placeholder — any other status is an error and
// surfaces as AsyncError rather than being papered over.
// ---------------------------------------------------------------------------
/// The two places this feature touches Firebase, isolated so they can be
/// overridden in tests. FirebaseAuth.instance throws when Firebase was never
/// initialised, which is every unit test, and the avatar rules are exactly the
/// kind of thing that must be covered by one: a wrong fallback shows one user
/// another user's face.
@riverpod
String? currentUserId(Ref ref) => FirebaseAuth.instance.currentUser?.uid;

@riverpod
String? firebasePhotoUrl(Ref ref) => FirebaseAuth.instance.currentUser?.photoURL;

@riverpod
Future<String?> avatarUrl(Ref ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;

  final response = await ref.watch(dioProvider).get<Map<String, dynamic>>(
        '/api/v1/users/$uid/avatar',
      );

  if (response.statusCode == 204 || response.data == null) {
    return ref.watch(firebasePhotoUrlProvider);
  }
  return response.data!['url'] as String?;
}

/// What widgets actually render: the signed URL once it arrives, and the Google
/// photo from Firebase in the meantime.
///
/// Without this the header would flash an initial on every open, because the
/// signed URL now costs a round-trip where the Firebase photo was synchronous.
/// Keeping the fallback in one place also stops the two screens that show an
/// avatar from each growing their own copy of the rule (decision D3).
@riverpod
String? displayAvatarUrl(Ref ref) =>
    ref.watch(avatarUrlProvider).valueOrNull ??
    ref.watch(firebasePhotoUrlProvider);

// ---------------------------------------------------------------------------
// Upload state
// ---------------------------------------------------------------------------
enum AvatarUploadStatus { idle, loading, success, error }

class AvatarUploadState {
  const AvatarUploadState({
    this.status = AvatarUploadStatus.idle,
    this.errorMessage,
  });
  final AvatarUploadStatus status;
  final String? errorMessage;
}

@riverpod
class AvatarUpload extends _$AvatarUpload {
  @override
  AvatarUploadState build() => const AvatarUploadState();

  Future<void> upload(File imageFile) async {
    state = const AvatarUploadState(status: AvatarUploadStatus.loading);

    try {
      final uid = ref.read(currentUserIdProvider);
      if (uid == null) throw Exception('Not authenticated');

      final backendDio = ref.read(dioProvider);

      // 1. Ask the backend for a presigned PUT URL and the key it chose.
      //    The key is the server's to pick: the database CHECK only accepts a
      //    key under this user's own prefix (migration 000025).
      final urlResp =
          await backendDio.get('/api/v1/users/$uid/avatar/upload-url');
      final uploadUrl = urlResp.data['uploadUrl'] as String;
      final key = urlResp.data['key'] as String;

      // 2. PUT image bytes directly to S3 (no auth headers — presigned URL).
      final s3Dio = Dio();
      final bytes = await imageFile.readAsBytes();
      await s3Dio.put(
        uploadUrl,
        data: Stream.fromIterable(bytes.map((b) => [b])),
        options: Options(
          headers: {
            'Content-Type': 'image/jpeg',
            'Content-Length': bytes.length,
          },
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      // 3. Tell the backend which key to store. It verifies with HeadObject that
      //    the object is really there before writing the row.
      await backendDio.put(
        '/api/v1/users/$uid/avatar',
        data: {'key': key},
      );

      state = const AvatarUploadState(status: AvatarUploadStatus.success);

      // 4. Re-read the avatar so every screen picks up a freshly signed URL.
      //    Only on success — a failed upload must not refresh anything.
      ref.invalidate(avatarUrlProvider);
    } catch (e) {
      state = AvatarUploadState(
        status: AvatarUploadStatus.error,
        errorMessage: e.toString().replaceAll('Exception: ', '').trim(),
      );
    }
  }
}
