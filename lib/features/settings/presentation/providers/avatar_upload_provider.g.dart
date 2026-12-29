// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'avatar_upload_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$currentUserIdHash() => r'ef73ae6b4c65c9bf1bca3d95a48aab42334b864e';

/// The two places this feature touches Firebase, isolated so they can be
/// overridden in tests. FirebaseAuth.instance throws when Firebase was never
/// initialised, which is every unit test, and the avatar rules are exactly the
/// kind of thing that must be covered by one: a wrong fallback shows one user
/// another user's face.
///
/// Copied from [currentUserId].
@ProviderFor(currentUserId)
final currentUserIdProvider = AutoDisposeProvider<String?>.internal(
  currentUserId,
  name: r'currentUserIdProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$currentUserIdHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef CurrentUserIdRef = AutoDisposeProviderRef<String?>;
String _$firebasePhotoUrlHash() => r'f4993622ae50ddd6a4c73f8b08f6743a0a7f17ae';

/// See also [firebasePhotoUrl].
@ProviderFor(firebasePhotoUrl)
final firebasePhotoUrlProvider = AutoDisposeProvider<String?>.internal(
  firebasePhotoUrl,
  name: r'firebasePhotoUrlProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$firebasePhotoUrlHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FirebasePhotoUrlRef = AutoDisposeProviderRef<String?>;
String _$avatarUrlHash() => r'81791daf40ff4b20da8dff81bf83aaaa7665405a';

/// See also [avatarUrl].
@ProviderFor(avatarUrl)
final avatarUrlProvider = AutoDisposeFutureProvider<String?>.internal(
  avatarUrl,
  name: r'avatarUrlProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$avatarUrlHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef AvatarUrlRef = AutoDisposeFutureProviderRef<String?>;
String _$displayAvatarUrlHash() => r'0bfc1e18cebe72a2e98c4bf876531b13296c02b1';

/// What widgets actually render: the signed URL once it arrives, and the Google
/// photo from Firebase in the meantime.
///
/// Without this the header would flash an initial on every open, because the
/// signed URL now costs a round-trip where the Firebase photo was synchronous.
/// Keeping the fallback in one place also stops the two screens that show an
/// avatar from each growing their own copy of the rule (decision D3).
///
/// Copied from [displayAvatarUrl].
@ProviderFor(displayAvatarUrl)
final displayAvatarUrlProvider = AutoDisposeProvider<String?>.internal(
  displayAvatarUrl,
  name: r'displayAvatarUrlProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$displayAvatarUrlHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef DisplayAvatarUrlRef = AutoDisposeProviderRef<String?>;
String _$avatarUploadHash() => r'b22f1443a7ba4e739dc9cd1330dff04fd1286f18';

/// See also [AvatarUpload].
@ProviderFor(AvatarUpload)
final avatarUploadProvider =
    AutoDisposeNotifierProvider<AvatarUpload, AvatarUploadState>.internal(
  AvatarUpload.new,
  name: r'avatarUploadProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$avatarUploadHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AvatarUpload = AutoDisposeNotifier<AvatarUploadState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
