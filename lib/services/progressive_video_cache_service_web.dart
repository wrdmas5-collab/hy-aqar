/// The loopback HTTP range proxy is intentionally Android/iOS-only.
/// Web playback uses the browser's native HLS/MP4 network stack.
class ProgressiveVideoCacheService {
  static const int chunkBytes = 1024 * 1024;
  static const Duration cacheTtl = Duration(days: 30);

  Future<Uri> open({
    required String videoGuid,
    required String cacheVersion,
    Uri? sourceUrl,
    Future<Uri> Function()? refreshSource,
  }) async {
    throw UnsupportedError(
      'التخزين التدريجي عبر localhost غير متاح في المتصفح؛ يستخدم الويب بث Bunny المباشر.',
    );
  }

  Future<String?> existingCacheVersion(String videoGuid) async => null;
  Future<void> close() async {}
  Future<void> invalidate(String videoGuid) async {}
  Future<void> cleanupExpired() async {}
}
