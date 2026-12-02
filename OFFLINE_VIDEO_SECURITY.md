# Offline video protection

- Offline MP4 downloads are stored as AES-256-GCM encrypted `.hyaes` files under the app-private Application Support directory, separately for `university` and `training`.
- The AES key is held by `flutter_secure_storage`; it is not stored beside the video files.
- The Downloads screen is grouped by course. Students open a course to see its locally saved lessons. Access is checked against the current course activation before listing and before playback.
- Android `FLAG_SECURE` is enabled while the offline list or a video screen is active. The native activity keeps a reference count so a nested player cannot accidentally turn protection off for the screen behind it. Android backup is disabled in the manifest.
- `video_player` requires a readable local file for offline playback. Therefore the app decrypts the encrypted asset into its private temporary cache while playing, deletes it after the player is disposed, and removes abandoned playback cache files at app startup / next playback when older than 12 hours.

## Security boundary

This prevents ordinary file-manager browsing, gallery indexing, and normal sharing of the encrypted offline files. It also blocks screenshots / screen recordings where Android honors `FLAG_SECURE`. It is not absolute anti-extraction: a rooted or compromised device, runtime instrumentation, memory inspection, or an external camera can still capture playback. The temporary playback file is plaintext inside the app sandbox while the video is playing. Stronger protection requires a DRM-capable playback and offline-license design (for example Widevine on supported Android devices), not just file encryption.
