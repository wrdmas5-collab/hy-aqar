# HY Academy – Offline PDF and Question Bank Storage

- Lecture PDFs, course PDFs, and question-bank PDFs are downloaded into the app-private Application Support directory. They are not written to Android's public Downloads folder, MediaStore, or a shared document provider.
- The PDF bytes are encrypted with AES-256-GCM before being written to disk. The AES key is stored using `flutter_secure_storage`.
- PDF and question-bank downloads are separated by category and by Firebase user UID. The file contents are never uploaded to Firebase or Supabase; only the original Google Drive URL remains in local app-private metadata.
- Files open in the app's internal PDF viewer. The decrypted PDF is created in the app's temporary directory only for viewing, then deleted when the viewer closes. Abandoned temporary files are cleaned up at startup / next PDF use if older than 12 hours.
- Android `FLAG_SECURE` is enabled on the downloads screen and PDF viewer to block ordinary screenshots and screen recording. No external viewer or share intent is used. Android backup is disabled so the local encrypted files and key are not transferred through app backup.
- Users can delete local files from the PDF and question-bank tabs. The app checks the related course subscription when a student opens a downloaded document, sharing one Firestore authorization read per course during that downloads-screen session. A small entitlement snapshot is saved locally so a previously authorized download can still be opened when the device is offline; a server-side revocation cannot be learned until the device reconnects.

## Google Drive requirements

The file must be accessible to the app without an interactive Google login. Set Google Drive sharing to **Anyone with the link – Viewer**. The download accepts PDF files; non-PDF links and Drive permission/login pages are rejected rather than being saved with a `.pdf` extension.

## Security limitation

This prevents ordinary file-manager access, in-app sharing, and normal screenshots / recordings on Android. It is not absolute anti-extraction: rooted or compromised devices, runtime instrumentation, memory inspection, or an external camera can still capture displayed content. A PDF must briefly exist as plaintext in the app's private temporary directory while Android's PDF renderer displays it.
