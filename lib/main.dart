import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'dart:ui';
import 'dart:math';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'services/bunny_stream_service.dart';
import 'services/offline_video_service.dart';
import 'services/progressive_video_cache_service.dart';
import 'services/offline_document_service.dart';
import 'platform/file_chunk_reader.dart';
import 'platform/web_download_service.dart' as web_download;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:image_picker/image_picker.dart';

export 'utils/course_utils.dart';


/// Central adaptive palette for the complete HY Academy application.
/// The palette is switched together with MaterialApp so legacy screens that
/// still use explicit colors also follow the selected appearance.
class HyAcademyPalette {
  static bool isDark = true;

  static const Color night = Color(0xFF090E1A);
  static const Color royalNavy = Color(0xFF0F172A);
  static const Color royalNavyLight = Color(0xFF1B2A4A);
  static const Color deepNavy = Color(0xFF131D33);
  static const Color raisedNavy = Color(0xFF16223B);
  static const Color mutedGold = Color(0xFFC5A059);
  static const Color gold = Color(0xFFD4AF37);
  static const Color ivory = Color(0xFFFAF9F6);
  static const Color charcoal = Color(0xFF1E293B);
  static const Color brandGreen = Color(0xFF25D366);
  static const Color brandPurple = Color(0xFF8A3AB9);
  static const Color infoBlue = Color(0xFF3B82F6);
  static const Color lightSurface = Color(0xFFFFFEFC);
  static const Color lightCard = Color(0xFFF4F0E7);
  static const Color lightSurfaceVariant = Color(0xFFECE6D8);
  static const Color lightField = Color(0xFFFFFFFF);
  static const Color darkSecondaryText = Color(0xFFD9DFEA);
  static const Color lightSecondaryText = Color(0xFF475569);
  static const Color darkMutedText = Color(0xFF9CA9BD);
  static const Color lightMutedText = Color(0xFF64748B);
  static const Color paleGold = Color(0xFFE7C967);
  static const Color darkError = Color(0xFFFF7777);
  static const Color lightError = Color(0xFFB42318);
  static const Color darkSuccess = Color(0xFF55CB8A);
  static const Color lightSuccess = Color(0xFF187548);
  static const Color pureBlack = Color(0xFF000000);

  static Color get background => isDark ? night : ivory;
  static Color get appBar => royalNavy;
  static Color get surface => isDark ? deepNavy : lightSurface;
  static Color get card => isDark ? raisedNavy : lightCard;
  static Color get surfaceVariant =>
      isDark ? royalNavyLight : lightSurfaceVariant;
  static Color get field => isDark ? raisedNavy : lightField;
  static Color get textPrimary => isDark ? ivory : charcoal;
  static Color get textSecondary =>
      isDark ? darkSecondaryText : lightSecondaryText;
  static Color get textMuted =>
      isDark ? darkMutedText : lightMutedText;
  static Color get border =>
      mutedGold.withValues(alpha: isDark ? 0.42 : 0.62);
  static Color get divider =>
      mutedGold.withValues(alpha: isDark ? 0.22 : 0.38);
  static Color get accent => gold;
  static Color get accentLight => paleGold;
  static Color get onAccent => royalNavy;
  static Color get appBarText => ivory;
  static Color get error => isDark ? darkError : lightError;
  static Color get success => isDark ? darkSuccess : lightSuccess;
  static Color get warning => mutedGold;
  static Color get scrim => pureBlack.withValues(alpha: isDark ? 0.56 : 0.42);
  static Color get softScrim => pureBlack.withValues(alpha: isDark ? 0.35 : 0.15);
  static Color get shadow => pureBlack.withValues(alpha: isDark ? 0.30 : 0.10);
  static const Color mediaBackdrop = pureBlack;
  static Color get imageFallback => isDark ? deepNavy : royalNavyLight;
  static Color get imageBadge => pureBlack.withValues(alpha: 0.62);
}

ThemeData _hyAcademyTheme(bool dark) {
  final brightness = dark ? Brightness.dark : Brightness.light;
  final base = dark
      ? ThemeData.dark(useMaterial3: true)
      : ThemeData.light(useMaterial3: true);
  final page = dark ? HyAcademyPalette.night : HyAcademyPalette.ivory;
  final surface = dark ? HyAcademyPalette.deepNavy : HyAcademyPalette.lightSurface;
  final card = dark ? HyAcademyPalette.raisedNavy : HyAcademyPalette.lightCard;
  final text = dark ? HyAcademyPalette.ivory : HyAcademyPalette.charcoal;
  final secondaryText = dark
      ? HyAcademyPalette.darkSecondaryText
      : HyAcademyPalette.lightSecondaryText;
  final scheme = ColorScheme.fromSeed(
    seedColor: HyAcademyPalette.gold,
    brightness: brightness,
  ).copyWith(
    primary: HyAcademyPalette.gold,
    onPrimary: HyAcademyPalette.royalNavy,
    secondary: HyAcademyPalette.mutedGold,
    onSecondary: HyAcademyPalette.royalNavy,
    surface: surface,
    onSurface: text,
    error: dark ? HyAcademyPalette.darkError : HyAcademyPalette.lightError,
    onError: HyAcademyPalette.ivory,
    outline: HyAcademyPalette.mutedGold.withValues(alpha: dark ? 0.48 : 0.7),
    outlineVariant:
        HyAcademyPalette.mutedGold.withValues(alpha: dark ? 0.24 : 0.42),
  );

  return base.copyWith(
    brightness: brightness,
    colorScheme: scheme,
    primaryColor: HyAcademyPalette.gold,
    scaffoldBackgroundColor: page,
    canvasColor: surface,
    cardColor: surface,
    dividerColor: HyAcademyPalette.mutedGold.withValues(alpha: dark ? 0.22 : 0.38),
    textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
    primaryTextTheme:
        base.primaryTextTheme.apply(bodyColor: HyAcademyPalette.ivory, displayColor: HyAcademyPalette.ivory),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: HyAcademyPalette.royalNavy,
      foregroundColor: HyAcademyPalette.ivory,
      elevation: 0,
      centerTitle: true,
      iconTheme:  IconThemeData(color: HyAcademyPalette.ivory),
      titleTextStyle:  TextStyle(
        color: HyAcademyPalette.ivory,
        fontSize: 20,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.5,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: dark ? 2 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: HyAcademyPalette.mutedGold.withValues(alpha: dark ? 0.32 : 0.55),
        ),
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: HyAcademyPalette.royalNavy,
      selectedItemColor: HyAcademyPalette.gold,
      unselectedItemColor: HyAcademyPalette.ivory.withValues(alpha: 0.68),
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
      type: BottomNavigationBarType.fixed,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: HyAcademyPalette.royalNavy,
      indicatorColor: HyAcademyPalette.gold.withValues(alpha: 0.2),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? HyAcademyPalette.gold
                : HyAcademyPalette.ivory.withValues(alpha: 0.72),
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? HyAcademyPalette.gold
                : HyAcademyPalette.ivory.withValues(alpha: 0.72),
            fontWeight: FontWeight.w700,
          )),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: HyAcademyPalette.gold,
        foregroundColor: HyAcademyPalette.royalNavy,
        disabledBackgroundColor: HyAcademyPalette.mutedGold.withValues(alpha: 0.35),
        disabledForegroundColor: HyAcademyPalette.royalNavy.withValues(alpha: 0.55),
        textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        elevation: 2,
        shadowColor: HyAcademyPalette.gold.withValues(alpha: 0.22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? HyAcademyPalette.ivory : HyAcademyPalette.charcoal,
        side: BorderSide(color: HyAcademyPalette.mutedGold.withValues(alpha: 0.75)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: HyAcademyPalette.gold),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      labelStyle: TextStyle(color: secondaryText),
      hintStyle: TextStyle(color: dark ? HyAcademyPalette.darkMutedText : HyAcademyPalette.lightMutedText),
      prefixIconColor: HyAcademyPalette.gold,
      suffixIconColor: HyAcademyPalette.gold,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: HyAcademyPalette.mutedGold.withValues(alpha: 0.38)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide:  BorderSide(color: HyAcademyPalette.gold, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: HyAcademyPalette.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: HyAcademyPalette.error, width: 1.6),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(color: text, fontSize: 19, fontWeight: FontWeight.w900),
      contentTextStyle: TextStyle(color: secondaryText, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    listTileTheme: ListTileThemeData(
      textColor: text,
      iconColor: HyAcademyPalette.gold,
    ),
    dividerTheme: DividerThemeData(
      color: HyAcademyPalette.mutedGold.withValues(alpha: dark ? 0.22 : 0.38),
      thickness: 0.7,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? HyAcademyPalette.gold : Colors.transparent),
      checkColor: WidgetStateProperty.all(HyAcademyPalette.royalNavy),
      side: BorderSide(color: HyAcademyPalette.mutedGold.withValues(alpha: 0.75)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.all(HyAcademyPalette.gold),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? HyAcademyPalette.gold : secondaryText),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? HyAcademyPalette.gold.withValues(alpha: 0.35)
              : (dark ? HyAcademyPalette.darkMutedText : HyAcademyPalette.lightMutedText).withValues(alpha: 0.25)),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: HyAcademyPalette.gold,
      unselectedLabelColor: secondaryText,
      indicatorColor: HyAcademyPalette.gold,
      labelStyle: const TextStyle(fontWeight: FontWeight.w800),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? HyAcademyPalette.raisedNavy : HyAcademyPalette.royalNavy,
      contentTextStyle:  TextStyle(color: HyAcademyPalette.ivory),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme:  ProgressIndicatorThemeData(
      color: HyAcademyPalette.gold,
      linearTrackColor: HyAcademyPalette.mutedGold.withValues(alpha: 0.20),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: HyAcademyPalette.gold,
      selectionColor: HyAcademyPalette.gold.withValues(alpha: 0.28),
      selectionHandleColor: HyAcademyPalette.mutedGold,
    ),
    iconTheme: IconThemeData(color: dark ? HyAcademyPalette.ivory : HyAcademyPalette.charcoal),
  );
}



String? pendingResetOobCode;
bool bannerAutoPlay = true;

/// تحديد ما إذا كان اشتراك الطالب في مقرر/دورة ما زال ساري المفعول.
/// يعتمد على سجل الحساب السحابي (unlockedUsers) + مدة الاشتراك durationDays،
/// مع التحقق من عدم قيام الأدمن بتعطيل الاشتراك (disabled == true).
Map<String, dynamic> _offlineSubscriptionSnapshot(Map<dynamic, dynamic> source) {
  final copy = Map<String, dynamic>.from(source);
  final activatedAt = copy['activatedAt'];
  if (activatedAt is Timestamp) {
    copy['activatedAt'] = activatedAt.toDate().toIso8601String();
  } else if (activatedAt is DateTime) {
    copy['activatedAt'] = activatedAt.toIso8601String();
  }
  return copy;
}

// Local-first cache for catalog data. Firestore Timestamp/DateTime values are
// normalized before JSON encoding so cached documents can be restored safely.
Object? _toLocalCacheValue(Object? value) {
  if (value is Timestamp) return value.toDate().toIso8601String();
  if (value is DateTime) return value.toIso8601String();
  if (value is Map) return value.map((key, val) => MapEntry(key.toString(), _toLocalCacheValue(val)));
  if (value is List) return value.map(_toLocalCacheValue).toList();
  if (value == null || value is String || value is num || value is bool) return value;
  return value.toString();
}

Future<void> _writeCatalogCache(
  String key,
  List<Map<String, dynamic>> items, {
  String? lastDocumentId,
  required bool hasMore,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode({
      'savedAt': DateTime.now().millisecondsSinceEpoch,
      'lastDocumentId': lastDocumentId ?? '',
      'hasMore': hasMore,
      'items': items.map((item) => _toLocalCacheValue(item)).toList(),
    }));
  } catch (error) {
    debugPrint('Catalog cache write failed ($key): $error');
  }
}

Future<void> _applyLocalActivationSnapshots(
    String userUid, List<Map<String, dynamic>> items, String collection) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('activation_snapshot_$userUid');
    if (raw == null) return;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return;
    for (final item in items) {
      final id = (item['id'] ?? '').toString();
      final snapshot = decoded[id];
      if (snapshot is! Map || snapshot['pending'] == true) continue;
      final unlocks = Map<String, dynamic>.from(
          (item['unlockedUsers'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
      final current = unlocks[userUid];
      // A newer server-side disable/expiry state must win over the local snapshot.
      if (current is Map && current['disabled'] == true) continue;
      unlocks[userUid] = Map<String, dynamic>.from(snapshot);
      item['unlockedUsers'] = unlocks;
    }
  } catch (error) {
    debugPrint('Local activation snapshot restore failed ($collection): $error');
  }
}

Future<DocumentSnapshot<Map<String, dynamic>>?> _cachedCatalogCursor(
    String collection, String? documentId) async {
  final id = (documentId ?? '').trim();
  if (id.isEmpty) return null;
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection(collection)
        .doc(id)
        .get(const GetOptions(source: Source.cache));
    return snapshot.exists ? snapshot : null;
  } catch (error) {
    debugPrint('Catalog cursor cache lookup failed: $error');
    return null;
  }
}

Future<void> _invalidateCatalogCaches() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((key) => key.startsWith('catalog_')).toList()) {
      await prefs.remove(key);
    }
  } catch (error) {
    debugPrint('Catalog cache invalidation failed: $error');
  }
}

Future<Map<String, dynamic>?> _readCatalogCache(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['items'] is! List) return null;
    // Keep the exact pagination cursor as well as filtered items. The number
    // of visible rows is not a reliable indicator of remaining server pages.
    final items = (decoded['items'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    return <String, dynamic>{
      'items': items,
      'lastDocumentId': (decoded['lastDocumentId'] ??
              (items.isNotEmpty ? items.last['id'] : ''))
          .toString(),
      // Older caches didn't keep hasMore. Let non-empty legacy caches continue
      // pagination once rather than silently hiding items after a category filter.
      'hasMore': decoded['hasMore'] is bool
          ? decoded['hasMore'] as bool
          : items.isNotEmpty,
    };
  } catch (error) {
    debugPrint('Catalog cache read failed ($key): $error');
    return null;
  }
}

bool isSubscriptionActive(Map? unlockInfo, {int defaultDays = 120}) {
  if (unlockInfo == null) return false;
  // إذا أوقف الأدمن الاشتراك يدوياً → يغلق المحتوى فوراً
  if (unlockInfo['disabled'] == true) return false;

  final activatedRaw = unlockInfo['activatedAt'];
  DateTime? activatedDate;
  if (activatedRaw is Timestamp) {
    activatedDate = activatedRaw.toDate();
  } else if (activatedRaw is String) {
    activatedDate = DateTime.tryParse(activatedRaw);
  }
  // سجل قديم بلا تاريخ تفعيل → نعتبره مفعّلاً ما لم يُعطّل
  if (activatedDate == null) return true;

  int days = defaultDays;
  final d = unlockInfo['durationDays'];
  if (d is int) {
    days = d;
  } else if (d is num) {
    days = d.toInt();
  } else if (d is String) {
    days = int.tryParse(d) ?? defaultDays;
  }
  if (days <= 0) days = defaultDays;

  return DateTime.now().isBefore(activatedDate.add(Duration(days: days)));
}

/// Android FLAG_SECURE policy:
/// - Students are always protected.
/// - The primary admin (adminPerms contains 'all') is never protected.
/// - A sub-admin is protected unless the primary admin explicitly grants
///   screenCaptureBypass in the sub-admin permission map.
bool shouldProtectScreenCaptures({
  required bool isAdmin,
  List<String> adminPerms = const <String>[],
}) {
  if (!isAdmin) return true;
  if (adminPerms.contains('all')) return false;
  return !adminPerms.contains('screenCaptureBypass');
}

String _safeBrowserFileName(String title, String extension) {
  final safe = title.trim().replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F]'), '_');
  final base = safe.isEmpty ? 'video' : safe;
  return base.toLowerCase().endsWith(extension) ? base : '$base$extension';
}

Future<void> _downloadLectureDocument(
  BuildContext context, {
  required String url,
  required String userUid,
  required String category,
  required String fileName,
  required String courseId,
  required String courseTitle,
  required String lectureTitle,
  required String section,
  Map<String, dynamic>? authorizationSnapshot,
}) async {
  final progress = ValueNotifier<double?>(null);
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: HyAcademyPalette.surface,
        title: const Text('تنزيل الملف'),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (context, value, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(kIsWeb ? 'جارٍ إرسال «$fileName» إلى تنزيلات المتصفح.' : 'جارٍ تنزيل «$fileName» وتشفيره على الجهاز.'),
              const SizedBox(height: 14),
              LinearProgressIndicator(value: value),
              const SizedBox(height: 8),
              Text(
                value == null ? 'جارٍ استقبال البيانات...' : '${(value * 100).round()}%',
                style: TextStyle(color: HyAcademyPalette.accent),
              ),
            ],
          ),
        ),
      ),
    ),
  ));

  try {
    // Let the progress dialog paint before the first network response arrives.
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final saved = await OfflineDocumentService().download(
      url: url,
      userUid: userUid,
      category: category,
      fileName: fileName,
      courseId: courseId,
      courseTitle: courseTitle,
      lectureTitle: lectureTitle,
      section: section,
      authorizationSnapshot: authorizationSnapshot,
      onProgress: (received, total) {
        if (total > 0) {
          progress.value = (received / total).clamp(0.0, 1.0).toDouble();
        } else {
          progress.value = null;
        }
      },
    );
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(kIsWeb
            ? 'بدأ تنزيل «${saved['fileName']}» في المتصفح، وأضيف إلى قائمة المنزّلات. ✅'
            : 'تم تنزيل «${saved['fileName']}» وحفظه مشفّراً. افتحه من «المنزّلات». ✅'),
        duration: const Duration(seconds: 4),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تعذر تنزيل الملف: $error'),
        backgroundColor: HyAcademyPalette.error,
        duration: const Duration(seconds: 6),
      ),
    );
  } finally {
    progress.dispose();
  }
}

const FirebaseOptions _hyFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCxMtCMtFHlbDMBWZpHRzqwF0YDz_P9Yzo',
  authDomain: 'hy-aqar.firebaseapp.com',
  projectId: 'hy-aqar',
  storageBucket: 'hy-aqar.firebasestorage.app',
  messagingSenderId: '960269964659',
  appId: '1:960269964659:web:10c758de7d84066f8fe106',
  measurementId: 'G-PC5B02LC48',
);

// Android Firebase configuration is taken from the supplied google-services.json.
const String _androidFirebaseAppId = '1:960269964659:android:bdfc0466cf154f5d8fe106';
const String _androidFirebaseApiKey = 'AIzaSyBBCSKD5XNWMLVyxg7dNp-afxsptdtN9_k';

FirebaseOptions get _hyFirebaseOptionsForCurrentPlatform {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final androidAppId = _androidFirebaseAppId.trim();
    if (androidAppId.isNotEmpty) {
      return FirebaseOptions(
        apiKey: _androidFirebaseApiKey,
        appId: androidAppId,
        messagingSenderId: _hyFirebaseOptions.messagingSenderId,
        projectId: _hyFirebaseOptions.projectId,
        storageBucket: _hyFirebaseOptions.storageBucket,
      );
    }
  }
  return _hyFirebaseOptions;
}

Future<FirebaseApp>? _firebaseInitializationFuture;

Future<FirebaseApp> _ensureFirebaseInitialized() {
  if (Firebase.apps.isNotEmpty) {
    return Future<FirebaseApp>.value(Firebase.app());
  }

  final pending = _firebaseInitializationFuture;
  if (pending != null) return pending;

  final initialization = Firebase.initializeApp(
    options: _hyFirebaseOptionsForCurrentPlatform,
  );
  _firebaseInitializationFuture = initialization;
  return initialization.catchError((Object error, StackTrace stackTrace) {
    if (identical(_firebaseInitializationFuture, initialization)) {
      _firebaseInitializationFuture = null;
    }
    Error.throwWithStackTrace(error, stackTrace);
  });
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await _ensureFirebaseInitialized().timeout(const Duration(seconds: 15));
    debugPrint('FCM-BACKGROUND: message=${message.messageId ?? 'unknown'}');
  } catch (error, stackTrace) {
    debugPrint('FCM-BACKGROUND-ERROR: $error');
    debugPrint('FCM-BACKGROUND-STACK: $stackTrace');
  }
}

void _showResetPasswordDialog(BuildContext context, String oobCode) {
  final newPassCtrl = TextEditingController();
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: HyAcademyPalette.surface,
      title:  Text('إعادة تعيين كلمة المرور', style: TextStyle(color: HyAcademyPalette.textPrimary)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
           Text('أدخل كلمة السر الجديدة', style: TextStyle(color: HyAcademyPalette.textSecondary)),
          const SizedBox(height: 10),
          TextField(
            controller: newPassCtrl,
            obscureText: true,
            style:  TextStyle(color: HyAcademyPalette.textPrimary),
            decoration:  InputDecoration(
              labelText: 'كلمة السر الجديدة',
              labelStyle: TextStyle(color: HyAcademyPalette.textSecondary),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.accent)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.error)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child:  Text('إلغاء', style: TextStyle(color: HyAcademyPalette.textMuted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
          onPressed: () async {
            try {
              if (newPassCtrl.text.trim().length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('كلمة السر يجب أن تكون 6 خانات على الأقل')),
                );
                return;
              }
              await FirebaseAuth.instance.confirmPasswordReset(
                code: oobCode,
                newPassword: newPassCtrl.text.trim(),
              );
              if (!context.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم إعادة تعيين كلمة المرور بنجاح ✅')),
              );
} on FirebaseAuthException catch (e) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('فشل: ${e.message}')),
              );
            }
          },
          child:  Text('تأكيد', style: TextStyle(color: HyAcademyPalette.onAccent)),
        ),
],
      ),
    );
  }

void main() {
  runZonedGuarded(() {
    WidgetsFlutterBinding.ensureInitialized();
    unawaited(OfflineVideoService().cleanupStalePlaybackTemps().catchError((Object _) {}));
    unawaited(ProgressiveVideoCacheService().cleanupExpired().catchError((Object _) {}));
    unawaited(OfflineDocumentService().cleanupStalePlaybackTemps().catchError((Object _) {}));

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('FLUTTER-ERROR: ${details.exceptionAsString()}');
      if (details.stack != null) {
        debugPrint('FLUTTER-ERROR-STACK: ${details.stack}');
      }
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stackTrace) {
      debugPrint('PLATFORM-UNCAUGHT-ERROR: $error');
      debugPrint('PLATFORM-UNCAUGHT-STACK: $stackTrace');
      return true;
    };

    // Release builds should show a readable recovery surface instead of a blank
    // render area if a widget throws while building.
    ErrorWidget.builder = (FlutterErrorDetails details) {
      final message = details.exceptionAsString();
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Material(
          color: HyAcademyPalette.background,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                   Icon(Icons.error_outline_rounded,
                      color: HyAcademyPalette.error, size: 42),
                  const SizedBox(height: 12),
                   Text(
                    'حدث خطأ أثناء عرض هذه الشاشة',
                    style: TextStyle(
                      color: HyAcademyPalette.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message.length > 180 ? '${message.substring(0, 180)}…' : message,
                    style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    };

    runApp(const HyAcademyBootstrap());
  }, (Object error, StackTrace stackTrace) {
    debugPrint('ZONE-UNCAUGHT-ERROR: $error');
    debugPrint('ZONE-UNCAUGHT-STACK: $stackTrace');
  });
}

class HyAcademyBootstrap extends StatefulWidget {
  const HyAcademyBootstrap({super.key});

  @override
  State<HyAcademyBootstrap> createState() => _HyAcademyBootstrapState();
}

class _HyAcademyBootstrapState extends State<HyAcademyBootstrap> {
  HyAcademyApp? _application;
  Object? _startupError;
  bool _isInitializing = false;
  int _initializationAttempt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApplication();
    });
  }

  Future<void> _initializeApplication() async {
    if (_isInitializing) return;
    _isInitializing = true;
    if (mounted) {
      setState(() {
        _startupError = null;
        _application = null;
      });
    }

    final attempt = ++_initializationAttempt;
    debugPrint('APP-START: initialization attempt=$attempt');

    try {
      // Firebase is required by authentication, Firestore and the store.
      await _ensureFirebaseInitialized()
          .timeout(const Duration(seconds: 18));
      debugPrint('APP-START-FIREBASE-OK');

      // Supabase is used for uploads. A temporary storage service outage must
      // not prevent the application UI from opening.
      try {
        await Supabase.initialize(
          url: 'https://myyblhbcrfjrvxqseshx.supabase.co',
          publishableKey: 'sb_publishable_O8CJ24wTPhEN0UC3X0reWw_9JVoAXCB',
        ).timeout(const Duration(seconds: 12));
        debugPrint('APP-START-SUPABASE-OK');
      } catch (error, stackTrace) {
        debugPrint('APP-START-SUPABASE-WARN: $error');
        debugPrint('APP-START-SUPABASE-STACK: $stackTrace');
      }

      // Push notifications are optional during first-frame startup.
      unawaited(_initializeFirebaseMessaging());

      SharedPreferences? preferences;
      try {
        preferences = await SharedPreferences.getInstance()
            .timeout(const Duration(seconds: 8));
      } catch (error, stackTrace) {
        debugPrint('APP-START-PREFERENCES-WARN: $error');
        debugPrint('APP-START-PREFERENCES-STACK: $stackTrace');
      }

      final prefs = preferences;
      var restoredLoggedIn = false;
      var restoredName = '';
      var restoredPhone = '';
      var restoredUid = '';
      var restoredIsAdmin = false;
      var restoredAdminPerms = <String>[];

      // Firebase Auth is the source of truth for a signed-in session. Local
      // preferences are only a cache for the profile, never a login token.
      final firebaseUser = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 10),
              onTimeout: () => FirebaseAuth.instance.currentUser);
      if (firebaseUser != null) {
        final hasMatchingCachedSession =
            prefs?.getBool('is_logged_in') == true &&
            prefs?.getString('firebase_auth_uid') == firebaseUser.uid;

        // Ordinary students use the matching local profile cache, so opening
        // the app does not generate repeated Firestore reads for them.
        if (hasMatchingCachedSession && prefs?.getBool('is_admin') != true) {
          restoredLoggedIn = true;
          restoredName = prefs?.getString('user_name') ?? '';
          restoredPhone = prefs?.getString('user_phone') ?? '';
          restoredUid = prefs?.getString('user_uid') ?? '';
          restoredIsAdmin = false;
          restoredAdminPerms = <String>[];
        } else {
          try {
            final restoredProfile = await _restoreAuthenticatedProfile();
            if (restoredProfile != null) {
              restoredLoggedIn = true;
              restoredName = restoredProfile['name'] as String;
              restoredPhone = restoredProfile['phone'] as String;
              restoredUid = restoredProfile['uid'] as String;
              restoredIsAdmin = restoredProfile['isAdmin'] as bool;
              restoredAdminPerms =
                  List<String>.from(restoredProfile['adminPerms'] as List);
              if (prefs != null) {
                await prefs.setBool('is_logged_in', true);
                await prefs.setString('firebase_auth_uid', firebaseUser.uid);
                await prefs.setString('user_name', restoredName);
                await prefs.setString('user_phone', restoredPhone);
                await prefs.setString('user_uid', restoredUid);
                await prefs.setBool('is_admin', restoredIsAdmin);
                await prefs.setStringList('admin_perms', restoredAdminPerms);
                await prefs.setString(
                    'user_university', restoredProfile['university'] as String);
                await prefs.setString(
                    'user_college', restoredProfile['college'] as String);
              }
            } else if (FirebaseAuth.instance.currentUser?.uid == firebaseUser.uid &&
                prefs?.getBool('is_logged_in') == true &&
                prefs?.getString('firebase_auth_uid') == firebaseUser.uid) {
              // Offline fallback only for a session previously associated with
              // this exact Firebase UID. It cannot create a new authenticated session.
              restoredLoggedIn = true;
              restoredName = prefs?.getString('user_name') ?? '';
              restoredPhone = prefs?.getString('user_phone') ?? '';
              restoredUid = prefs?.getString('user_uid') ?? '';
              restoredIsAdmin = prefs?.getBool('is_admin') ?? false;
              restoredAdminPerms =
                  prefs?.getStringList('admin_perms') ?? <String>[];
            }
          } catch (error, stackTrace) {
            debugPrint('APP-SESSION-RESTORE-WARN: $error');
            debugPrint('APP-SESSION-RESTORE-STACK: $stackTrace');
            if (FirebaseAuth.instance.currentUser?.uid == firebaseUser.uid &&
                prefs?.getBool('is_logged_in') == true &&
                prefs?.getString('firebase_auth_uid') == firebaseUser.uid) {
              restoredLoggedIn = true;
              restoredName = prefs?.getString('user_name') ?? '';
              restoredPhone = prefs?.getString('user_phone') ?? '';
              restoredUid = prefs?.getString('user_uid') ?? '';
              restoredIsAdmin = prefs?.getBool('is_admin') ?? false;
              restoredAdminPerms =
                  prefs?.getStringList('admin_perms') ?? <String>[];
            }
          }
        }
      }

      final resetCode = _readPendingResetCode();
      final app = HyAcademyApp(
        isLoggedIn: restoredLoggedIn,
        initialName: restoredName,
        initialPhone: restoredPhone,
        initialUid: restoredUid,
        initialIsAdmin: restoredIsAdmin,
        initialAdminPerms: restoredAdminPerms,
        pendingResetOobCode: resetCode,
      );

      if (!mounted) return;
      setState(() {
        _application = app;
        _startupError = null;
      });
      debugPrint('APP-START-DONE');
    } catch (error, stackTrace) {
      debugPrint('APP-START-FAILED: $error');
      debugPrint('APP-START-STACK: $stackTrace');
      if (mounted) {
        setState(() {
          _startupError = error;
        });
      }
    } finally {
      _isInitializing = false;
      if (mounted) setState(() {});
    }
  }

  Future<Map<String, dynamic>?> _restoreAuthenticatedProfile() async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return null;

    final profileSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(authUser.uid)
        .get();
    if (!profileSnapshot.exists) return null;

    final profile = profileSnapshot.data() ?? <String, dynamic>{};
    final phone = (profile['phone'] ?? '').toString().trim();
    if (phone.isEmpty) return null;
    final name = (profile['name'] ?? profile['fullName'] ?? 'مستخدم').toString();
    final isAdmin = profile['isAdmin'] == true || profile['role'] == 'admin';

    if (isAdmin) {
      final subAdminId = (profile['subAdminId'] ?? '').toString().trim();
      if (subAdminId.isNotEmpty) {
        final subAdminSnapshot = await FirebaseFirestore.instance
            .collection('sub_admins')
            .doc(subAdminId)
            .get();
        if (!subAdminSnapshot.exists ||
            subAdminSnapshot.data()?['isActive'] == false) {
          // Revoking a moderator in the dashboard also revokes their saved session.
          await FirebaseAuth.instance.signOut();
          return null;
        }
        final subAdminData = subAdminSnapshot.data() ?? <String, dynamic>{};
        final rawPermissions = subAdminData['permissions'];
        final permissions = <String>[];
        if (rawPermissions is Map) {
          rawPermissions.forEach((key, value) {
            if (value == true) permissions.add(key.toString());
          });
        }
        return <String, dynamic>{
          'name': (subAdminData['name'] ?? name).toString(),
          'phone': (subAdminData['phone'] ?? phone).toString(),
          'uid': 'SUB-ADMIN-$subAdminId',
          'isAdmin': true,
          'adminPerms': permissions,
          'university': '',
          'college': '',
        };
      }

      // A privileged users/{uid} record without subAdminId is the primary admin.
      return <String, dynamic>{
        'name': name,
        'phone': phone,
        'uid': 'ADMIN-UID-$phone',
        'isAdmin': true,
        'adminPerms': <String>['all'],
        'university': '',
        'college': '',
      };
    }

    final cleanDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final studentSnapshot = await FirebaseFirestore.instance
        .collection('student_accounts')
        .doc(cleanDigits)
        .get();
    if (!studentSnapshot.exists) return null;
    final studentData = studentSnapshot.data() ?? <String, dynamic>{};

    return <String, dynamic>{
      'name': (studentData['fullName'] ?? name).toString(),
      'phone': phone,
      'uid': (studentData['uid'] ?? authUser.uid).toString(),
      'isAdmin': false,
      'adminPerms': <String>[],
      'university': (studentData['university'] ?? '').toString(),
      'college': (studentData['college'] ?? '').toString(),
    };
  }

  String? _readPendingResetCode() {
    if (!kIsWeb) return null;
    final parameters = Uri.base.queryParameters;
    if (parameters['mode'] == 'resetPassword' &&
        parameters['oobCode'] != null &&
        parameters['oobCode']!.isNotEmpty) {
      pendingResetOobCode = parameters['oobCode'];
      return pendingResetOobCode;
    }
    pendingResetOobCode = null;
    return null;
  }

  Future<void> _initializeFirebaseMessaging() async {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging
          .requestPermission(alert: true, badge: true, sound: true)
          .timeout(const Duration(seconds: 8));
      debugPrint('FCM-PERMISSION: ${settings.authorizationStatus}');

      if (!kIsWeb) {
        try {
          await messaging.subscribeToTopic('all_users')
              .timeout(const Duration(seconds: 6));
        } catch (error) {
          debugPrint('FCM-SUBSCRIBE-WARN: $error');
        }
      }

      final token = await messaging.getToken()
          .timeout(const Duration(seconds: 8));
      // Never write the full registration token to logs.
      debugPrint('FCM-TOKEN: ${token == null ? 'unavailable' : 'available'}');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('FCM-FOREGROUND: received notification');
        if (message.notification != null) {
          addAppNotification(
            targetUserName: '',
            title: message.notification?.title ?? 'إشعار جديد',
            message: message.notification?.body ?? '',
            icon: Icons.notifications_active_rounded,
            iconColor: HyAcademyPalette.accent,
          );
        }
      });
    } catch (error, stackTrace) {
      debugPrint('FCM-INITIALIZATION-WARN: $error');
      debugPrint('FCM-INITIALIZATION-STACK: $stackTrace');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _application;
    if (app != null) return app;

    return MaterialApp(
      title: 'hy Academy',
      debugShowCheckedModeBanner: false,
      theme: _hyAcademyTheme(true),
      darkTheme: _hyAcademyTheme(true),
      themeMode: ThemeMode.dark,
      home: _StartupRecoveryScreen(
        isLoading: _isInitializing,
        error: _startupError,
        attempt: _initializationAttempt,
        onRetry: _initializeApplication,
      ),
    );
  }
}

class _StartupRecoveryScreen extends StatelessWidget {
  final bool isLoading;
  final Object? error;
  final int attempt;
  final Future<void> Function() onRetry;

  const _StartupRecoveryScreen({
    required this.isLoading,
    required this.error,
    required this.attempt,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    return Scaffold(
      backgroundColor: HyAcademyPalette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient:  LinearGradient(
                        colors: [HyAcademyPalette.accent, HyAcademyPalette.accentLight],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: HyAcademyPalette.accent.withValues(alpha: 0.27),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child:  Icon(Icons.school_rounded,
                        color: HyAcademyPalette.textPrimary, size: 34),
                  ),
                  const SizedBox(height: 20),
                   Text(
                    'hy Academy',
                    style: TextStyle(
                      color: HyAcademyPalette.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    hasError
                        ? 'تعذّر تجهيز بعض خدمات التطبيق.'
                        : 'جارٍ تجهيز التطبيق بأمان...',
                    textAlign: TextAlign.center,
                    style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 22),
                  if (isLoading)
                     SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: HyAcademyPalette.accent,
                      ),
                    ),
                  if (hasError) ...[
                    Text(
                      'رمز المحاولة: APP-START-$attempt',
                      style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : onRetry,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HyAcademyPalette.accent,
                          foregroundColor: HyAcademyPalette.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ),
                  ],
                  if (hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        error.toString().length > 160
                            ? '${error.toString().substring(0, 160)}…'
                            : error.toString(),
                        textAlign: TextAlign.center,
                        style:  TextStyle(
                          color: HyAcademyPalette.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HyAcademyApp extends StatefulWidget {
  final bool isLoggedIn;
  final String initialName;
  final String initialPhone;
  final String initialUid;
  final bool initialIsAdmin;
  final List<String> initialAdminPerms;
  final String? pendingResetOobCode;

  const HyAcademyApp({
    super.key,
    required this.isLoggedIn,
    required this.initialName,
    required this.initialPhone,
    required this.initialUid,
    required this.initialIsAdmin,
    required this.initialAdminPerms,
    this.pendingResetOobCode,
  });

  @override
  State<HyAcademyApp> createState() => HyAcademyAppState();

  static HyAcademyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<HyAcademyAppState>()!;
}

class HyAcademyAppState extends State<HyAcademyApp> {
  bool isDarkMode = true;
  bool _themeTouchedByUser = false;
  static const String _themePreferenceKey = 'hy_academy_dark_mode';

  @override
  void initState() {
    super.initState();
    // Start in dark mode immediately. A saved light-mode selection is restored
    // asynchronously without ever defaulting to the operating-system theme.
    HyAcademyPalette.isDark = true;
    _restoreThemePreference();
    if (widget.pendingResetOobCode != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showResetPasswordDialog(context, widget.pendingResetOobCode!),
      );
    }
  }

  Future<void> _restoreThemePreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedDarkMode = preferences.getBool(_themePreferenceKey) ?? true;
      if (!mounted || _themeTouchedByUser) return;
      HyAcademyPalette.isDark = savedDarkMode;
      if (isDarkMode != savedDarkMode) {
        setState(() => isDarkMode = savedDarkMode);
      }
    } catch (error) {
      debugPrint('THEME-PREFERENCE-RESTORE-WARN: $error');
      // Dark mode remains the required first-run fallback.
    }
  }

  Future<void> _saveThemePreference(bool darkMode) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_themePreferenceKey, darkMode);
    } catch (error) {
      debugPrint('THEME-PREFERENCE-SAVE-WARN: $error');
    }
  }

  void toggleTheme() {
    _themeTouchedByUser = true;
    final nextDarkMode = !isDarkMode;
    HyAcademyPalette.isDark = nextDarkMode;
    setState(() => isDarkMode = nextDarkMode);
    unawaited(_saveThemePreference(nextDarkMode));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'hy Academy',
      debugShowCheckedModeBanner: false,
      theme: _hyAcademyTheme(false),
      darkTheme: _hyAcademyTheme(true),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashScreen(
        isLoggedIn: widget.isLoggedIn,
        initialName: widget.initialName,
        initialPhone: widget.initialPhone,
        initialUid: widget.initialUid,
        initialIsAdmin: widget.initialIsAdmin,
        initialAdminPerms: widget.initialAdminPerms,
      ),
    );
  }
}
class FloatingSticker3D extends StatefulWidget {
  final String imageUrl;
  final IconData fallbackIcon;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final Duration duration;
  final double size;

  const FloatingSticker3D({
    super.key,
    required this.imageUrl,
    required this.fallbackIcon,
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.duration,
    this.size = 65,
  });

  @override
  State<FloatingSticker3D> createState() => _FloatingSticker3DState();
}

class _FloatingSticker3DState extends State<FloatingSticker3D>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double dy = sin(_controller.value * 2 * pi) * 16;
        double dx = cos(_controller.value * 2 * pi) * 12;
        double angle = sin(_controller.value * 2 * pi) * 0.12;

        return Positioned(
          top: widget.top != null ? widget.top! + dy : null,
          bottom: widget.bottom != null ? widget.bottom! - dy : null,
          left: widget.left != null ? widget.left! + dx : null,
          right: widget.right != null ? widget.right! - dx : null,
          child: IgnorePointer(
            child: Transform(
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateX(angle)
                ..rotateY(angle)
                ..rotateZ(angle * 0.5),
              alignment: Alignment.center,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: HyAcademyPalette.shadow,
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 150,
                    memCacheHeight: 150,
                    placeholder: (context, url) => Center(
                      child: Icon(widget.fallbackIcon, color: HyAcademyPalette.accent, size: 26),
                    ),
                    errorWidget: (context, url, error) => Center(
                      child: Icon(widget.fallbackIcon, color: HyAcademyPalette.accent, size: 26),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class BackgroundStickersLayer extends StatelessWidget {
  const BackgroundStickersLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: const [
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1588776814546-1ffcf47267a5?w=200',
          fallbackIcon: Icons.medical_services_rounded,
          top: 20,
          left: 15,
          duration: Duration(seconds: 4),
          size: 65,
        ),
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1581291518633-83b4ebd1d83e?w=200',
          fallbackIcon: Icons.architecture_rounded,
          top: 25,
          right: 20,
          duration: Duration(seconds: 5),
          size: 65,
        ),
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=200',
          fallbackIcon: Icons.palette_rounded,
          bottom: 30,
          left: 25,
          duration: Duration(seconds: 6),
          size: 65,
        ),
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1532187863486-abf9dbad1b69?w=200',
          fallbackIcon: Icons.science_rounded,
          bottom: 25,
          right: 30,
          duration: Duration(seconds: 4),
          size: 65,
        ),
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1607604276583-eef5d076aa5f?w=200',
          fallbackIcon: Icons.school_rounded,
          top: 150,
          left: 10,
          duration: Duration(seconds: 5),
          size: 60,
        ),
        FloatingSticker3D(
          imageUrl: 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?w=200',
          fallbackIcon: Icons.menu_book_rounded,
          top: 160,
          right: 10,
          duration: Duration(seconds: 6),
          size: 60,
        ),
      ],
    );
  }
}

class SplashScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String initialName;
  final String initialPhone;
  final String initialUid;
  final bool initialIsAdmin;
  final List<String> initialAdminPerms;

  const SplashScreen({
    super.key,
    required this.isLoggedIn,
    required this.initialName,
    required this.initialPhone,
    required this.initialUid,
    required this.initialIsAdmin,
    required this.initialAdminPerms,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => widget.isLoggedIn
              ? HomeScreen(
                  userName: widget.initialName,
                  userPhone: widget.initialPhone,
                  userUid: widget.initialUid,
                  isAdmin: widget.initialIsAdmin,
                  adminPerms: widget.initialAdminPerms,
                )
              : const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: HyAcademyPalette.accent, width: 2),
                boxShadow:  [
                  BoxShadow(color: HyAcademyPalette.accent.withValues(alpha: 0.20), blurRadius: 25, spreadRadius: 6),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/icon/icon.jpg',
                  width: 55,
                  height: 55,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                       Icon(Icons.school_rounded, size: 55, color: HyAcademyPalette.accent),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ShaderMask(
              shaderCallback: (bounds) =>  LinearGradient(
                colors: [HyAcademyPalette.accent, HyAcademyPalette.accentLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child:  Text(
                'hy Academy',
                style: TextStyle(
                  color: HyAcademyPalette.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
             CircularProgressIndicator(color: HyAcademyPalette.accent),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+963');
  final _passwordController = TextEditingController();
  final _uniController = TextEditingController();
  final _collegeController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  final String adminPhone = '+963967834966';
  // Primary admin compatibility credential from the legacy app. This check is independent of Bunny configuration.
  // The actual session and admin role are still established in Firebase Authentication and Firestore below.
  // Note: any credential embedded in a client app can be extracted; migrate to a pre-provisioned Firebase Auth account.
  final String adminPass = '81644936';
  final String supportWhatsApp = '963967834966';

  double _rotateX = 0.0;
  double _rotateY = 0.0;

  late AnimationController _entryController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack),
    );
    _entryController.forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: -0.025, end: 0.025).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _uniController.dispose();
    _collegeController.dispose();
    _entryController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _onPointerHover(PointerHoverEvent event, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final pos = event.localPosition;
    setState(() {
      _rotateY = ((pos.dx - center.dx) / center.dx).clamp(-1.0, 1.0) * 0.16;
      _rotateX = -((pos.dy - center.dy) / center.dy).clamp(-1.0, 1.0) * 0.16;
    });
  }

  void _onPointerExit(PointerExitEvent event) {
    setState(() {
      _rotateX = 0.0;
      _rotateY = 0.0;
    });
  }

  void _toggleAuthMode(bool signUp) {
    if (_isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
    });
    _entryController
      ..reset()
      ..forward();
  }

  bool _isValidPassword8(String pass) {
    return pass.length >= 8;
  }

  bool _isValidTripleName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.length >= 3;
  }

  Future<void> _openWhatsAppSupport() async {
    const msg =
        'مرحباً إدارة hy Academy، لدي مشكلة في الحساب أو تسجيل الدخول، يرجى الرد من قبل الإدارة وتوضيح ما يلي:\n- ';
    final waUrl = 'https://wa.me/$supportWhatsApp?text=${Uri.encodeComponent(msg)}';
    final uri = Uri.parse(waUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب تلقائياً، الرقم: +963967834966')),
      );
    }
  }

  Future<UserCredential> _authenticateMediaIdentity(String email, String password) async {
    try {
      return await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (signInError) {
      // Firebase Authentication may return invalid-credential for both an
      // unknown email and a wrong password (email-enumeration protection).
      // For a verified legacy Firestore account, try creating its Auth identity.
      if (signInError.code != 'user-not-found' &&
          signInError.code != 'invalid-credential' &&
          signInError.code != 'wrong-password') {
        rethrow;
      }
      try {
        return await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (createError) {
        // If the email already exists, the password belongs to an existing
        // Firebase Auth account and cannot be overwritten from a client app.
        if (createError.code == 'email-already-in-use') throw signInError;
        rethrow;
      }
    }
  }

  Future<void> _handleAuthAction() async {
    if (_isSubmitting) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final pass = _passwordController.text.trim();

    if (phone.isEmpty || !phone.startsWith('+') || phone.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال رقم الهاتف بشكل صحيح مع الرمز الدولي')),
      );
      return;
    }

    final submittedPhoneDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final primaryAdminDigits = adminPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (_isSignUp && submittedPhoneDigits == primaryAdminDigits) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حساب الأدمن الأساسي موجود مسبقاً. اختر تسجيل الدخول ولا تنشئ حساباً جديداً.'),
        ),
      );
      return;
    }

    if (!_isValidPassword8(pass)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمة السر يجب أن تكون 8 خانات على الأقل')),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    try {
      if (_isSignUp) {
        final assignedModerator = await FirebaseFirestore.instance
            .collection('sub_admins')
            .where('phone', isEqualTo: phone)
            .limit(1)
            .get();
        if (!mounted) return;
        if (assignedModerator.docs.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('هذا الرقم مخصص لحساب مشرف أنشأه الأدمن. اختر تسجيل الدخول.'),
            ),
          );
          return;
        }
      }

      // The primary admin phone is reserved and never falls through to student login.
      if (!_isSignUp && submittedPhoneDigits == primaryAdminDigits && pass != adminPass) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('كلمة مرور الأدمن الأساسي غير صحيحة.')),
        );
        return;
      }

      // تحقق داخلي صامت من حساب المدير الأساسي أو المشرفين الفرعيين دون إظهار أي تمييز في الواجهة
      if (!_isSignUp) {
        if (submittedPhoneDigits == primaryAdminDigits && pass == adminPass) {
          final adminDisplayName = name.isNotEmpty ? name : 'م. حيان المصري';
          final uid = 'ADMIN-UID-$phone';
          const perms = ['all'];
          final cleanAdminDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
          UserCredential adminAuth;
          try {
            adminAuth = await _authenticateMediaIdentity('u$cleanAdminDigits@hyacademy.local', pass);
          } on FirebaseAuthException catch (authError) {
            if (authError.code != 'invalid-credential' && authError.code != 'user-not-found' && authError.code != 'wrong-password') rethrow;
            // Legacy admin identity repair: the legacy password has already
            // been checked above. Keep the old Auth identity untouched.
            adminAuth = await _authenticateMediaIdentity('a$cleanAdminDigits@hyacademy.local', pass);
          }
          final mediaUid = adminAuth.user!.uid;
          await FirebaseFirestore.instance.collection('users').doc(mediaUid).set({
            'name': adminDisplayName,
            'phone': phone,
            'isAdmin': true,
            'role': 'admin',
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          try {
            await FirebaseFirestore.instance.collection('users').doc(uid).set({
              'name': adminDisplayName,
              'phone': phone,
              'isAdmin': true,
              'lastLogin': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } catch (_) {}

          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('is_logged_in', true);
          await prefs.setString('firebase_auth_uid', mediaUid);
          await prefs.setString('user_name', adminDisplayName);
          await prefs.setString('user_phone', phone);
          await prefs.setString('user_uid', uid);
          await prefs.setBool('is_admin', true);
          await prefs.setStringList('admin_perms', perms);

          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => HomeScreen(
                userName: adminDisplayName,
                userPhone: phone,
                userUid: uid,
                isAdmin: true,
                adminPerms: perms,
              ),
              transitionsBuilder: (_, anim, __, child) =>
                  FadeTransition(opacity: anim, child: child),
              transitionDuration: const Duration(milliseconds: 500),
            ),
          );
          return;
        }

        final subQuery = await FirebaseFirestore.instance
            .collection('sub_admins')
            .where('phone', isEqualTo: phone)
            .limit(1)
            .get();

        if (subQuery.docs.isNotEmpty) {
          final subDoc = subQuery.docs.first;
          final subData = subDoc.data();
          if (subData['isActive'] == false) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('حساب المشرف موقوف من الأدمن.')),
            );
            return;
          }
          final subName =
              (name.isNotEmpty ? name : (subData['name'] ?? 'مشرف')).toString();
          final uid = 'SUB-ADMIN-${subDoc.id}';
          final subAdminDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
          final savedSubPass = (subData['pass'] ?? '').toString();
          if (savedSubPass.isNotEmpty && savedSubPass != pass) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('كلمة مرور المشرف غير صحيحة')),
            );
            return;
          }
          var subAdminEmail = (subData['authEmail'] ?? '').toString().trim();
          if (subAdminEmail.isEmpty) subAdminEmail = 'u$subAdminDigits@hyacademy.local';
          UserCredential subAdminAuth;
          if (savedSubPass.isEmpty) {
            try {
              subAdminAuth = await FirebaseAuth.instance.signInWithEmailAndPassword(
                email: subAdminEmail, password: pass,
              );
            } on FirebaseAuthException catch (authError) {
              if (authError.code != 'invalid-credential' &&
                  authError.code != 'user-not-found' &&
                  authError.code != 'wrong-password') {
                rethrow;
              }
              final alternateEmail = 's$subAdminDigits@hyacademy.local';
              if (alternateEmail == subAdminEmail) rethrow;
              subAdminEmail = alternateEmail;
              subAdminAuth = await FirebaseAuth.instance.signInWithEmailAndPassword(
                email: subAdminEmail, password: pass,
              );
            }
          } else {
            try {
              subAdminAuth = await _authenticateMediaIdentity(subAdminEmail, pass);
            } on FirebaseAuthException catch (authError) {
              if (authError.code != 'invalid-credential' && authError.code != 'user-not-found' && authError.code != 'wrong-password') rethrow;
              subAdminEmail = 's$subAdminDigits@hyacademy.local';
              subAdminAuth = await _authenticateMediaIdentity(subAdminEmail, pass);
            }
          }
          await subDoc.reference.set({
            'authEmail': subAdminEmail,
            'authUid': subAdminAuth.user!.uid,
            'pass': FieldValue.delete(),
          }, SetOptions(merge: true));
          await FirebaseFirestore.instance.collection('users').doc(subAdminAuth.user!.uid).set({
            'name': subName,
            'phone': phone,
            'isAdmin': true,
            'role': 'admin',
            'subAdminId': subDoc.id,
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          final perms = <String>[];
          final permsMap = subData['permissions'] as Map<String, dynamic>?;
          if (permsMap != null) {
            permsMap.forEach((k, v) {
              if (v == true) perms.add(k);
            });
          }

          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('is_logged_in', true);
          await prefs.setString('firebase_auth_uid', subAdminAuth.user!.uid);
          await prefs.setString('user_name', subName);
          await prefs.setString('user_phone', phone);
          await prefs.setString('user_uid', uid);
          await prefs.setBool('is_admin', true);
          await prefs.setStringList('admin_perms', perms);

          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => HomeScreen(
                userName: subName,
                userPhone: phone,
                userUid: uid,
                isAdmin: true,
                adminPerms: perms,
              ),
              transitionsBuilder: (_, anim, __, child) =>
                  FadeTransition(opacity: anim, child: child),
              transitionDuration: const Duration(milliseconds: 500),
            ),
          );
          return;
        }
      }

      // عند إنشاء حساب جديد فقط: نطلب الاسم الثلاثي والجامعة والكلية
      final uniText = _uniController.text.trim();
      final collegeText = _collegeController.text.trim();
      if (_isSignUp) {
        if (!_isValidTripleName(name)) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('يرجى إدخال الاسم الثلاثي كاملاً')),
          );
          return;
        }

        if (uniText.isEmpty || collegeText.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('يرجى إدخال الجامعة والكلية')),
          );
          return;
        }
      }

      final cleanPhoneDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
      var authEmail = 'u$cleanPhoneDigits@hyacademy.local';
      final userDocRef = FirebaseFirestore.instance
          .collection('student_accounts')
          .doc(cleanPhoneDigits);

      if (_isSignUp) {
        final existing = await userDocRef.get();
        if (existing.exists) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('هذا الرقم مسجل مسبقاً، يمكنك تسجيل الدخول مباشرة')),
          );
          return;
        }

        // Never create a Firestore-only account when Firebase Auth creation
        // fails. Such accounts appear registered but cannot authenticate later.
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: authEmail,
          password: pass,
        );
        final uid = cred.user!.uid;
        await cred.user!.updateDisplayName(name);

        await userDocRef.set({
          'uid': uid,
          'fullName': name,
          'phone': phone,
          'university': uniText,
          'college': collegeText,
          'isAdmin': false,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });

        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'name': name,
          'phone': phone,
          'university': uniText,
          'college': collegeText,
          'isAdmin': false,
          'lastLogin': FieldValue.serverTimestamp(),
          'enrolledCourses': FieldValue.arrayUnion([]),
          'orders': FieldValue.arrayUnion([]),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_logged_in', true);
        await prefs.setString('firebase_auth_uid', uid);
        await prefs.setString('user_name', name);
        await prefs.setString('user_phone', phone);
        await prefs.setString('user_uid', uid);
        await prefs.setString('user_university', uniText);
        await prefs.setString('user_college', collegeText);
        await prefs.setBool('is_admin', false);
        await prefs.setStringList('admin_perms', []);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => HomeScreen(
              userName: name,
              userPhone: phone,
              userUid: uid,
              isAdmin: false,
              adminPerms: const [],
            ),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 550),
          ),
        );
      } else {
        final snap = await userDocRef.get();
        if (!snap.exists) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('الحساب غير موجود، يرجى إنشاء حساب أولاً')),
          );
          return;
        }

        final data = snap.data() as Map<String, dynamic>;
        final savedName = (data['fullName'] ?? '').toString().trim();
        final savedPass = (data['password'] ?? '').toString();
        final savedUni = (data['university'] ?? '').toString();
        final savedCollege = (data['college'] ?? '').toString();

        // Old accounts may still have a temporary plaintext password field.
        // Use it once to migrate the identity, then remove it from Firestore.
        final legacyPasswordVerified = savedPass.isNotEmpty && savedPass == pass;
        if (savedPass.isNotEmpty && !legacyPasswordVerified) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('كلمة السر غير صحيحة')),
          );
          return;
        }

        final savedAuthEmail = (data['authEmail'] ?? '').toString().trim();
        if (savedAuthEmail.isNotEmpty) authEmail = savedAuthEmail;
        UserCredential mediaAuth;
        if (!legacyPasswordVerified) {
          mediaAuth = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: authEmail, password: pass,
          );
        } else {
          try {
            mediaAuth = await _authenticateMediaIdentity(authEmail, pass);
          } on FirebaseAuthException catch (authError) {
            if (authError.code != 'invalid-credential' && authError.code != 'user-not-found' && authError.code != 'wrong-password') rethrow;
            if (savedAuthEmail.isNotEmpty) rethrow;
            final migratedEmail = 'm$cleanPhoneDigits@hyacademy.local';
            mediaAuth = await _authenticateMediaIdentity(migratedEmail, pass);
            authEmail = migratedEmail;
          }
          await userDocRef.set({
            'authEmail': authEmail,
            'authUid': mediaAuth.user!.uid,
            'authMigratedAt': FieldValue.serverTimestamp(),
            'password': FieldValue.delete(),
          }, SetOptions(merge: true));
        }
        final uid = (data['uid'] ?? mediaAuth.user!.uid).toString();
        await FirebaseFirestore.instance.collection('users').doc(mediaAuth.user!.uid).set({
          'name': savedName,
          'phone': phone,
          'isAdmin': false,
          'lastLogin': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await userDocRef.update({'lastLogin': FieldValue.serverTimestamp()});

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_logged_in', true);
        await prefs.setString('firebase_auth_uid', mediaAuth.user!.uid);
        await prefs.setString('user_name', savedName);
        await prefs.setString('user_phone', phone);
        await prefs.setString('user_uid', uid);
        await prefs.setString('user_university', savedUni);
        await prefs.setString('user_college', savedCollege);
        await prefs.setBool('is_admin', false);
        await prefs.setStringList('admin_perms', []);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => HomeScreen(
              userName: savedName,
              userPhone: phone,
              userUid: uid,
              isAdmin: false,
              adminPerms: const [],
            ),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 550),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      var message = 'حدث خطأ أثناء العملية. حاول مرة أخرى.';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'invalid-credential':
          case 'wrong-password':
          case 'user-not-found':
            message = 'بيانات الدخول غير متطابقة مع حساب Firebase Authentication. إذا كان الحساب قديماً، فقد يحتاج إلى استعادة أو ترحيل.';
            break;
          case 'email-already-in-use':
            message = 'هذا الرقم مرتبط بحساب Firebase قديم. سجّل الدخول بكلمة مرور ذلك الحساب أو اطلب إعادة تعيينه من الإدارة.';
            break;
          case 'operation-not-allowed':
            message = 'تسجيل الدخول بالبريد وكلمة المرور غير مفعّل في Firebase Console. فعّل Email/Password من Authentication ثم Sign-in method.';
            break;
          case 'weak-password':
            message = 'كلمة المرور ضعيفة؛ استخدم 8 خانات على الأقل.';
            break;
          case 'network-request-failed':
            message = 'تعذر الاتصال بخدمة تسجيل الدخول. تحقق من الإنترنت وحاول مجدداً.';
            break;
          default:
            message = 'تعذر تسجيل الدخول إلى Firebase (${e.code}).';
        }
      } else if (e is FirebaseException && e.code == 'permission-denied') {
        message = 'رفضت قواعد Firestore الوصول إلى بيانات الحساب. تحقق من صلاحيات users و student_accounts.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 7)),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HyAcademyApp.of(context).isDarkMode;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.55),
                  radius: 1.5,
                  colors: isDark
                      ?  [
                          HyAcademyPalette.surfaceVariant,
                          HyAcademyPalette.background,
                          HyAcademyPalette.background
                        ]
                      :  [
                          HyAcademyPalette.field,
                          HyAcademyPalette.background,
                          HyAcademyPalette.surfaceVariant
                        ],
                ),
              ),
            ),
            const BackgroundStickersLayer(),
            Positioned(
              top: 22,
              left: 22,
              child: IconButton(
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: HyAcademyPalette.accent,
                  size: 28,
                ),
                onPressed: () => HyAcademyApp.of(context).toggleTheme(),
                tooltip: isDark ? 'التبديل إلى الوضع الفاتح' : 'التبديل إلى الوضع الداكن',
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
                child: MouseRegion(
                  onHover: (event) =>
                      _onPointerHover(event, const Size(460, 740)),
                  onExit: _onPointerExit,
                  child: AnimatedBuilder(
                    animation:
                        Listenable.merge([_fadeAnim, _scaleAnim, _pulseAnim]),
                    builder: (context, child) {
                      return FadeTransition(
                        opacity: _fadeAnim,
                        child: Transform(
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..scaleByDouble(_scaleAnim.value, _scaleAnim.value, _scaleAnim.value, 1.0)
                            ..rotateX(_rotateX + _pulseAnim.value)
                            ..rotateY(_rotateY - _pulseAnim.value),
                          alignment: Alignment.center,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                          child: Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? HyAcademyPalette.surface.withValues(alpha: 0.94)
                                  : HyAcademyPalette.textPrimary.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: HyAcademyPalette.accent.withValues(alpha: 0.75),
                                width: 2,
                              ),
                              boxShadow:  [
                                BoxShadow(
                                  color: HyAcademyPalette.accent.withValues(alpha: 0.22),
                                  blurRadius: 45,
                                  offset: Offset(0, 18),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: HyAcademyPalette.accent,
                                          width: 2.2),
                                      boxShadow:  [
                                        BoxShadow(
                                          color: HyAcademyPalette.accent.withValues(alpha: 0.27),
                                          blurRadius: 24,
                                          spreadRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/icon/icon.jpg',
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                             Icon(
                                          Icons.school_rounded,
                                          size: 56,
                                          color: HyAcademyPalette.accent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ShaderMask(
                                  shaderCallback: (bounds) =>
                                       LinearGradient(
                                    colors: [
                                      HyAcademyPalette.accent,
                                      HyAcademyPalette.accentLight
                                    ],
                                  ).createShader(bounds),
                                  child:  Text(
                                    'hy Academy',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: HyAcademyPalette.textPrimary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 350),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                    opacity: anim,
                                    child:
                                        ScaleTransition(scale: anim, child: child),
                                  ),
                                  child: Text(
                                    _isSignUp
                                        ? 'أنشئ حسابك وحدد الجامعة والكلية وكلمة سر من 8 خانات على الأقل'
                                        : 'سجل دخولك بالرقم وكلمة السر فقط',
                                    key: ValueKey(_isSignUp),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isDark
                                          ? HyAcademyPalette.textSecondary
                                          : HyAcademyPalette.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? HyAcademyPalette.card
                                        : HyAcademyPalette.surfaceVariant,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => _toggleAuthMode(false),
                                          child: AnimatedContainer(
                                            duration:
                                                const Duration(milliseconds: 280),
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 11),
                                            decoration: BoxDecoration(
                                              color: !_isSignUp
                                                  ? HyAcademyPalette.accent
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                            ),
                                            child: Text(
                                              'تسجيل دخول',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: !_isSignUp
                                                    ? HyAcademyPalette.onAccent
                                                    : (isDark
                                                        ? HyAcademyPalette.textSecondary
                                                        : HyAcademyPalette.textPrimary),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => _toggleAuthMode(true),
                                          child: AnimatedContainer(
                                            duration:
                                                const Duration(milliseconds: 280),
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 11),
                                            decoration: BoxDecoration(
                                              color: _isSignUp
                                                  ? HyAcademyPalette.accent
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                            ),
                                            child: Text(
                                              'إنشاء حساب',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: _isSignUp
                                                    ? HyAcademyPalette.onAccent
                                                    : (isDark
                                                        ? HyAcademyPalette.textSecondary
                                                        : HyAcademyPalette.textPrimary),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),

                                if (_isSignUp) ...[
                                  _buildInputField(
                                    controller: _nameController,
                                    label: 'الاسم الثلاثي',
                                    icon: Icons.person_rounded,
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                _buildInputField(
                                  controller: _phoneController,
                                  label: 'رقم الهاتف (+963...)',
                                  icon: Icons.phone_iphone_rounded,
                                  keyboardType: TextInputType.phone,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 14),

                                _buildInputField(
                                  controller: _passwordController,
                                  label: 'كلمة السر (8 خانات على الأقل)',
                                  icon: Icons.lock_rounded,
                                  obscureText: _obscurePassword,
                                  isDark: isDark,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      color: HyAcademyPalette.textMuted,
                                    ),
                                    onPressed: () => setState(() =>
                                        _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                if (_isSignUp) ...[
                                  _buildInputField(
                                    controller: _uniController,
                                    label: 'الجامعة (إجباري)',
                                    icon: Icons.account_balance_rounded,
                                    isDark: isDark,
                                  ),
                                  const SizedBox(height: 14),
                                  _buildInputField(
                                    controller: _collegeController,
                                    label: 'الكلية (إجباري)',
                                    icon: Icons.school_outlined,
                                    isDark: isDark,
                                  ),
                                ],
                                const SizedBox(height: 22),

                                SizedBox(
                                  height: 54,
                                  child: ElevatedButton(
                                    onPressed:
                                        _isSubmitting ? null : _handleAuthAction,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: HyAcademyPalette.accent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: _isSubmitting
                                        ?  SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: HyAcademyPalette.onAccent,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : Text(
                                            _isSignUp
                                                ? 'إنشاء الحساب'
                                                : 'تسجيل الدخول',
                                            style:  TextStyle(
                                              color: HyAcademyPalette.onAccent,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      side:  BorderSide(
                                          color: HyAcademyPalette.brandGreen,
                                          width: 1.5),
                                      foregroundColor:  HyAcademyPalette.brandGreen,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: _openWhatsAppSupport,
                                    icon: const Icon(Icons.support_agent_rounded,
                                        size: 22),
                                    label: const Text(
                                      'التواصل مع الدعم لحل المشاكل (واتساب)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    required bool isDark,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: TextStyle(
          color: HyAcademyPalette.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
            color: HyAcademyPalette.textSecondary, fontSize: 13),
        prefixIcon: Icon(icon, color: HyAcademyPalette.accent),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: isDark ? HyAcademyPalette.card : HyAcademyPalette.card,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? HyAcademyPalette.surfaceVariant : HyAcademyPalette.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:  BorderSide(color: HyAcademyPalette.accent, width: 2),
        ),
      ),
    );
  }
}
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isSending = false;

  Future<void> _sendResetEmail() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال بريد إلكتروني صحيح')),
      );
      return;
    }
    setState(() => _isSending = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(
          content: Text('تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني ✅'),
          backgroundColor: HyAcademyPalette.success,
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String arabicMsg = 'فشل الإرسال';
      if (e.code == 'user-not-found') arabicMsg = 'هذا البريد الإلكتروني غير مسجل في النظام';
      if (e.code == 'invalid-email') arabicMsg = 'تنسيق البريد الإلكتروني غير صحيح';
      if (e.code == 'too-many-requests') arabicMsg = 'كثير من الطلبات، حاول مرة أخرى لاحقاً';
      if (e.code == 'network-request-failed') arabicMsg = 'تأكد من اتصالك بالإنترنت';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$arabicMsg (${e.message})')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل الإرسال: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = HyAcademyApp.of(context).isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? HyAcademyPalette.background : HyAcademyPalette.background,
      appBar: AppBar(
        title: const Text('استعادة كلمة المرور'),
        backgroundColor: HyAcademyPalette.royalNavy,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.email_outlined, size: 80, color: HyAcademyPalette.accent),
              const SizedBox(height: 20),
               Text(
                'نسيت كلمة المرور؟',
                style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 24, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
               Text(
                'أدخل بريدك الإلكتروني لإرسال رابط إعادة تعيين كلمة المرور',
                style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  labelStyle:  TextStyle(color: HyAcademyPalette.textSecondary),
                  prefixIcon:  Icon(Icons.email_rounded, color: HyAcademyPalette.accent),
                  filled: true,
                  fillColor: isDark ? HyAcademyPalette.card : HyAcademyPalette.card,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                        color: isDark ? HyAcademyPalette.surfaceVariant : HyAcademyPalette.border),
                  ),
                  focusedBorder:  OutlineInputBorder(
                    borderSide: BorderSide(color: HyAcademyPalette.accent, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSending ? null : _sendResetEmail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HyAcademyPalette.accent,
                    foregroundColor: HyAcademyPalette.onAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    elevation: 8,
                    shadowColor: HyAcademyPalette.accent.withValues(alpha: 0.33),
                  ),
                  child: _isSending
                      ?  SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(color: HyAcademyPalette.onAccent, strokeWidth: 2),
                        )
                      :  Text(
                          'إرسال رابط الاستعادة',
                          style: TextStyle(
                              color: HyAcademyPalette.onAccent, fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child:  Text('العودة لتسجيل الدخول', style: TextStyle(color: HyAcademyPalette.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String time;
  final IconData icon;
  final Color iconColor;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.iconColor,
    this.isRead = false,
  });
}

Map<String, List<NotificationItem>> userNotifications = {};
Set<String> globalFavorites = {};
List<Map<String, dynamic>> globalCart = [];

void addAppNotification({
  required String targetUserName,
  required String title,
  required String message,
  required IconData icon,
  required Color iconColor,
}) {
  userNotifications.putIfAbsent(targetUserName, () => []);
  String timeStr = '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}';
  userNotifications[targetUserName]!.insert(
    0,
    NotificationItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      message: message,
      time: timeStr,
      icon: icon,
      iconColor: iconColor,
    ),
  );
}

List<String> globalCategories = [
  'الكل',
  'عمارة',
  'أسنان',
  'مدنية',
  'معلوماتية',
  'بشرية',
  'ديكور',
  'العروض'
];

Map<String, IconData> categoryIcons = {
  'الكل': Icons.grid_view_rounded,
  'عمارة': Icons.architecture_rounded,
  'أسنان': Icons.medical_services_rounded,
  'مدنية': Icons.foundation_rounded,
  'معلوماتية': Icons.computer_rounded,
  'بشرية': Icons.health_and_safety_rounded,
  'ديكور': Icons.weekend_rounded,
  'العروض': Icons.local_offer_rounded,
};

List<String> globalUniversities = [
  'جامعة دمشق',
  'جامعة حلب',
  'جامعة تشرين',
  'جامعة الفرات',
  'جامعة حمص',
  'جامعة اليرموك الخاصة',
  'الجامعة العربية الدولية (AIU)',
  'الجامعة الدولية الخاصة للعلوم والتكنولوجيا (IUST)',
  'جامعة الاتحاد الخاصة (IPU)',
  'جامعة الجزيرة الخاصة (JPU)',
  'الجامعة البريطانية في دمشق (BUD)',
  'جامعة قاسيون الخاصة (QPU)',
  'جامعة القلمون الخاصة',
  'الجامعة السورية الخاصة (ASPU)',
  'جامعة الحواش الخاصة (HPU)',
];

Map<String, List<String>> universityColleges = {
  'جامعة دمشق': [
    'هندسة مدنية',
    'هندسة معلوماتية',
    'هندسة ديكور',
    'هندسة عمارة',
    'طب بشري',
    'طب أسنان'
  ],
  'جامعة حلب': ['هندسة ميكانيكية', 'هندسة كهربائية', 'هندسة مدنية', 'طب بشري', 'هندسة عمارة'],
  'جامعة تشرين': ['هندسة تقانة المعلومات', 'هندسة مدنية', 'صيدلة', 'طب أسنان'],
  'جامعة الفرات': ['هندسة مدنية', 'آداب', 'علوم', 'طب بشري'],
  'جامعة حمص': ['هندسة بتروكيمياوية', 'هندسة معمارية', 'علوم أساسية', 'طب بشري'],
  'جامعة اليرموك الخاصة': ['هندسة معلوماتية', 'هندسة اتصالات', 'إدارة أعمال'],
  'الجامعة العربية الدولية (AIU)': ['هندسة معمارية', 'هندسة معلوماتية', 'صيدلة', 'إدارة أعمال'],
  'الجامعة الدولية الخاصة للعلوم والتكنولوجيا (IUST)': [
    'هندسة إلكترونيات',
    'هندسة ميكاترونيكس',
    'طب أسنان',
    'هندسة معلوماتية'
  ],
  'جامعة الاتحاد الخاصة (IPU)': ['هندسة معلوماتية', 'هندسة مدنية', 'إدارة أعمال', 'صيدلة'],
  'جامعة الجزيرة الخاصة (JPU)': ['هندسة مدنية', 'هندسة معمارية', 'إدارة أعمال'],
  'الجامعة البريطانية في دمشق (BUD)': ['إدارة أعمال دولية', 'هندسة برمجيات', 'ذكاء اصطناعي'],
  'جامعة قاسيون الخاصة (QPU)': [
    'هندسة إلكترونيات',
    'هندسة ميكاترونيكس',
    'طب أسنان',
    'هندسة معلوماتية'
  ],
  'جامعة القلمون الخاصة': ['طب بشري', 'هندسة طبية', 'إدارة أعمال', 'صيدلة'],
  'الجامعة السورية الخاصة (ASPU)': ['طب بشري', 'هندسة معلوماتية', 'إدارة أعمال', 'صيدلة'],
  'جامعة الحواش الخاصة (HPU)': ['صيدلة', 'طب أسنان', 'هندسة معلوماتية', 'هندسة مدنية'],
};

class HomeScreen extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userUid,
    required this.isAdmin,
    required this.adminPerms,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<_PaginatedStoreGridState> _storeGridKey = GlobalKey<_PaginatedStoreGridState>();
  int _currentNavIndex = 0;
  String selectedCategory = 'الكل';
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';

  Widget _buildScrollableNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    final bool isActive = _currentNavIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        onTap: () => setState(() => _currentNavIndex = index),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? HyAcademyPalette.accent.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isActive
                ? Border.all(color: HyAcademyPalette.accent, width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: isActive ?  HyAcademyPalette.accent : HyAcademyPalette.appBarText.withValues(alpha: 0.76),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? HyAcademyPalette.accent
                        : HyAcademyPalette.appBarText.withValues(alpha: 0.76),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getBool('hy_academy_dark_mode');
    await prefs.clear();
    if (savedTheme != null) {
      await prefs.setBool('hy_academy_dark_mode', savedTheme);
    }
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  void _openNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return FutureBuilder<QuerySnapshot>(
          future: FirebaseFirestore.instance
              .collection('broadcast_notifications')
              .orderBy('timestamp', descending: true)
              .limit(20)
              .get(),
          builder: (context, snapshot) {
            List<QueryDocumentSnapshot> broadcastNotifs =
                snapshot.hasData ? snapshot.data!.docs : [];
            List<NotificationItem> localNotifs = [
              ...(userNotifications[widget.userName] ?? []),
              ...(userNotifications[''] ?? []),
            ];

            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              decoration:  BoxDecoration(
                color: HyAcademyPalette.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
              ),
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                    'الإشعارات والتحديثات 🔔',
                    style: TextStyle(
                        color: HyAcademyPalette.accent, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                   Divider(color: HyAcademyPalette.divider, height: 30),
                  Expanded(
                    child: (broadcastNotifs.isEmpty && localNotifs.isEmpty)
                        ?  Center(
                            child: Text('لا توجد إشعارات حالياً',
                                style: TextStyle(color: HyAcademyPalette.textMuted)))
                        : ListView(
                            children: [
                              ...broadcastNotifs.map((doc) {
                                var data = doc.data() as Map<String, dynamic>;
                                Timestamp? ts = data['timestamp'] as Timestamp?;
                                String timeStr = ts != null
                                    ? '${ts.toDate().hour}:${ts.toDate().minute.toString().padLeft(2, '0')}'
                                    : '';
                                return ListTile(
                                  leading:  Icon(Icons.campaign_rounded,
                                      color: HyAcademyPalette.accent),
                                  title: Text(data['title'] ?? '',
                                      style:  TextStyle(
                                          color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                                  subtitle: Text(data['message'] ?? '',
                                      style:  TextStyle(color: HyAcademyPalette.textSecondary)),
                                  trailing: Text(timeStr,
                                      style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                                );
                              }),
                              ...localNotifs.map((item) {
                                return ListTile(
                                  leading: Icon(item.icon, color: item.iconColor),
                                  title: Text(item.title,
                                      style:  TextStyle(
                                          color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                                  subtitle: Text(item.message,
                                      style:  TextStyle(color: HyAcademyPalette.textSecondary)),
                                  trailing: Text(item.time,
                                      style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                                );
                              }),
                            ],
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openCartSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            double totalNum = globalCart.fold(0.0, (total, item) {
              double price = (item['priceNum'] is num) ? (item['priceNum'] as num).toDouble() : 0.0;
              int qty = (item['qty'] is int) ? item['qty'] as int : 1;
              return total + (price * qty);
            });
            String currency = globalCart.isNotEmpty ? (globalCart.first['currency'] ?? 'ل.س') : 'ل.س';
            String totalCartPriceStr = '${totalNum.toStringAsFixed(0)} $currency';

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration:  BoxDecoration(
                color: HyAcademyPalette.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       Text(
                        'سلة المشتريات 🛒',
                        style: TextStyle(
                            color: HyAcademyPalette.accent, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                      IconButton(
                        icon:  Icon(Icons.delete_sweep, color: HyAcademyPalette.error),
                        onPressed: () {
                          setModalState(() {
                            globalCart.clear();
                          });
                          setState(() {});
                        },
                        tooltip: 'إفراغ السلة',
                      ),
                    ],
                  ),
                   Divider(color: HyAcademyPalette.divider, height: 20),
                  Expanded(
                    child: globalCart.isEmpty
                        ?  Center(
                            child: Text('سلة المشتريات فارغة حالياً',
                                style: TextStyle(color: HyAcademyPalette.textMuted)))
                        : ListView.builder(
                            itemCount: globalCart.length,
                            itemBuilder: (context, index) {
                              var cartItem = globalCart[index];
                              return ListTile(
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: cartItem['image'] ?? '',
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 150,
                                    memCacheHeight: 150,
                                  ),
                                ),
                                title: Text(cartItem['title'] ?? '',
                                    style:  TextStyle(
                                        color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                    'العدد: ${cartItem['qty']} | السعر: ${cartItem['price']}',
                                    style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                                trailing: IconButton(
                                  icon:  Icon(Icons.remove_circle_outline, color: HyAcademyPalette.error),
                                  onPressed: () {
                                    setModalState(() {
                                      globalCart.removeAt(index);
                                    });
                                    setState(() {});
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                   Divider(color: HyAcademyPalette.divider),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('الإجمالي: $totalCartPriceStr',
                          style:  TextStyle(
                              color: HyAcademyPalette.accent,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.success),
                        onPressed: globalCart.isEmpty
                            ? null
                            : () async {
                                DocumentSnapshot settingsDoc = await FirebaseFirestore.instance
                                    .collection('settings')
                                    .doc('app_config')
                                    .get();
                                String activeWhatsApp = '963967834966';
                                if (settingsDoc.exists && settingsDoc.data() != null) {
                                  var data = settingsDoc.data() as Map<String, dynamic>;
                                  if (data['whatsapp'] != null &&
                                      data['whatsapp'].toString().isNotEmpty) {
                                    activeWhatsApp = data['whatsapp'];
                                  }
                                }

                                String itemsStr = globalCart
                                    .map((i) =>
                                        '• ${i['title']} (العدد: ${i['qty']} - السعر: ${i['price']})')
                                    .join('\n');
                                String orderMsg =
                                    '📦 طلب سلة مشتريات من hy Academy\n$itemsStr\n• السعر الإجمالي: $totalCartPriceStr\n• اسم الزبون: ${widget.userName}';

                                String waUrl =
                                    'https://wa.me/$activeWhatsApp?text=${Uri.encodeComponent(orderMsg)}';
                                final uri = Uri.parse(waUrl);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                                } else {
                                  debugPrint('Could not launch WhatsApp URL: $waUrl');
                                }

                                if (!context.mounted) return;
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                    content: Text('تم توجيهك إلى واتساب لإتمام طلب السلة بنجاح!')));
                              },
                        icon:  Icon(Icons.chat, color: HyAcademyPalette.textPrimary),
                        label:  Text('طلب السلة عبر واتساب',
                            style: TextStyle(color: HyAcademyPalette.textPrimary)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = HyAcademyApp.of(context).isDarkMode;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        bool? shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: HyAcademyPalette.surface,
            title:  Text('تأكيد الخروج',
                style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
            content:  Text('هل تريد الخروج من التطبيق؟', style: TextStyle(color: HyAcademyPalette.textPrimary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child:  Text('لا', style: TextStyle(color: HyAcademyPalette.textMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                onPressed: () => Navigator.pop(context, true),
                child:  Text('نعم', style: TextStyle(color: HyAcademyPalette.onAccent)),
              ),
            ],
          ),
        );
        if (shouldExit == true) {
          await SystemNavigator.pop();
        }
      },
      child: Stack(
        children: [
          Scaffold(
            drawer: Drawer(
          backgroundColor: HyAcademyPalette.surface,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
               DrawerHeader(
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [HyAcademyPalette.accent, HyAcademyPalette.surface])),
                child: SizedBox.shrink(),
              ),
               Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('المواد الجامعية المفعلة لدي',
                    style: TextStyle(
                        color: HyAcademyPalette.accent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8)),
              ),
              FutureBuilder<List<String>>(
                future: SharedPreferences.getInstance()
                    .then((p) => p.getStringList('activated_courses_${widget.userUid}') ?? []),
                builder: (context, snap) {
                  List<String> activeIds = snap.data ?? [];
                  if (activeIds.isEmpty) {
                    return  ListTile(
                        title: Text('لا توجد مواد جامعية مفعلة حالياً',
                            style: TextStyle(color: HyAcademyPalette.textMuted)));
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: activeIds
                        .map((cid) => FutureBuilder<DocumentSnapshot>(
                              future:
                                  FirebaseFirestore.instance.collection('courses').doc(cid).get(),
                              builder: (context, csnap) {
                                if (!csnap.hasData || !csnap.data!.exists) {
                                  return const SizedBox.shrink();
                                }
                                var c = csnap.data!.data() as Map<String, dynamic>?;
                                if (c == null) return const SizedBox.shrink();
                                c['id'] = csnap.data!.id;
                                return ListTile(
                                  leading:  Icon(Icons.school_rounded,
                                      color: HyAcademyPalette.success, size: 22),
                                  title: Text(c['title'] ?? 'مقرر',
                                      style:  TextStyle(
                                          color: HyAcademyPalette.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text(c['university'] ?? '',
                                      style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11)),
                                  trailing:  Icon(Icons.chevron_right,
                                      color: HyAcademyPalette.textMuted, size: 18),
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CoursePlayerScreen(course: c, isAdmin: widget.isAdmin, userUid: widget.userUid, adminPerms: widget.adminPerms),
                                      ),
                                    );
                                  },
                                );
                              },
                            ))
                        .toList(),
                  );
                },
              ),
               Divider(color: HyAcademyPalette.divider, height: 24),
               Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('الدورات التدريبية المفعلة لدي',
                    style: TextStyle(
                        color: HyAcademyPalette.accent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8)),
              ),
              FutureBuilder<List<String>>(
                future: SharedPreferences.getInstance().then(
                    (p) => p.getStringList('activated_training_courses_${widget.userUid}') ?? []),
                builder: (context, snap) {
                  List<String> activeIds = snap.data ?? [];
                  if (activeIds.isEmpty) {
                    return  ListTile(
                        title: Text('لا توجد دورات تدريبية مفعلة حالياً',
                            style: TextStyle(color: HyAcademyPalette.textMuted)));
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: activeIds
                        .map((cid) => FutureBuilder<DocumentSnapshot>(
                              future: FirebaseFirestore.instance
                                  .collection('training_courses')
                                  .doc(cid)
                                  .get(),
                              builder: (context, csnap) {
                                if (!csnap.hasData || !csnap.data!.exists) {
                                  return const SizedBox.shrink();
                                }
                                var c = csnap.data!.data() as Map<String, dynamic>?;
                                if (c == null) return const SizedBox.shrink();
                                c['id'] = csnap.data!.id;
                                return ListTile(
                                  leading:  Icon(Icons.work_rounded,
                                      color: HyAcademyPalette.accent, size: 22),
                                  title: Text(c['title'] ?? 'دورة تدريبية',
                                      style:  TextStyle(
                                          color: HyAcademyPalette.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                      '${c['category'] ?? ''} - ${c['subCategory'] ?? ''}',
                                      style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11)),
                                  trailing:  Icon(Icons.chevron_right,
                                      color: HyAcademyPalette.textMuted, size: 18),
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CoursePlayerScreen(course: c, isAdmin: widget.isAdmin, userUid: widget.userUid, adminPerms: widget.adminPerms, collection: 'training_courses'),
                                      ),
                                    );
                                  },
                                );
                              },
                            ))
                        .toList(),
                  );
                },
              ),
               Divider(color: HyAcademyPalette.divider, height: 20),
              ListTile(
                leading:  Icon(Icons.download_for_offline, color: HyAcademyPalette.accent),
                title:  Text('المنزّلات', style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                subtitle:  Text('الفيديوهات وملفات PDF وبنوك الأسئلة دون إنترنت', style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11)),
                onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => HyOfflineDownloadsScreen(userUid: widget.userUid, isAdmin: widget.isAdmin, adminPerms: widget.adminPerms))); },
              ),
            ],
          ),
        ),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: Builder(
            builder: (ctx) => IconButton(
              icon:  Icon(Icons.menu_rounded, color: HyAcademyPalette.accent),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          titleSpacing: 0,
          title: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/icon/icon.jpg',
                  width: 30,
                  height: 30,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.storefront, color: HyAcademyPalette.accent),
                ),
              ),
              const SizedBox(width: 7),
              const Flexible(
                child: Text('hy Academy', maxLines: 1, overflow: TextOverflow.ellipsis,
                    softWrap: false),
              ),
            ],
          ),
          actions: [
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon:  Icon(Icons.shopping_cart_rounded, color: HyAcademyPalette.accent),
                  onPressed: _openCartSheet,
                  tooltip: 'سلة المشتريات',
                ),
                if (globalCart.isNotEmpty)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration:
                           BoxDecoration(color: HyAcademyPalette.accent, shape: BoxShape.circle),
                      child: Text('${globalCart.length}',
                          style:  TextStyle(
                              color: HyAcademyPalette.onAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
            IconButton(
              icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: HyAcademyPalette.accent),
              onPressed: () => HyAcademyApp.of(context).toggleTheme(),
              tooltip: isDark ? 'التبديل إلى الوضع الفاتح' : 'التبديل إلى الوضع الداكن',
            ),
            IconButton(
              icon:  Icon(Icons.notifications_none_rounded, color: HyAcademyPalette.accent),
              onPressed: _openNotificationsSheet,
            ),
            if (widget.isAdmin)
              IconButton(
                tooltip: 'لوحة الأدمن',
                icon: Icon(Icons.admin_panel_settings_rounded, color: HyAcademyPalette.accent),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AdminDashboard(
                        adminName: widget.userName,
                        adminPerms: widget.adminPerms,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        body: _currentNavIndex == 0
            ? _buildStoreTab(isDark)
            : _currentNavIndex == 1
                ? CoursesAcademyTab(
                    userName: widget.userName,
                    userPhone: widget.userPhone,
                    userUid: widget.userUid,
                    isAdmin: widget.isAdmin,
                    adminPerms: widget.adminPerms,
                  )
                : _currentNavIndex == 2
                    ? LaborMarketTrainingTab(
                        userName: widget.userName,
                        userPhone: widget.userPhone,
                        userUid: widget.userUid,
                        isAdmin: widget.isAdmin,
                        adminPerms: widget.adminPerms,
                      )
                    : _buildProfileTab(),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: HyAcademyPalette.appBar,
            boxShadow: [
              BoxShadow(
                color: HyAcademyPalette.shadow,
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
            border: Border(
              top: BorderSide(
                color: isDark ? HyAcademyPalette.divider : HyAcademyPalette.border,
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildScrollableNavItem(
                      index: 0,
                      icon: Icons.storefront_rounded,
                      label: 'المتجر',
                      isDark: isDark,
                    ),
                    _buildScrollableNavItem(
                      index: 1,
                      icon: Icons.school_rounded,
                      label: 'الكورسات والمواد الجامعية',
                      isDark: isDark,
                    ),
                    _buildScrollableNavItem(
                      index: 2,
                      icon: Icons.work_rounded,
                      label: 'الدورات التدريبية لسوق العمل',
                      isDark: isDark,
                    ),
                    _buildScrollableNavItem(
                      index: 3,
                      icon: Icons.person_rounded,
                      label: 'حسابي',
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreTab(bool isDark) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.95, end: 1.0),
            duration: const Duration(seconds: 2),
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    gradient:  LinearGradient(
                      colors: [HyAcademyPalette.surfaceVariant, HyAcademyPalette.surface, HyAcademyPalette.background],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: HyAcademyPalette.accent.withValues(alpha: 0.6), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: HyAcademyPalette.accent.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Text(
                        'Welcome to hy Academy',
                        style: TextStyle(
                            color: HyAcademyPalette.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 2),
                       Text(
                        'كل ما يحتاجه الطالب الجامعي تجده هنا',
                        style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'أهلاً بك، ${widget.userName}',
                        style:  TextStyle(
                          color: HyAcademyPalette.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ابحث عن منتج أو عرض في المتجر...',
                prefixIcon:  Icon(Icons.search_rounded, color: HyAcademyPalette.accent, size: 20),
                filled: true,
                fillColor: HyAcademyPalette.card,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                suffixIcon: IconButton(
                  tooltip: 'تحديث منتجات المتجر',
                  onPressed: () => _storeGridKey.currentState?.refreshFromNetwork(),
                  icon: Icon(Icons.refresh_rounded, color: HyAcademyPalette.accent),
                ),
              ),
              onChanged: (val) => setState(() => searchQuery = val.trim()),
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: globalCategories.length,
              itemBuilder: (context, index) {
                String cat = globalCategories[index];
                bool isSelected = selectedCategory == cat;
                IconData icon = categoryIcons[cat] ?? Icons.category_rounded;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ChoiceChip(
                    avatar: Icon(icon,
                        color: isSelected ? HyAcademyPalette.onAccent : HyAcademyPalette.accent, size: 16),
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
                    selected: isSelected,
                    selectedColor: HyAcademyPalette.accent,
                    labelStyle: TextStyle(
                        color: isSelected
                            ? HyAcademyPalette.onAccent
                            : HyAcademyPalette.textSecondary,
                        fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => selectedCategory = cat),
                  ),
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        SliverToBoxAdapter(
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('ads').doc('main_banner').snapshots(),
            builder: (context, adSnapshot) {
              if (!adSnapshot.hasData || !adSnapshot.data!.exists) {
                return const SizedBox.shrink();
              }
              var adData = adSnapshot.data!.data() as Map<String, dynamic>?;
              if (adData == null || (adData['isActive'] ?? false) != true) {
                return const SizedBox.shrink();
              }
              String adUrl = adData['url'] ?? '';
              if (adUrl.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 180,
                child: InlineVideoAdCard(adData: adData, autoPlay: bannerAutoPlay),
              );
            },
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 10),
        ),
        _PaginatedStoreGrid(
          key: _storeGridKey,
          selectedCategory: selectedCategory,
          searchQuery: searchQuery,
          isDark: isDark,
          userName: widget.userName,
          userPhone: widget.userPhone,
          userUid: widget.userUid,
          isAdmin: widget.isAdmin,
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration:  BoxDecoration(shape: BoxShape.circle, color: HyAcademyPalette.accent),
            child: ClipOval(
              child: Image.asset(
                'assets/icon/icon.jpg',
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                     Icon(Icons.person, size: 80, color: HyAcademyPalette.onAccent),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(widget.userName,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(widget.userPhone, style:  TextStyle(color: HyAcademyPalette.textMuted)),
          const SizedBox(height: 12),
          Chip(
              label: Text(
                  'UID: ${widget.userUid.substring(0, min(15, widget.userUid.length))}...',
                  style:  TextStyle(
                      color: HyAcademyPalette.accent, fontWeight: FontWeight.bold))),
          const SizedBox(height: 30),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(side:  BorderSide(color: HyAcademyPalette.error)),
            icon:  Icon(Icons.logout, color: HyAcademyPalette.error),
            label:  Text('تسجيل خروج', style: TextStyle(color: HyAcademyPalette.error)),
            onPressed: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

class InlineVideoAdCard extends StatefulWidget {
  final Map<String, dynamic> adData;
  final bool autoPlay;
  const InlineVideoAdCard({super.key, required this.adData, this.autoPlay = true});

  @override
  State<InlineVideoAdCard> createState() => _InlineVideoAdCardState();
}

class _InlineVideoAdCardState extends State<InlineVideoAdCard> {
  VideoPlayerController? _videoController;
  bool _isInitialized = false;
  bool _isPausedByUser = false;
  bool _closed = false;
  bool _completionHandled = false;

  @override
  void initState() {
    super.initState();
    String url = widget.adData['url'] ?? '';
    bool isVideo = widget.adData['isVideo'] ?? false;
    if (isVideo && url.isNotEmpty && widget.autoPlay) {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() {
            _isInitialized = true;
          });
          // تشغيل مرة واحدة فقط ثم إطفاء تلقائي
          _videoController!.setLooping(false);
          _videoController!.addListener(_handlePlayback);
          _videoController!.play();
        });
    }
  }

  void _handlePlayback() {
    final v = _videoController?.value;
    if (v == null || _completionHandled || _closed) return;
    if (v.duration > Duration.zero && v.position >= v.duration) {
      _completionHandled = true;
      _closeAd();
    }
  }

  void _closeAd() {
    if (_closed) return;
    _videoController?.pause();
    // لا يُعاد تشغيل الإعلان تلقائياً مرة أخرى في نفس الجلسة
    bannerAutoPlay = false;
    if (mounted) setState(() => _closed = true);
  }

  @override
  void didUpdateWidget(covariant InlineVideoAdCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adData != widget.adData) {
      _closed = false;
      _completionHandled = false;
    }
    if (oldWidget.autoPlay != widget.autoPlay && _videoController != null) {
      if (!widget.autoPlay) {
        _videoController!.pause();
        _isPausedByUser = true;
      } else if (_isPausedByUser) {
        _videoController!.play();
        _isPausedByUser = false;
      }
    }
  }

  @override
  void dispose() {
    _videoController?.removeListener(_handlePlayback);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String url = widget.adData['url'] ?? '';
    bool isVideo = widget.adData['isVideo'] ?? false;
    bool isInstagram = url.contains('instagram.com');

    return Container(
      decoration: BoxDecoration(
        color: HyAcademyPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (isVideo && _isInitialized && _videoController != null)
                  GestureDetector(
                    onTap: _closeAd,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _videoController!.value.size.width,
                        height: _videoController!.value.size.height,
                        child: VideoPlayer(_videoController!),
                      ),
                    ),
                  )
                else if (isInstagram)
                  GestureDetector(
                    onTap: _closeAd,
                    child: Container(
                      color: HyAcademyPalette.brandPurple,
                      child:  Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.video_library_rounded, color: HyAcademyPalette.ivory, size: 36),
                          SizedBox(height: 4),
                          Text('إعلان إنستغرام',
                              style: TextStyle(
                                  color: HyAcademyPalette.ivory, fontWeight: FontWeight.bold, fontSize: 11)),
                        ],
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: _closeAd,
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorWidget: (context, url, error) => Container(
                        color: HyAcademyPalette.imageFallback,
                        child:  Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image, color: HyAcademyPalette.accent, size: 45),
                            SizedBox(height: 4),
                            Text('صورة إعلانية',
                                style: TextStyle(
                                    color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: HyAcademyPalette.accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child:  Text(
                      'إعلان مميز 📢',
                      style: TextStyle(
                          color: HyAcademyPalette.onAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text('إعلان برعاية المتجر',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HyAcademyPalette.textPrimary)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 32,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isInstagram ? HyAcademyPalette.brandPurple : HyAcademyPalette.accent,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () async {
                            final uri = Uri.parse(url);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          },
                          child: Text(isInstagram ? 'زيارة انستغرام' : 'مشاهدة الإعلان',
                              style:  TextStyle(fontSize: 11, color: HyAcademyPalette.ivory)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 32,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          side:  BorderSide(color: HyAcademyPalette.textMuted),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon:  Icon(Icons.stop_rounded, size: 16, color: HyAcademyPalette.textSecondary),
                        label:  Text('إيقاف',
                            style: TextStyle(fontSize: 11, color: HyAcademyPalette.textSecondary)),
                        onPressed: _closeAd,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProductDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  final String userName;
  final String userPhone;
  final String userUid;
  final bool isAdmin;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.userName,
    required this.userPhone,
    required this.userUid,
    required this.isAdmin,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int quantity = 1;
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _recipientPhoneController = TextEditingController();

  void _orderViaWhatsApp() async {
    String recipientPhone = _recipientPhoneController.text.trim();
    String location = _locationController.text.trim();

    if (recipientPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رقم هاتف المستلم لإتمام الطلب')),
      );
      return;
    }
    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال مكان التوصيل أو الجامعة بالتفصيل')),
      );
      return;
    }

    int priceNum = widget.product['priceNum'] ?? 0;
    int totalPrice = priceNum * quantity;
    String currency = widget.product['currency'] ?? 'ل.س';

    DocumentSnapshot settingsDoc =
        await FirebaseFirestore.instance.collection('settings').doc('app_config').get();
    String activeWhatsApp = '963967834966';
    if (settingsDoc.exists && settingsDoc.data() != null) {
      var data = settingsDoc.data() as Map<String, dynamic>;
      if (data['whatsapp'] != null && data['whatsapp'].toString().isNotEmpty) {
        activeWhatsApp = data['whatsapp'];
      }
    }

    String orderMsg =
        '📦 طلب منتج من hy Academy\n• المنتج: ${widget.product['title']}\n• العدد: $quantity قطع\n• السعر الإجمالي: $totalPrice $currency\n• اسم الزبون: ${widget.userName}\n• هاتف المستلم: $recipientPhone\n• مكان التوصيل/الجامعة: $location';

    String waUrl = 'https://wa.me/$activeWhatsApp?text=${Uri.encodeComponent(orderMsg)}';
    final uri = Uri.parse(waUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not launch WhatsApp URL: $waUrl');
    }

    addAppNotification(
      targetUserName: widget.userName,
      title: 'تم إرسال طلب المتجر بنجاح 🛒',
      message: 'تم إرسال طلب (${widget.product['title']}) عبر واتساب للإدارة.',
      icon: Icons.shopping_bag_rounded,
      iconColor: HyAcademyPalette.accent,
    );

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم توجيهك إلى واتساب لإتمام الطلب بنجاح!')),
    );
  }

  void _editProduct() async {
    final titleCtrl = TextEditingController(text: widget.product['title'] ?? '');
    final priceCtrl = TextEditingController(text: (widget.product['priceNum'] ?? 0).toString());
    final descCtrl = TextEditingController(text: widget.product['description'] ?? '');
    final categoryCtrl = TextEditingController(text: widget.product['category'] ?? '');
    String colName = widget.product['isBundle'] == true ? 'bundles' : 'products';
    String imageUrl = widget.product['image'] ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.card,
        title:  Text('تعديل المنتج', style: TextStyle(color: HyAcademyPalette.textPrimary)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: titleCtrl,
                  decoration:  InputDecoration(
                      labelText: 'اسم المنتج',
                      labelStyle: TextStyle(color: HyAcademyPalette.textSecondary),
                      enabledBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.accent)),
                      focusedBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.error)))),
              const SizedBox(height: 10),
              TextField(
                  controller: priceCtrl,
                  decoration:  InputDecoration(
                      labelText: 'السعر',
                      labelStyle: TextStyle(color: HyAcademyPalette.textSecondary),
                      enabledBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.accent)),
                      focusedBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.error))),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 10),
              TextField(
                  controller: categoryCtrl,
                  decoration:  InputDecoration(
                      labelText: 'القسم',
                      labelStyle: TextStyle(color: HyAcademyPalette.textSecondary),
                      enabledBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.accent)),
                      focusedBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.error)))),
              const SizedBox(height: 10),
              TextField(
                  controller: descCtrl,
                  decoration:  InputDecoration(
                      labelText: 'الوصف',
                      labelStyle: TextStyle(color: HyAcademyPalette.textSecondary),
                      enabledBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.accent)),
                      focusedBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: HyAcademyPalette.error))),
                  maxLines: 2),
              const SizedBox(height: 10),
              Text(imageUrl.isNotEmpty ? 'الصورة الحالية: $imageUrl' : 'لا توجد صورة',
                  style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child:  Text('إلغاء', style: TextStyle(color: HyAcademyPalette.textMuted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
            onPressed: () async {
              int priceNum = int.tryParse(priceCtrl.text.trim()) ?? 0;
              String currency = widget.product['currency'] ?? 'ل.س';
              String priceStr = '$priceNum $currency';
              await FirebaseFirestore.instance
                  .collection(colName)
                  .doc(widget.product['id'])
                  .update({
                'title': titleCtrl.text.trim(),
                'price': priceStr,
                'priceNum': priceNum,
                'category': categoryCtrl.text.trim(),
                'description': descCtrl.text.trim(),
              });
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('تم تحديث المنتج بنجاح ✅')));
            },
            child:  Text('حفظ', style: TextStyle(color: HyAcademyPalette.onAccent)),
          ),
        ],
      ),
    );
  }

  void _deleteProduct() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.card,
        title: const Text('حذف المنتج'),
        content: const Text('هل أنت متأكد من حذف هذا المنتج نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تراجع')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
            onPressed: () async {
              String colName = widget.product['isBundle'] == true ? 'bundles' : 'products';
              await FirebaseFirestore.instance
                  .collection(colName)
                  .doc(widget.product['id'])
                  .delete();
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('تم حذف المنتج/العرض بنجاح')));
            },
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isFav = globalFavorites.contains(widget.product['id']);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product['title'] ?? 'تفاصيل المنتج'),
        actions: [
          if (widget.isAdmin)
            IconButton(
              icon:  Icon(Icons.edit_rounded, color: HyAcademyPalette.accent),
              onPressed: _editProduct,
              tooltip: 'تعديل المنتج',
            ),
          if (widget.isAdmin)
            IconButton(
              icon:  Icon(Icons.delete_forever_rounded, color: HyAcademyPalette.error),
              onPressed: _deleteProduct,
              tooltip: 'حذف المنتج',
            ),
          IconButton(
            icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: HyAcademyPalette.error),
            onPressed: () {
              setState(() {
                if (isFav) {
                  globalFavorites.remove(widget.product['id']);
                } else {
                  globalFavorites.add(widget.product['id']);
                }
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: CachedNetworkImage(
                  imageUrl: widget.product['image'] ?? '',
                  height: 250,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  memCacheWidth: 600,
                  memCacheHeight: 600,
                  errorWidget: (context, url, error) => Container(
                    height: 250,
                    color: HyAcademyPalette.surface,
                    child:  Center(
                        child: Icon(Icons.broken_image, size: 50, color: HyAcademyPalette.textMuted)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.product['title'] ?? '',
                    style:  TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w900, color: HyAcademyPalette.textPrimary),
                  ),
                ),
                Text(
                  widget.product['price'] ?? '',
                  style:  TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900, color: HyAcademyPalette.accent),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Chip(
              label: Text('القسم: ${widget.product['category'] ?? 'عام'}',
                  style:  TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
              backgroundColor: HyAcademyPalette.accent.withValues(alpha: 0.15),
            ),
            const SizedBox(height: 16),
             Text('تفاصيل المنتج:',
                style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: HyAcademyPalette.textSecondary)),
            const SizedBox(height: 6),
            Text(
              (widget.product['description'] ?? '').toString().isNotEmpty
                  ? widget.product['description']
                  : 'لا توجد تفاصيل إضافية متاحة لهذا المنتج حالياً.',
              style:  TextStyle(fontSize: 14, color: HyAcademyPalette.textSecondary, height: 1.5),
            ),
             Divider(color: HyAcademyPalette.divider, height: 35),
             Text('تحديد عدد القطع:',
                style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (quantity > 1) setState(() => quantity--);
                  },
                  icon:  Icon(Icons.remove_circle, color: HyAcademyPalette.accent, size: 32),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                      color: HyAcademyPalette.card, borderRadius: BorderRadius.circular(12)),
                  child: Text('$quantity',
                      style:  TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold, color: HyAcademyPalette.textPrimary)),
                ),
                IconButton(
                  onPressed: () => setState(() => quantity++),
                  icon:  Icon(Icons.add_circle, color: HyAcademyPalette.accent, size: 32),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _recipientPhoneController,
              decoration:  InputDecoration(
                labelText: 'رقم هاتف المستلم (إجباري)',
                prefixIcon: Icon(Icons.phone_rounded, color: HyAcademyPalette.accent),
                filled: true,
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _locationController,
              decoration:  InputDecoration(
                labelText: 'مكان التوصيل أو الجامعة بالتفصيل',
                prefixIcon: Icon(Icons.location_on, color: HyAcademyPalette.accent),
                filled: true,
              ),
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.success),
                      onPressed: _orderViaWhatsApp,
                      icon:  Icon(Icons.chat, color: HyAcademyPalette.textPrimary),
                      label:  Text('طلب عبر واتساب 🛒',
                          style: TextStyle(
                              color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.w900, fontSize: 16)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.card),
                    onPressed: () {
                      globalCart.add({
                        'title': widget.product['title'],
                        'price': widget.product['price'],
                        'priceNum': widget.product['priceNum'] ?? 0,
                        'currency': widget.product['currency'] ?? 'ل.س',
                        'image': widget.product['image'],
                        'qty': quantity,
                      });
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('تمت إضافة المنتج إلى سلة المشتريات بنجاح 🛒')));
                    },
                    icon:  Icon(Icons.add_shopping_cart, color: HyAcademyPalette.accent),
                    label:  Text('إضافة للسلة', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// قسم الكورسات والمواد الجامعية
class CoursesAcademyTab extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;
  const CoursesAcademyTab({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userUid,
    required this.isAdmin,
    required this.adminPerms,
  });

  @override
  State<CoursesAcademyTab> createState() => _CoursesAcademyTabState();
}

class _CoursesAcademyTabState extends State<CoursesAcademyTab> {
  String? selectedUni;
  String? selectedCollege;

  // ignore: unused_element
  Future<void> _deleteCourse(String courseId, String courseTitle) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.card,
        title: const Text('حذف المقرر'),
        content: Text('هل أنت متأكد من حذف مقرر ($courseTitle) نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تراجع')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('courses').doc(courseId).delete();
              await _invalidateCatalogCaches();
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('تم حذف المقرر بنجاح')));
            },
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
  }

  void _showActivationDialog(Map<String, dynamic> course) {
    final codeController = TextEditingController();
    String coursePriceStr = course['price'] ?? '${course['priceNum'] ?? 25000} ل.س';
    String courseTitle = course['title'] ?? 'المقرر';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: HyAcademyPalette.surface,
          title: Text('تفعيل مادة: $courseTitle',
              style:  TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('السعر المطلوب: $coursePriceStr',
                    style:  TextStyle(
                        color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                 Text('لشراء كود التفعيل الفوري، تواصل مع الإدارة عبر واتساب:',
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.success),
                    icon:  Icon(Icons.chat, color: HyAcademyPalette.textPrimary),
                    label:  Text('شراء كود عبر الواتساب',
                        style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      const activeWhatsApp = '963967834966';
                      final university = (course['university'] ?? 'غير محددة').toString();
                      final college = (course['college'] ?? 'غير محددة').toString();
                      final message =
                          'أرغب بشراء الكورس/المادة: $courseTitle\nالجامعة: $university\nالكلية: $college\nالسعر: $coursePriceStr\nأرجو تزويدي بكود التحقق والتفعيل.';
                      final uri = Uri.parse(
                        'https://wa.me/$activeWhatsApp?text=${Uri.encodeComponent(message)}',
                      );
                      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                      if (!opened && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تعذر فتح واتساب. تأكد من تثبيته أو افتح الرقم +963967834966 يدوياً.')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    await Clipboard.setData(const ClipboardData(text: '+963967834966'));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ رقم الواتساب بنجاح')));
                  },
                  child: RichText(
                    text:  TextSpan(
                      style: TextStyle(
                          color: HyAcademyPalette.accent,
                          fontSize: 13,
                          decoration: TextDecoration.underline),
                      children: [
                        TextSpan(
                            text: 'لحل المشاكل في الشراء او طلب الكود يدويا تواصل مع الادارة عبر واتس اب '),
                        TextSpan(
                            text: '+963967834966', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                 Divider(color: HyAcademyPalette.divider, height: 25),
                 Text('أدخل كود التفعيل الذي استلمته من الإدارة:',
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                TextField(
                  controller: codeController,
                  decoration: const InputDecoration(hintText: 'أدخل كود التفعيل...', filled: true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                String enteredCode = codeController.text.trim();
                if (enteredCode.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('الرجاء إدخال كود التفعيل')));
                  return;
                }

                // 1. البحث أولاً في المجموعة المستقلة course_codes
                DocumentSnapshot? codeDoc;
                bool foundInExternal = false;

                try {
                  final doc = await FirebaseFirestore.instance
                      .collection('course_codes')
                      .doc(enteredCode)
                      .get();
                  if (doc.exists) {
                    final cData = doc.data() ?? <String, dynamic>{};
                    if ((cData['code'] ?? doc.id).toString().trim() == enteredCode &&
                        (cData['courseId'] ?? '').toString() == course['id'].toString()) {
                      codeDoc = doc;
                      if (cData['isUsed'] != true && cData['isDisabled'] != true) {
                        foundInExternal = true;
                      }
                    }
                  }
                } catch (e) {
                  debugPrint('Error querying course_codes: $e');
                }

                // 2. الاحتياط: البحث في مصفوفة codes المدمجة
                var rawCodes = course['codes'] as List? ?? [];
                var codesList = rawCodes.map((c) => Map<String, dynamic>.from(c as Map)).toList();
                int matchedIndex = -1;

                if (!foundInExternal) {
                  for (int i = 0; i < codesList.length; i++) {
                    String dbCode = (codesList[i]['code'] ?? '').toString().trim();
                    bool isUsed = codesList[i]['isUsed'] == true;
                    bool isDisabled = codesList[i]['isDisabled'] == true;
                    if (dbCode == enteredCode && !isUsed && !isDisabled) {
                      matchedIndex = i;
                      break;
                    }
                  }
                }

                bool isValid = foundInExternal || matchedIndex != -1;

                if (isValid) {
                  final previousUnlocks = Map<String, dynamic>.from(
                      (course['unlockedUsers'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
                  final rawOptimisticDuration = foundInExternal
                      ? ((codeDoc?.data() is Map) ? (codeDoc!.data() as Map)['durationDays'] : null)
                      : (matchedIndex >= 0 ? codesList[matchedIndex]['durationDays'] : null);
                  final optimisticDurationDays = rawOptimisticDuration is num
                      ? rawOptimisticDuration.toInt() : 120;
                  final optimisticUnlocks = Map<String, dynamic>.from(previousUnlocks);
                  optimisticUnlocks[widget.userUid] = {
                    'name': widget.userName,
                    'activatedAt': DateTime.now().toIso8601String(),
                    'durationDays': optimisticDurationDays,
                    'code': enteredCode,
                  };
                  course['unlockedUsers'] = optimisticUnlocks;
                  if (context.mounted) Navigator.pop(context);
                  if (mounted) setState(() {});
                  final optimisticCacheFuture = (() async {
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots[course['id'].toString()] = {
                        ...Map<String, dynamic>.from(optimisticUnlocks[widget.userUid] as Map),
                        'pending': true,
                      };
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                    } catch (cacheError) {
                      debugPrint('Optimistic activation cache write failed: $cacheError');
                    }
                  })();
                  try {
                    final firestore = FirebaseFirestore.instance;
                    final courseRef = firestore.collection('courses').doc(course['id'].toString());
                    final saleRef = firestore.collection('sales_log').doc();
                    final externalCodeRef = foundInExternal ? codeDoc?.reference : null;
                    if (foundInExternal && externalCodeRef == null) {
                      throw StateError('تعذر تحديد مستند كود التفعيل الخارجي.');
                    }
                    int activatedDurationDays = 120;
                    await firestore.runTransaction((transaction) async {
                      final courseSnapshot = await transaction.get(courseRef);
                      if (!courseSnapshot.exists) throw StateError('الكورس غير موجود.');
                      final freshCourse = Map<String, dynamic>.from(courseSnapshot.data()!);
                      var durationDays = 120;
                      final courseUpdates = <String, dynamic>{};
                      if (externalCodeRef != null) {
                        final codeSnapshot = await transaction.get(externalCodeRef);
                        if (!codeSnapshot.exists) throw StateError('كود التفعيل غير موجود.');
                        final codeData = codeSnapshot.data() as Map<String, dynamic>;
                        if ((codeData['code'] ?? '').toString().trim() != enteredCode ||
                            (codeData['courseId'] ?? '').toString() != course['id'].toString() ||
                            codeData['isUsed'] == true || codeData['isDisabled'] == true) {
                          throw StateError('الكود مستخدم أو معطل أو غير صالح لهذا الكورس.');
                        }
                        final rawDuration = codeData['durationDays'];
                        durationDays = rawDuration is num ? rawDuration.toInt() : 120;
                        transaction.update(externalCodeRef, {
                          'isUsed': true, 'usedBy': widget.userName,
                          'userUid': widget.userUid, 'usedAt': FieldValue.serverTimestamp(),
                        });
                      } else {
                        final rawCodes = freshCourse['codes'] as List? ?? [];
                        final codes = rawCodes.map((item) => Map<String, dynamic>.from(item as Map)).toList();
                        final codeIndex = codes.indexWhere((item) =>
                            (item['code'] ?? '').toString().trim() == enteredCode &&
                            item['isUsed'] != true && item['isDisabled'] != true);
                        if (codeIndex < 0) throw StateError('الكود مستخدم أو معطل أو غير صالح.');
                        final rawDuration = codes[codeIndex]['durationDays'];
                        durationDays = rawDuration is num ? rawDuration.toInt() : 120;
                        codes[codeIndex]['isUsed'] = true;
                        codes[codeIndex]['usedBy'] = widget.userName;
                        codes[codeIndex]['userUid'] = widget.userUid;
                        codes[codeIndex]['usedAt'] = DateTime.now().toIso8601String();
                        courseUpdates['codes'] = codes;
                      }
                      activatedDurationDays = durationDays;
                      courseUpdates['unlockedUsers.${widget.userUid}'] = {
                          'name': widget.userName,
                          'activatedAt': FieldValue.serverTimestamp(),
                          'durationDays': durationDays,
                          'code': enteredCode,
                        };
                      transaction.update(courseRef, courseUpdates);
                      transaction.set(saleRef, {
                        'courseTitle': courseTitle, 'university': (freshCourse['university'] ?? 'عام'), 'college': (freshCourse['college'] ?? 'عام'),
                        'price': coursePriceStr, 'userName': widget.userName,
                        'userUid': widget.userUid, 'codeUsed': enteredCode,
                        'purchasedAt': FieldValue.serverTimestamp(),
                      });
                    });
                    await optimisticCacheFuture;
                    // The transaction is the authoritative verification. Reflect the
                    // successful unlock in the in-memory card immediately, then persist.
                    final localUnlocks = Map<String, dynamic>.from(
                        (course['unlockedUsers'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
                    localUnlocks[widget.userUid] = {
                      'name': widget.userName,
                      'activatedAt': DateTime.now().toIso8601String(),
                      'durationDays': activatedDurationDays,
                      'code': enteredCode,
                    };
                    course['unlockedUsers'] = localUnlocks;
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots[course['id'].toString()] = {
                        'name': widget.userName,
                        'activatedAt': DateTime.now().toIso8601String(),
                        'durationDays': activatedDurationDays,
                        'code': enteredCode,
                        'pending': false,
                      };
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                      final key = 'activated_courses_${widget.userUid}';
                      final active = prefs.getStringList(key) ?? <String>[];
                      if (!active.contains(course['id'].toString())) {
                        active.add(course['id'].toString());
                        await prefs.setStringList(key, active);
                      }
                    } catch (e) { debugPrint('Activation cache error: $e'); }
                    if (!mounted) return;
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('تم تفعيل المقرر بنجاح! 🎉')),
                    );
                    if (mounted) setState(() {});
                  } catch (e, st) {
                    debugPrint('Activation transaction failed: $e\n$st');
                    await optimisticCacheFuture;
                    course['unlockedUsers'] = previousUnlocks;
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots.remove(course['id'].toString());
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                      final activeKey = 'activated_courses_${widget.userUid}';
                      final activeIds = prefs.getStringList(activeKey) ?? <String>[];
                      activeIds.remove(course['id'].toString());
                      await prefs.setStringList(activeKey, activeIds);
                    } catch (rollbackError) {
                      debugPrint('Activation rollback cache failed: $rollbackError');
                    }
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(content: Text('تعذر تفعيل الاشتراك، تمت إعادة حالة القفل: $e')),
                    );
                  }
                } else {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('كود التفعيل غير صحيح أو مستخدم مسبقاً أو معطل'),
                  ));
                }
              },
              child: const Text('تفعيل المقرر'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (selectedUni == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('اختر الجامعة السورية:',
                style: TextStyle(
                    color: HyAcademyPalette.accent, fontSize: 20, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: globalUniversities.length,
              itemBuilder: (context, index) {
                String uni = globalUniversities[index];

                return GestureDetector(
                  onTap: () => setState(() => selectedUni = uni),
                  child: Container(
                    decoration: BoxDecoration(
                      color: HyAcademyPalette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: HyAcademyPalette.accent.withValues(alpha: 0.6), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius:
                                const BorderRadius.vertical(top: Radius.circular(18)),
                            child: Image.asset(
                              'assets/images/university.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Image.asset('assets/icon/icon.jpg', fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            uni,
                            style:  TextStyle(
                                color: HyAcademyPalette.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    if (selectedCollege == null) {
      List<String> colleges = universityColleges[selectedUni] ?? <String>[];
      if (colleges.isEmpty) {
        return Column(children: [
          ListTile(
            leading:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.accent),
            title: Text('كليات $selectedUni'),
            onTap: () => setState(() => selectedUni = null),
          ),
           Expanded(child: Center(child: Text(
            'لا توجد كليات مسجلة لهذه الجامعة حالياً. يمكن للأدمن إضافتها من إدارة الجامعات.',
            textAlign: TextAlign.center, style: TextStyle(color: HyAcademyPalette.textMuted),
          ))),
        ]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                IconButton(
                  icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.accent),
                  onPressed: () => setState(() => selectedUni = null),
                ),
                Expanded(
                  child: Text('كليات $selectedUni:',
                      style:  TextStyle(
                          color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: colleges.length,
              itemBuilder: (context, index) {
                String college = colleges[index];

                return GestureDetector(
                  onTap: () => setState(() => selectedCollege = college),
                  child: Container(
                    decoration: BoxDecoration(
                      color: HyAcademyPalette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius:
                                const BorderRadius.vertical(top: Radius.circular(18)),
                            child: Image.asset(
                              'assets/images/university.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Image.asset('assets/icon/icon.jpg', fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            college,
                            style:  TextStyle(
                                color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              IconButton(
                icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.accent),
                onPressed: () => setState(() => selectedCollege = null),
              ),
              Expanded(
                child: Text('مقررات $selectedCollege ($selectedUni):',
                    style:  TextStyle(
                        color: HyAcademyPalette.accent, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _PaginatedCoursesGrid(
            selectedUni: selectedUni!,
            selectedCollege: selectedCollege,
            userName: widget.userName,
            userUid: widget.userUid,
            isAdmin: widget.isAdmin,
            adminPerms: widget.adminPerms,
            onActivationTap: _showActivationDialog,
          ),
        ),
      ],
    );
  }
}

/// قسم الدورات التدريبية لسوق العمل (يعمل بنفس نظام قسم الكورسات والمواد الجامعية تماماً)
class LaborMarketTrainingTab extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;

  const LaborMarketTrainingTab({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userUid,
    required this.isAdmin,
    required this.adminPerms,
  });

  @override
  State<LaborMarketTrainingTab> createState() => _LaborMarketTrainingTabState();
}

class _LaborMarketTrainingTabState extends State<LaborMarketTrainingTab> {
  String? selectedCategory;
  String? selectedSubCategory;
  final TextEditingController _categorySearchController = TextEditingController();
  String _categorySearch = '';
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _trainingCategoriesStream;

  @override
  void initState() {
    super.initState();
    _trainingCategoriesStream = FirebaseFirestore.instance
        .collection('training_categories')
        .orderBy('name')
        .limit(100)
        .snapshots();
  }

  @override
  void dispose() {
    _categorySearchController.dispose();
    super.dispose();
  }

  // ignore: unused_element
  Future<void> _deleteTrainingCourse(String courseId, String courseTitle) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.card,
        title: const Text('حذف الدورة التدريبية'),
        content: Text('هل أنت متأكد من حذف دورة ($courseTitle) نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تراجع')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('training_courses')
                  .doc(courseId)
                  .delete();
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('تم حذف الدورة التدريبية بنجاح')));
            },
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
  }

  void _showTrainingActivationDialog(Map<String, dynamic> course) {
    final codeController = TextEditingController();
    String coursePriceStr = course['price'] ?? '${course['priceNum'] ?? 25000} ل.س';
    String courseTitle = course['title'] ?? 'الدورة التدريبية';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: HyAcademyPalette.surface,
          title: Text('تفعيل دورة: $courseTitle',
              style:  TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('السعر المطلوب: $coursePriceStr',
                    style:  TextStyle(
                        color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                 Text('لشراء كود التفعيل الفوري، تواصل مع الإدارة عبر واتساب:',
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.success),
                    icon:  Icon(Icons.chat, color: HyAcademyPalette.textPrimary),
                    label:  Text('شراء كود عبر الواتساب',
                        style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      const activeWhatsApp = '963967834966';
                      final category = (course['category'] ?? 'دورات تدريبية').toString();
                      final subCategory = (course['subCategory'] ?? 'عام').toString();
                      final message =
                          'أرغب بشراء الدورة: $courseTitle\nالتصنيف: $category\nالتخصص: $subCategory\nالسعر: $coursePriceStr\nأرجو تزويدي بكود التحقق والتفعيل.';
                      final uri = Uri.parse(
                        'https://wa.me/$activeWhatsApp?text=${Uri.encodeComponent(message)}',
                      );
                      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                      if (!opened && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تعذر فتح واتساب. تأكد من تثبيته أو افتح الرقم +963967834966 يدوياً.')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    await Clipboard.setData(const ClipboardData(text: '+963967834966'));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ رقم الواتساب بنجاح')));
                  },
                  child: RichText(
                    text:  TextSpan(
                      style: TextStyle(
                          color: HyAcademyPalette.accent,
                          fontSize: 13,
                          decoration: TextDecoration.underline),
                      children: [
                        TextSpan(
                            text:
                                'لحل المشاكل في الشراء او طلب الكود يدويا تواصل مع الادارة عبر واتس اب '),
                        TextSpan(
                            text: '+963967834966', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                 Divider(color: HyAcademyPalette.divider, height: 25),
                 Text('أدخل كود التفعيل الذي استلمته من الإدارة:',
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                TextField(
                  controller: codeController,
                  decoration: const InputDecoration(hintText: 'أدخل كود التفعيل...', filled: true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                String enteredCode = codeController.text.trim();
                if (enteredCode.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('الرجاء إدخال كود التفعيل')));
                  return;
                }

                // 1. البحث أولاً في المجموعة المستقلة training_codes
                DocumentSnapshot? codeDoc;
                bool foundInExternal = false;

                try {
                  final doc = await FirebaseFirestore.instance
                      .collection('training_codes')
                      .doc(enteredCode)
                      .get();
                  if (doc.exists) {
                    final cData = doc.data() ?? <String, dynamic>{};
                    if ((cData['code'] ?? doc.id).toString().trim() == enteredCode &&
                        (cData['courseId'] ?? '').toString() == course['id'].toString()) {
                      codeDoc = doc;
                      if (cData['isUsed'] != true && cData['isDisabled'] != true) {
                        foundInExternal = true;
                      }
                    }
                  }
                } catch (e) {
                  debugPrint('Error querying training_codes: $e');
                }

                // 2. الاحتياط: البحث في مصفوفة codes المدمجة
                var rawCodes = course['codes'] as List? ?? [];
                var codesList = rawCodes.map((c) => Map<String, dynamic>.from(c as Map)).toList();
                int matchedIndex = -1;

                if (!foundInExternal) {
                  for (int i = 0; i < codesList.length; i++) {
                    String dbCode = (codesList[i]['code'] ?? '').toString().trim();
                    bool isUsed = codesList[i]['isUsed'] == true;
                    bool isDisabled = codesList[i]['isDisabled'] == true;
                    if (dbCode == enteredCode && !isUsed && !isDisabled) {
                      matchedIndex = i;
                      break;
                    }
                  }
                }

                bool isValid = foundInExternal || matchedIndex != -1;

                if (isValid) {
                  final previousUnlocks = Map<String, dynamic>.from(
                      (course['unlockedUsers'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
                  final rawOptimisticDuration = foundInExternal
                      ? ((codeDoc?.data() is Map) ? (codeDoc!.data() as Map)['durationDays'] : null)
                      : (matchedIndex >= 0 ? codesList[matchedIndex]['durationDays'] : null);
                  final optimisticDurationDays = rawOptimisticDuration is num
                      ? rawOptimisticDuration.toInt() : 120;
                  final optimisticUnlocks = Map<String, dynamic>.from(previousUnlocks);
                  optimisticUnlocks[widget.userUid] = {
                    'name': widget.userName,
                    'activatedAt': DateTime.now().toIso8601String(),
                    'durationDays': optimisticDurationDays,
                    'code': enteredCode,
                  };
                  course['unlockedUsers'] = optimisticUnlocks;
                  if (context.mounted) Navigator.pop(context);
                  if (mounted) setState(() {});
                  final optimisticCacheFuture = (() async {
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots[course['id'].toString()] = {
                        ...Map<String, dynamic>.from(optimisticUnlocks[widget.userUid] as Map),
                        'pending': true,
                      };
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                    } catch (cacheError) {
                      debugPrint('Optimistic activation cache write failed: $cacheError');
                    }
                  })();
                  try {
                    final firestore = FirebaseFirestore.instance;
                    final courseRef = firestore.collection('training_courses').doc(course['id'].toString());
                    final saleRef = firestore.collection('sales_log').doc();
                    final externalCodeRef = foundInExternal ? codeDoc?.reference : null;
                    if (foundInExternal && externalCodeRef == null) {
                      throw StateError('تعذر تحديد مستند كود التفعيل الخارجي.');
                    }
                    int activatedDurationDays = 120;
                    await firestore.runTransaction((transaction) async {
                      final courseSnapshot = await transaction.get(courseRef);
                      if (!courseSnapshot.exists) throw StateError('الكورس غير موجود.');
                      final freshCourse = Map<String, dynamic>.from(courseSnapshot.data()!);
                      var durationDays = 120;
                      final courseUpdates = <String, dynamic>{};
                      if (externalCodeRef != null) {
                        final codeSnapshot = await transaction.get(externalCodeRef);
                        if (!codeSnapshot.exists) throw StateError('كود التفعيل غير موجود.');
                        final codeData = codeSnapshot.data() as Map<String, dynamic>;
                        if ((codeData['code'] ?? '').toString().trim() != enteredCode ||
                            (codeData['courseId'] ?? '').toString() != course['id'].toString() ||
                            codeData['isUsed'] == true || codeData['isDisabled'] == true) {
                          throw StateError('الكود مستخدم أو معطل أو غير صالح لهذا الكورس.');
                        }
                        final rawDuration = codeData['durationDays'];
                        durationDays = rawDuration is num ? rawDuration.toInt() : 120;
                        transaction.update(externalCodeRef, {
                          'isUsed': true, 'usedBy': widget.userName,
                          'userUid': widget.userUid, 'usedAt': FieldValue.serverTimestamp(),
                        });
                      } else {
                        final rawCodes = freshCourse['codes'] as List? ?? [];
                        final codes = rawCodes.map((item) => Map<String, dynamic>.from(item as Map)).toList();
                        final codeIndex = codes.indexWhere((item) =>
                            (item['code'] ?? '').toString().trim() == enteredCode &&
                            item['isUsed'] != true && item['isDisabled'] != true);
                        if (codeIndex < 0) throw StateError('الكود مستخدم أو معطل أو غير صالح.');
                        final rawDuration = codes[codeIndex]['durationDays'];
                        durationDays = rawDuration is num ? rawDuration.toInt() : 120;
                        codes[codeIndex]['isUsed'] = true;
                        codes[codeIndex]['usedBy'] = widget.userName;
                        codes[codeIndex]['userUid'] = widget.userUid;
                        codes[codeIndex]['usedAt'] = DateTime.now().toIso8601String();
                        courseUpdates['codes'] = codes;
                      }
                      activatedDurationDays = durationDays;
                      courseUpdates['unlockedUsers.${widget.userUid}'] = {
                          'name': widget.userName,
                          'activatedAt': FieldValue.serverTimestamp(),
                          'durationDays': durationDays,
                          'code': enteredCode,
                        };
                      transaction.update(courseRef, courseUpdates);
                      transaction.set(saleRef, {
                        'courseTitle': courseTitle, 'university': (freshCourse['category'] ?? 'دورات تدريبية'), 'college': (freshCourse['subCategory'] ?? 'سوق العمل'),
                        'price': coursePriceStr, 'userName': widget.userName,
                        'userUid': widget.userUid, 'codeUsed': enteredCode,
                        'purchasedAt': FieldValue.serverTimestamp(),
                      });
                    });
                    await optimisticCacheFuture;
                    // The transaction is the authoritative verification. Reflect the
                    // successful unlock in the in-memory card immediately, then persist.
                    final localUnlocks = Map<String, dynamic>.from(
                        (course['unlockedUsers'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
                    localUnlocks[widget.userUid] = {
                      'name': widget.userName,
                      'activatedAt': DateTime.now().toIso8601String(),
                      'durationDays': activatedDurationDays,
                      'code': enteredCode,
                    };
                    course['unlockedUsers'] = localUnlocks;
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots[course['id'].toString()] = {
                        'name': widget.userName,
                        'activatedAt': DateTime.now().toIso8601String(),
                        'durationDays': activatedDurationDays,
                        'code': enteredCode,
                        'pending': false,
                      };
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                      final key = 'activated_training_courses_${widget.userUid}';
                      final active = prefs.getStringList(key) ?? <String>[];
                      if (!active.contains(course['id'].toString())) {
                        active.add(course['id'].toString());
                        await prefs.setStringList(key, active);
                      }
                    } catch (e) { debugPrint('Activation cache error: $e'); }
                    if (!mounted) return;
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('تم تفعيل الدورة التدريبية بنجاح! 🎉')),
                    );
                    if (mounted) setState(() {});
                  } catch (e, st) {
                    debugPrint('Activation transaction failed: $e\n$st');
                    await optimisticCacheFuture;
                    course['unlockedUsers'] = previousUnlocks;
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      final snapshots = jsonDecode(prefs.getString('activation_snapshot_${widget.userUid}') ?? '{}') as Map<String, dynamic>;
                      snapshots.remove(course['id'].toString());
                      await prefs.setString('activation_snapshot_${widget.userUid}', jsonEncode(snapshots));
                      final activeKey = 'activated_training_courses_${widget.userUid}';
                      final activeIds = prefs.getStringList(activeKey) ?? <String>[];
                      activeIds.remove(course['id'].toString());
                      await prefs.setStringList(activeKey, activeIds);
                    } catch (rollbackError) {
                      debugPrint('Activation rollback cache failed: $rollbackError');
                    }
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(content: Text('تعذر تفعيل الاشتراك، تمت إعادة حالة القفل: $e')),
                    );
                  }
                } else {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('كود التفعيل غير صحيح أو مستخدم مسبقاً أو معطل'),
                  ));
                }
              },
              child: const Text('تفعيل الدورة'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // المستوى 1: اختيار المجال الرئيسي للدورات التدريبية
    if (selectedCategory == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('اختر مجال الدورات التدريبية لسوق العمل:',
                style: TextStyle(
                    color: HyAcademyPalette.accent, fontSize: 19, fontWeight: FontWeight.w900)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _categorySearchController,
              onChanged: (value) => setState(() => _categorySearch = value),
              style:  TextStyle(color: HyAcademyPalette.textPrimary),
              decoration: InputDecoration(
                hintText: 'ابحث عن مجال: عمارة، ديكور، أسنان...',
                prefixIcon:  Icon(Icons.search, color: HyAcademyPalette.accent),
                suffixIcon: _categorySearch.isEmpty ? null : IconButton(
                  icon:  Icon(Icons.close, color: HyAcademyPalette.textSecondary),
                  onPressed: () { _categorySearchController.clear(); setState(() => _categorySearch = ''); },
                ),
                filled: true,
                fillColor: HyAcademyPalette.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _trainingCategoriesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('تعذر جلب المجالات التدريبية: ${snapshot.error}',
                      textAlign: TextAlign.center, style:  TextStyle(color: HyAcademyPalette.warning)));
                }
                if (!snapshot.hasData) {
                  return  Center(
                      child: CircularProgressIndicator(color: HyAcademyPalette.accent));
                }
                final catDocs = snapshot.data!.docs;
                if (catDocs.isEmpty) {
                  return  Center(
                    child: Text('لا توجد مجالات تدريبية مضافة بعد',
                        style: TextStyle(color: HyAcademyPalette.textMuted)),
                  );
                }
                final filteredCatDocs = catDocs.where((doc) {
                  final data = doc.data();
                  return (data['name'] ?? '').toString().toLowerCase().contains(
                    _categorySearch.trim().toLowerCase(),
                  );
                }).toList();
                if (filteredCatDocs.isEmpty) {
                  return  Center(child: Text('لا توجد مجالات مطابقة للبحث', style: TextStyle(color: HyAcademyPalette.textMuted)));
                }
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: filteredCatDocs.length,
                  itemBuilder: (context, index) {
                    var data = filteredCatDocs[index].data();
                    String catName = data['name'] ?? '';
                    return GestureDetector(
                      onTap: () => setState(() => selectedCategory = catName),
                      child: Container(
                        decoration: BoxDecoration(
                          color: HyAcademyPalette.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: HyAcademyPalette.accent.withValues(alpha: 0.6), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius:
                                    const BorderRadius.vertical(top: Radius.circular(18)),
                                child: Image.asset(
                                  'assets/images/university.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Image.asset('assets/icon/icon.jpg', fit: BoxFit.cover),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                catName,
                                style:  TextStyle(
                                    color: HyAcademyPalette.textPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    // المستوى 2: اختيار التخصص الفرعي داخل المجال
    if (selectedSubCategory == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                IconButton(
                  icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.accent),
                  onPressed: () => setState(() => selectedCategory = null),
                ),
                Expanded(
                  child: Text('تخصصات $selectedCategory:',
                      style:  TextStyle(
                          color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('training_categories')
                  .where('name', isEqualTo: selectedCategory)
                  .limit(1)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('تعذر جلب التخصصات: ${snapshot.error}',
                      textAlign: TextAlign.center, style:  TextStyle(color: HyAcademyPalette.warning)));
                }
                if (!snapshot.hasData) {
                  return  Center(
                      child: CircularProgressIndicator(color: HyAcademyPalette.accent));
                }
                List<String> subCats = [];
                if (snapshot.data!.docs.isNotEmpty) {
                  var data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
                  subCats = List<String>.from(data['subCategories'] ?? []);
                }
                if (subCats.isEmpty) {
                  subCats = ['عام'];
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: subCats.length,
                  itemBuilder: (context, index) {
                    String sub = subCats[index];
                    return GestureDetector(
                      onTap: () => setState(() => selectedSubCategory = sub),
                      child: Container(
                        decoration: BoxDecoration(
                          color: HyAcademyPalette.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius:
                                    const BorderRadius.vertical(top: Radius.circular(18)),
                                child: Image.asset(
                                  'assets/images/university.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Image.asset('assets/icon/icon.jpg', fit: BoxFit.cover),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                sub,
                                style:  TextStyle(
                                    color: HyAcademyPalette.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    // المستوى 3: عرض الدورات التدريبية المقفلة/المفعلة بنفس آلية المواد الجامعية
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              IconButton(
                icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.accent),
                onPressed: () => setState(() => selectedSubCategory = null),
              ),
              Expanded(
                child: Text('دورات $selectedSubCategory ($selectedCategory):',
                    style:  TextStyle(
                        color: HyAcademyPalette.accent, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _PaginatedTrainingCoursesGrid(
            selectedCategory: selectedCategory!,
            selectedSubCategory: selectedSubCategory!,
            userName: widget.userName,
            userUid: widget.userUid,
            isAdmin: widget.isAdmin,
            adminPerms: widget.adminPerms,
            onActivationTap: _showTrainingActivationDialog,
          ),
        ),
      ],
    );
  }
}

class CoursePlayerScreen extends StatefulWidget {
  final Map<String, dynamic> course;
  final bool isAdmin;
  final String userUid;
  final String collection;
  final List<String> adminPerms;
  const CoursePlayerScreen({
    super.key,
    required this.course,
    required this.isAdmin,
    required this.userUid,
    required this.adminPerms,
    this.collection = 'courses',
  });

  @override
  State<CoursePlayerScreen> createState() => _CoursePlayerScreenState();
}

class _CoursePlayerScreenState extends State<CoursePlayerScreen> {
  /// شاشة تظهر عندما يُوقف الأدمن الاشتراك أو تنتهي مدته (إغلاق فوري).
  Widget _buildLockedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
             Icon(Icons.lock_rounded, color: HyAcademyPalette.accent, size: 64),
            const SizedBox(height: 16),
             Text(
              'تم إيقاف أو انتهاء صلاحية هذا الاشتراك',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: HyAcademyPalette.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
             Text(
              'لم يعد بإمكانك الوصول إلى محتوى هذا المقرر. يرجى التواصل مع الإدارة لإعادة التفعيل.',
              textAlign: TextAlign.center,
              style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: HyAcademyPalette.accent),
              icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.onAccent),
              label:  Text('العودة', style: TextStyle(color: HyAcademyPalette.onAccent)),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // الاستماع الحي لمستند المقرر من Firestore للتحقق الفوري من الاشتراك.
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(widget.collection)
          .doc(widget.course['id'])
          .snapshots(),
      builder: (context, snapshot) {
        Map<String, dynamic> liveCourse = widget.course;
        bool docMissing = false;
        if (snapshot.hasData) {
          if (snapshot.data!.exists) {
            liveCourse = snapshot.data!.data() as Map<String, dynamic>;
            liveCourse['id'] = snapshot.data!.id;
          } else {
            docMissing = true;
          }
        }

        bool isActive = widget.isAdmin;
        if (!widget.isAdmin) {
          var unlockedMap = liveCourse['unlockedUsers'] as Map?;
          var info = unlockedMap != null ? unlockedMap[widget.userUid] : null;
          isActive = !docMissing && isSubscriptionActive(info);
        }

        var lectures = liveCourse['lectures'] as List<dynamic>? ?? [];
        var coursePdfs = liveCourse['pdfs'] as List<dynamic>? ?? [];
        final courseUnlocks = liveCourse['unlockedUsers'] as Map?;
        final rawCourseAccess = courseUnlocks?[widget.userUid];
        final Map<String, dynamic>? courseAccessSnapshot = rawCourseAccess is Map
            ? _offlineSubscriptionSnapshot(rawCourseAccess)
            : null;

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(title: Text(liveCourse['title'] ?? 'المقرر التعليمي')),
              body: !isActive
                  ? _buildLockedView()
                  : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((liveCourse['description'] ?? '').toString().trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Card(
                          color: HyAcademyPalette.surface,
                          child: ExpansionTile(
                            leading:  Icon(Icons.info_outline, color: HyAcademyPalette.accent),
                            title:  Text('نبذة عن الكورس', style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                            iconColor: HyAcademyPalette.accent, collapsedIconColor: HyAcademyPalette.textSecondary,
                            children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Align(alignment: Alignment.centerRight, child: Text(liveCourse['description'].toString(), style:  TextStyle(color: HyAcademyPalette.textSecondary, height: 1.6))))],
                          ),
                        ),
                      ),
                     Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('قائمة المحاضرات والدروس الآمنة 📚',
                          style: TextStyle(
                              color: HyAcademyPalette.accent,
                              fontSize: 18,
                              fontWeight: FontWeight.w900)),
                    ),
                    if ((liveCourse['pdfUrl'] ?? '').toString().trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: HyAcademyPalette.card,
                            ),
                            icon:  Icon(Icons.download_for_offline, color: HyAcademyPalette.error),
                            label: const Text('تنزيل ملف PDF الرئيسي للمقرر'),
                            onPressed: () => _downloadLectureDocument(
                              context,
                              url: liveCourse['pdfUrl'].toString(),
                              userUid: widget.userUid,
                              category: OfflineDocumentService.pdfCategory,
                              fileName: '${(liveCourse['title'] ?? 'المقرر').toString()} - PDF الرئيسي.pdf',
                              courseId: (liveCourse['id'] ?? widget.course['id'] ?? '').toString(),
                              courseTitle: (liveCourse['title'] ?? 'المقرر').toString(),
                              lectureTitle: 'ملف PDF الرئيسي للمقرر',
                              section: widget.collection == 'training_courses' ? 'training' : 'university',
                              authorizationSnapshot: courseAccessSnapshot,
                            ),
                          ),
                        ),
                      ),
                     Divider(color: HyAcademyPalette.divider, height: 20),
                    Expanded(
                      child: lectures.isEmpty
                          ?  Center(
                              child: Text('لا توجد محاضرات مضافة لهذا المقرر بعد',
                                  style: TextStyle(color: HyAcademyPalette.textMuted)))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: lectures.length,
                              itemBuilder: (context, i) {
                                var lec = lectures[i];
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                      vertical: 6, horizontal: 4),
                                  decoration: BoxDecoration(
                                      color: HyAcademyPalette.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: HyAcademyPalette.surfaceVariant)),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                        backgroundColor:
                                            HyAcademyPalette.accent,
                                        child: Text('${i + 1}',
                                            style:  TextStyle(
                                                color: HyAcademyPalette.textPrimary,
                                                fontWeight: FontWeight.bold))),
                                    title: Text(lec['title'] ?? 'المحاضرة ${i + 1}',
                                        style:  TextStyle(
                                            color: HyAcademyPalette.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15)),
                                    subtitle:  Text(
                                        'اضغط للدخول إلى صفحة المحاضرة والفيديو وبنك الأسئلة 🎬',
                                        style: TextStyle(
                                            color: HyAcademyPalette.textMuted, fontSize: 11)),
                                    trailing:  Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        color: HyAcademyPalette.accent,
                                        size: 16),
onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                LectureDetailScreen(
                                              course: liveCourse,
                                              initialLectureIndex: i,
                                              isAdmin: widget.isAdmin,
                                              userUid: widget.userUid,
                                              adminPerms: widget.adminPerms,
                                              collection: widget.collection,
                                            ),
                                          ),
                                        );
                                      },
                                  ),
                                );
                              },
                            ),
                    ),
                    if (coursePdfs.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        color: HyAcademyPalette.surface,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             Text('قائمة الملفات الإضافية وبنك الأسئلة العام:',
                                style: TextStyle(
                                    color: HyAcademyPalette.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                            const SizedBox(height: 6),
                            ...coursePdfs.map((pdf) {
                              final fileName = (pdf['name'] ?? 'ملف PDF').toString();
                              final url = (pdf['url'] ?? '').toString();
                              final type = (pdf['type'] ?? '').toString().toLowerCase();
                              final isQuestionBank = type.contains('question') ||
                                  type.contains('bank') || fileName.contains('بنك الأسئلة');
                              return ListTile(
                                leading: Icon(
                                  isQuestionBank ? Icons.quiz_rounded : Icons.picture_as_pdf,
                                  color: isQuestionBank ? HyAcademyPalette.accent : HyAcademyPalette.error,
                                ),
                                title: Text(fileName,
                                    style:  TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 13)),
                                trailing: IconButton(
                                  tooltip: 'تنزيل مشفّر داخل التطبيق',
                                  icon:  Icon(Icons.download_for_offline, color: HyAcademyPalette.success),
                                  onPressed: url.trim().isEmpty
                                      ? null
                                      : () => _downloadLectureDocument(
                                            context,
                                            url: url,
                                            userUid: widget.userUid,
                                            category: isQuestionBank
                                                ? OfflineDocumentService.questionBankCategory
                                                : OfflineDocumentService.pdfCategory,
                                            fileName: fileName,
                                            courseId: (liveCourse['id'] ?? widget.course['id'] ?? '').toString(),
                                            courseTitle: (liveCourse['title'] ?? 'المقرر').toString(),
                                            lectureTitle: fileName,
                                            section: widget.collection == 'training_courses' ? 'training' : 'university',
                                            authorizationSnapshot: courseAccessSnapshot,
                                          ),
                                ),
                                onTap: url.trim().isEmpty
                                    ? null
                                    : () => _downloadLectureDocument(
                                          context,
                                          url: url,
                                          userUid: widget.userUid,
                                          category: isQuestionBank
                                              ? OfflineDocumentService.questionBankCategory
                                              : OfflineDocumentService.pdfCategory,
                                          fileName: fileName,
                                          courseId: (liveCourse['id'] ?? widget.course['id'] ?? '').toString(),
                                          courseTitle: (liveCourse['title'] ?? 'المقرر').toString(),
                                          lectureTitle: fileName,
                                          section: widget.collection == 'training_courses' ? 'training' : 'university',
                                          authorizationSnapshot: courseAccessSnapshot,
                                        ),
                              );
                            }),
                          ],
                        ),
                      ),
                  ],
                ),
            ),
          ],
        );
      },
    );
  }
}

class LectureDetailScreen extends StatefulWidget {
  final Map<String, dynamic> course;
  final int initialLectureIndex;
  final bool isAdmin;
  final String userUid;
  final String collection;
  final List<String> adminPerms;

  const LectureDetailScreen({
    super.key,
    required this.course,
    required this.initialLectureIndex,
    required this.isAdmin,
    required this.userUid,
    required this.adminPerms,
    this.collection = 'courses',
  });

  @override
  State<LectureDetailScreen> createState() => _LectureDetailScreenState();
}

class _LectureDetailScreenState extends State<LectureDetailScreen> {
  late int currentIndex;
  late List<dynamic> lectures;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialLectureIndex;
    lectures = widget.course['lectures'] ?? [];
  }

  bool _isActive(Map<String, dynamic>? course) {
    if (widget.isAdmin) return true;
    var unlockedMap = course?['unlockedUsers'] as Map?;
    var info = unlockedMap != null ? unlockedMap[widget.userUid] : null;
    return isSubscriptionActive(info);
  }

  Widget _buildLockedScaffold() {
    return Scaffold(
      appBar: AppBar(title: const Text('الاشتراك غير مفعّل')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
               Icon(Icons.lock_rounded, color: HyAcademyPalette.accent, size: 56),
              const SizedBox(height: 16),
               Text(
                'تم إيقاف أو انتهاء صلاحية هذا الاشتراك',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: HyAcademyPalette.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
               Text(
                'لم يعد بإمكانك الوصول إلى محتوى هذه المحاضرة. يرجى التواصل مع الإدارة لإعادة التفعيل.',
                textAlign: TextAlign.center,
                style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: HyAcademyPalette.accent),
                icon:  Icon(Icons.arrow_back_rounded, color: HyAcademyPalette.onAccent),
                label:  Text('العودة', style: TextStyle(color: HyAcademyPalette.onAccent)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // الاستماع الحي لمستند المقرر لإغلاق المحتوى فوراً عند تعطيل الأدمن أو انتهاء المدة.
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(widget.collection)
          .doc(widget.course['id'])
          .snapshots(),
      builder: (context, snapshot) {
        Map<String, dynamic>? liveCourse;
        if (snapshot.hasData && snapshot.data!.exists) {
          liveCourse = snapshot.data!.data() as Map<String, dynamic>;
          liveCourse['id'] = snapshot.data!.id;
        }

        final effectiveCourse = liveCourse ?? widget.course;
        bool active = widget.isAdmin || _isActive(effectiveCourse);
        // If Firestore later confirms the document was deleted, do not keep
        // an old local entitlement alive.
        if (snapshot.hasData && !snapshot.data!.exists && !widget.isAdmin) {
          active = false;
        }
        if (!active) return _buildLockedScaffold();

        return _buildLectureBody(effectiveCourse);
      },
    );
  }

  Widget _buildLectureBody(Map<String, dynamic> course) {
    lectures = course['lectures'] ?? [];
    if (currentIndex < 0 || currentIndex >= lectures.length) currentIndex = 0;
    var lec = lectures[currentIndex] ?? {};
    String title = lec['title'] ?? 'المحاضرة ${currentIndex + 1}';
    final videoGuid = (lec['videoGuid'] ?? '').toString();
    final mediaSection = widget.collection == 'training_courses' ? 'training' : 'university';
    final courseId = (course['id'] ?? widget.course['id'] ?? '').toString();
    final lectureUnlocks = course['unlockedUsers'] as Map?;
    final rawLectureAccess = lectureUnlocks?[widget.userUid];
    final Map<String, dynamic>? lectureAccessSnapshot = rawLectureAccess is Map
        ? _offlineSubscriptionSnapshot(rawLectureAccess)
        : null;
    String pdfUrl = lec['pdfUrl'] ?? lec['pdf'] ?? '';
    String questionBankUrl = lec['questionBankUrl'] ?? lec['questionBank'] ?? '';

    return Stack(
      children: [
        Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'المحاضرات المحفوظة دون إنترنت',
            icon: const Icon(Icons.download_for_offline_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => HyOfflineDownloadsScreen(userUid: widget.userUid, isAdmin: widget.isAdmin, adminPerms: widget.adminPerms),
            )),
          ),
          if (currentIndex > 0)
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
              tooltip: 'المحاضرة السابقة',
              onPressed: () => setState(() => currentIndex--),
            ),
          if (currentIndex < lectures.length - 1)
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
              tooltip: 'المحاضرة التالية',
              onPressed: () => setState(() => currentIndex++),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 280,
              child: videoGuid.isEmpty || courseId.isEmpty
                  ?  ColoredBox(
                      color: HyAcademyPalette.mediaBackdrop,
                      child: Center(child: Text('لم يتم رفع فيديو لهذه المحاضرة بعد',
                          textAlign: TextAlign.center, style: TextStyle(color: HyAcademyPalette.ivory))),
                    )
                  : BunnyCourseVideoPlayer(key: ValueKey('video_${widget.collection}_${courseId}_$videoGuid'), section: mediaSection, courseId: courseId, courseTitle: (course['title'] ?? widget.course['title'] ?? '').toString(), videoGuid: videoGuid, title: title, userUid: widget.userUid, isAdmin: widget.isAdmin, adminPerms: widget.adminPerms),
            ),
            if (mediaSection == 'training') ...[
              const SizedBox(height: 8),
               Text('ننصح بتنزيل المحاضرات مسبقاً لمشاهدتها دون إنترنت عند الحاجة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: HyAcademyPalette.accent, fontSize: 12)),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        currentIndex > 0 ? HyAcademyPalette.card : HyAcademyPalette.surfaceVariant,
                  ),
                  onPressed: currentIndex > 0 ? () => setState(() => currentIndex--) : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('المحاضرة السابقة', style: TextStyle(fontSize: 12)),
                ),
                Text('محاضرة ${currentIndex + 1} من ${lectures.length}',
                    style:  TextStyle(
                        color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: currentIndex < lectures.length - 1
                        ? HyAcademyPalette.card
                        : HyAcademyPalette.surfaceVariant,
                  ),
                  onPressed: currentIndex < lectures.length - 1
                      ? () => setState(() => currentIndex++)
                      : null,
                  label: const Text('التالية', style: TextStyle(fontSize: 12)),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                ),
              ],
            ),
             Divider(color: HyAcademyPalette.divider, height: 35),
             Text('مستلزمات المحاضرة والامتحانات 📚',
                style: TextStyle(
                    color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Card(
              color: HyAcademyPalette.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading:  Icon(Icons.picture_as_pdf_rounded, color: HyAcademyPalette.error, size: 32),
                title:  Text('ملف PDF للمحاضرة',
                    style: TextStyle(color: HyAcademyPalette.ivory, fontWeight: FontWeight.bold)),
                subtitle: Text(
                  pdfUrl.isNotEmpty
                      ? 'نزّله ليعمل دون إنترنت — يفتح داخل التطبيق فقط'
                      : 'غير متوفر حالياً',
                  style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                ),
                trailing: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pdfUrl.isNotEmpty ? HyAcademyPalette.success : HyAcademyPalette.textMuted,
                  ),
                  onPressed: pdfUrl.isEmpty
                      ? null
                      : () => _downloadLectureDocument(
                            context,
                            url: pdfUrl,
                            userUid: widget.userUid,
                            category: OfflineDocumentService.pdfCategory,
                            fileName: '$title.pdf',
                            courseId: courseId,
                            courseTitle: (course['title'] ?? widget.course['title'] ?? 'كورس').toString(),
                            lectureTitle: title,
                            section: mediaSection,
                            authorizationSnapshot: lectureAccessSnapshot,
                          ),
                  icon: const Icon(Icons.download_for_offline_outlined),
                  label: const Text('تنزيل PDF'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: HyAcademyPalette.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading:  Icon(Icons.quiz_rounded, color: HyAcademyPalette.accent, size: 32),
                title:  Text('بنك الأسئلة ونماذج الامتحانات 📝',
                    style: TextStyle(color: HyAcademyPalette.ivory, fontWeight: FontWeight.bold)),
                subtitle: Text(
                  questionBankUrl.isNotEmpty
                      ? 'نزّله ليعمل دون إنترنت — يفتح داخل التطبيق فقط'
                      : 'غير متوفر حالياً',
                  style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                ),
                trailing: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: questionBankUrl.isNotEmpty ? HyAcademyPalette.mutedGold : HyAcademyPalette.textMuted,
                  ),
                  onPressed: questionBankUrl.isEmpty
                      ? null
                      : () => _downloadLectureDocument(
                            context,
                            url: questionBankUrl,
                            userUid: widget.userUid,
                            category: OfflineDocumentService.questionBankCategory,
                            fileName: '$title - بنك الأسئلة.pdf',
                            courseId: courseId,
                            courseTitle: (course['title'] ?? widget.course['title'] ?? 'كورس').toString(),
                            lectureTitle: title,
                            section: mediaSection,
                            authorizationSnapshot: lectureAccessSnapshot,
                          ),
                  icon: const Icon(Icons.download_for_offline_outlined),
                  label: const Text('تنزيل البنك'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ],
);
}
}

class BunnyCourseVideoPlayer extends StatefulWidget {
  final String section, courseId, courseTitle, videoGuid, title, userUid;
  final bool isAdmin;
  final List<String> adminPerms;

  const BunnyCourseVideoPlayer({
    super.key,
    required this.section,
    required this.courseId,
    required this.courseTitle,
    required this.videoGuid,
    required this.title,
    required this.userUid,
    required this.isAdmin,
    this.adminPerms = const <String>[],
  });

  @override
  State<BunnyCourseVideoPlayer> createState() => _BunnyCourseVideoPlayerState();
}

class _BunnyCourseVideoPlayerState extends State<BunnyCourseVideoPlayer> {
  final BunnyStreamService _bunny = BunnyStreamService();
  final OfflineVideoService _offline = OfflineVideoService();
  VideoPlayerController? _controller;
  String? _encryptedFilePath;
  String? _tempPlaybackPath;
  ProgressiveVideoCacheService? _progressiveCache;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _assetSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _courseSubscription;
  Timer? _remoteMediaValidationTimer;
  bool _loading = true;
  bool _downloading = false;
  bool _saved = false;
  bool _invalidating = false;
  CancelToken? _offlineDownloadCancelToken;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        shouldProtectScreenCaptures(
          isAdmin: widget.isAdmin,
          adminPerms: widget.adminPerms,
        )) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': true});
    }
    _initialize();
  }

  bool _isTransientNetworkFailure(Object error) {
    if (error is BunnyAdminInvocationException) return error.isTransient;
    if (error is TimeoutException) return true;
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 408 || status == 429 || (status != null && status >= 500)) {
        return true;
      }
      return error.response == null && const <DioExceptionType>{
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.connectionError,
      }.contains(error.type);
    }
    if (error is FirebaseException) {
      return const <String>{
        'unavailable',
        'deadline-exceeded',
        'network-request-failed',
        'cancelled',
      }.contains(error.code);
    }
    return false;
  }

  Future<Uri> _refreshMp4Url() async {
    final details = await _bunny.getPlaybackDetails(
      widget.videoGuid,
      validity: const Duration(hours: 1),
      format: 'mp4',
      userUid: widget.userUid,
    );
    return details.url;
  }

  Future<void> _initialize() async {
    try {
      if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) {
        if (kIsWeb) {
          final browserDownloads = await _offline.listAll(userUid: widget.userUid);
          _saved = browserDownloads.any((item) =>
              item['videoGuid'] == widget.videoGuid && item['section'] == widget.section);
        }
        final url = await _bunny.getPlaybackUrl(
          widget.videoGuid,
          userUid: widget.userUid,
          format: 'hls',
        );
        _controller = VideoPlayerController.networkUrl(
          url,
          formatHint: VideoFormat.hls,
        );
      } else {
      final savedItems = await _offline.listAll(userUid: widget.userUid);
      Map<String, dynamic>? localDownload;
      for (final item in savedItems) {
        if (item['videoGuid'] == widget.videoGuid && item['section'] == widget.section) {
          localDownload = item;
          break;
        }
      }

      BunnyPlaybackDetails? playback;
      Object? validationError;
      try {
        // Validate current asset/course/subscription before serving any old local
        // cache. A deleted video or removed lecture must not play stale bytes.
        playback = await _bunny
            .getPlaybackDetails(
              widget.videoGuid,
              validity: const Duration(hours: 1),
              format: 'mp4',
              userUid: widget.userUid,
            )
            .timeout(const Duration(seconds: 4));
      } catch (error) {
        validationError = error;
      }

      if (playback != null) {
        try {
          await _bunny
              .verifyRemoteMedia(playback.hlsCheckUrl)
              .timeout(const Duration(seconds: 10));
          _startRemoteMediaValidation(playback.hlsCheckUrl, playback.cacheVersion);
        } on BunnyMediaMissingException {
          await ProgressiveVideoCacheService().invalidate(widget.videoGuid);
          await _offline.deleteByGuidEverywhere(widget.videoGuid);
          rethrow;
        } catch (error) {
          if (_isTransientNetworkFailure(error)) {
            // A network outage must not destroy valid local playback bytes.
            validationError = error;
            playback = null;
          } else {
            rethrow;
          }
        }
      }

      if (playback == null &&
          validationError != null &&
          !_isTransientNetworkFailure(validationError)) {
        await _offline.deleteByGuidEverywhere(widget.videoGuid);
        await ProgressiveVideoCacheService().invalidate(widget.videoGuid);
        throw validationError;
      }

      if (playback != null) {
        _watchForRemoteInvalidation(playback.cacheVersion);
        final localVersion = (localDownload?['cacheVersion'] ?? '').toString();
        if (localDownload != null && localVersion == playback.cacheVersion) {
          _encryptedFilePath = localDownload['filePath'].toString();
          _saved = true;
          _tempPlaybackPath = await _offline.decryptForPlayback(_encryptedFilePath!);
          if (_invalidating) throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
          _controller = _offline.controllerForPlayback(_tempPlaybackPath!);
        } else {
          // Older explicit downloads without a revision are treated as stale;
          // the current asset revision is authoritative.
          if (localDownload != null) {
            await _offline.deleteByGuidEverywhere(widget.videoGuid);
          }
          final cache = ProgressiveVideoCacheService();
          try {
            final localUrl = await cache.open(
              videoGuid: widget.videoGuid,
              cacheVersion: playback.cacheVersion,
              sourceUrl: playback.url,
              refreshSource: _refreshMp4Url,
            );
            if (_invalidating) {
              await cache.close();
              throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
            }
            _progressiveCache = cache;
            _controller = VideoPlayerController.networkUrl(localUrl);
          } catch (cacheError) {
            if (_invalidating) {
              await cache.close();
              throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
            }
            final cachedVersion = await cache.existingCacheVersion(widget.videoGuid);
            final canUsePartialCache =
                _isTransientNetworkFailure(cacheError) &&
                cachedVersion != null &&
                cachedVersion == playback.cacheVersion;
            if (canUsePartialCache) {
              final localUrl = await cache.open(
                videoGuid: widget.videoGuid,
                cacheVersion: playback.cacheVersion,
              );
              if (_invalidating) {
                await cache.close();
                throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
              }
              _progressiveCache = cache;
              _controller = VideoPlayerController.networkUrl(localUrl);
            } else {
              await cache.close();
              debugPrint('Progressive MP4 cache unavailable; using HLS fallback: $cacheError');
              final hlsUrl = await _bunny.getPlaybackUrl(
                widget.videoGuid,
                userUid: widget.userUid,
                format: 'hls',
              );
              _controller = VideoPlayerController.networkUrl(
                hlsUrl,
                formatHint: VideoFormat.hls,
              );
            }
          }
        }
      } else {
        // Offline fallback is permitted only for transient network failures.
        if (localDownload != null) {
          final localVersion = (localDownload['cacheVersion'] ?? '').toString();
          _watchForRemoteInvalidation(localVersion);
          _encryptedFilePath = localDownload['filePath'].toString();
          _saved = true;
          _tempPlaybackPath = await _offline.decryptForPlayback(_encryptedFilePath!);
          if (_invalidating) throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
          _controller = _offline.controllerForPlayback(_tempPlaybackPath!);
        } else {
          final cache = ProgressiveVideoCacheService();
          final cachedVersion = await cache.existingCacheVersion(widget.videoGuid);
          if (cachedVersion == null || cachedVersion.isEmpty) {
            throw validationError ?? StateError('لا توجد نسخة فيديو متاحة دون اتصال');
          }
          _watchForRemoteInvalidation(cachedVersion);
          final localUrl = await cache.open(
            videoGuid: widget.videoGuid,
            cacheVersion: cachedVersion,
            refreshSource: _refreshMp4Url,
          );
          if (_invalidating) {
            await cache.close();
            throw StateError('تم إبطال نسخة الفيديو أثناء تجهيز التشغيل');
          }
          _progressiveCache = cache;
          _controller = VideoPlayerController.networkUrl(localUrl);
        }
      }
      }

      await _controller!.initialize().timeout(const Duration(seconds: 30));
      if (_invalidating) return;
      await _controller!.setLooping(false);
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      final controller = _controller;
      _controller = null;
      if (controller != null) await controller.dispose();
      final filePath = _tempPlaybackPath;
      _tempPlaybackPath = null;
      if (filePath != null) await _offline.deletePlaybackTemp(filePath);
      final cache = _progressiveCache;
      _progressiveCache = null;
      if (cache != null) await cache.close();
      if (mounted && !_invalidating) {
        setState(() {
          _loading = false;
          _error = 'تعذر تشغيل الفيديو: $error';
        });
      }
    }
  }

  void _startRemoteMediaValidation(Uri initialCheckUrl, String expectedCacheVersion) {
    _remoteMediaValidationTimer?.cancel();
    var checkUrl = initialCheckUrl;
    _remoteMediaValidationTimer = Timer.periodic(const Duration(minutes: 2), (timer) async {
      if (!mounted || _invalidating) {
        timer.cancel();
        return;
      }
      try {
        await _bunny.verifyRemoteMedia(checkUrl).timeout(const Duration(seconds: 10));
      } on BunnyMediaMissingException {
        await _invalidateAfterRemoteChange();
        timer.cancel();
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) {
          // Refresh the short-lived CDN token only when it expires. This avoids
          // extra Firestore reads on every health check.
          try {
            final refreshed = await _bunny.getPlaybackDetails(
              widget.videoGuid,
              validity: const Duration(hours: 1),
              format: 'mp4',
              userUid: widget.userUid,
            );
            if (refreshed.cacheVersion != expectedCacheVersion) {
              await _invalidateAfterRemoteChange();
              timer.cancel();
              return;
            }
            checkUrl = refreshed.hlsCheckUrl;
            await _bunny.verifyRemoteMedia(checkUrl).timeout(const Duration(seconds: 10));
          } on BunnyMediaMissingException {
            await _invalidateAfterRemoteChange();
            timer.cancel();
          } catch (refreshError) {
            if (!_isTransientNetworkFailure(refreshError)) {
              debugPrint('Remote Bunny media revalidation failed: $refreshError');
            }
          }
        } else if (!_isTransientNetworkFailure(error)) {
          debugPrint('Remote Bunny media check failed: $error');
        }
      } catch (error) {
        // Network errors do not invalidate cached files. The next interval can
        // retry; only a confirmed 404/410 or revision mismatch removes them.
        if (!_isTransientNetworkFailure(error)) {
          debugPrint('Remote Bunny media check failed: $error');
        }
      }
    });
  }

  void _watchForRemoteInvalidation(String expectedCacheVersion) {
    _assetSubscription?.cancel();
    _courseSubscription?.cancel();
    _assetSubscription = FirebaseFirestore.instance
        .collection('video_assets')
        .doc(widget.videoGuid)
        .snapshots(includeMetadataChanges: true)
        .listen((snapshot) {
      // Cached snapshots may be incomplete while offline. Only an authoritative
      // server snapshot may invalidate a previously saved video.
      if (snapshot.metadata.isFromCache) return;
      final latest = snapshot.data();
      final latestVersion = (latest?['cacheVersion'] ??
              latest?['updatedAt'] ??
              latest?['uploadedAt'] ??
              latest?['createdAt'] ??
              widget.videoGuid)
          .toString();
      if (!snapshot.exists || latestVersion != expectedCacheVersion) {
        unawaited(_invalidateAfterRemoteChange());
      }
    }, onError: (Object error) {
      debugPrint('Video cache validation listener error: $error');
    });

    final courseCollection =
        widget.section == 'training' ? 'training_courses' : 'courses';
    _courseSubscription = FirebaseFirestore.instance
        .collection(courseCollection)
        .doc(widget.courseId)
        .snapshots(includeMetadataChanges: true)
        .listen((snapshot) {
      if (snapshot.metadata.isFromCache) return;
      final courseData = snapshot.data();
      final lectures = courseData?['lectures'] as List? ?? const <dynamic>[];
      final videoStillLinked = lectures.any(
        (lecture) => lecture is Map &&
            (lecture['videoGuid'] ?? '').toString() == widget.videoGuid,
      );
      final unlocks = courseData?['unlockedUsers'] as Map? ?? const {};
      final activeUnlock = unlocks[widget.userUid] ??
          unlocks[FirebaseAuth.instance.currentUser?.uid];
      final accessStillActive =
          widget.isAdmin || isSubscriptionActive(activeUnlock);
      if (!snapshot.exists || !videoStillLinked || !accessStillActive) {
        unawaited(_invalidateAfterRemoteChange());
      }
    }, onError: (Object error) {
      debugPrint('Course playback cache validation listener error: $error');
    });
  }

  Future<void> _invalidateAfterRemoteChange() async {
    if (_invalidating) return;
    _invalidating = true;
    _remoteMediaValidationTimer?.cancel();
    _remoteMediaValidationTimer = null;
    _offlineDownloadCancelToken?.cancel('تم حذف الفيديو أو استبداله من الأدمن');
    _offlineDownloadCancelToken = null;
    await _progressiveCache?.invalidate(widget.videoGuid);
    await _progressiveCache?.close();
    _progressiveCache = null;
    await _offline.deleteByGuidEverywhere(widget.videoGuid);
    final controller = _controller;
    _controller = null;
    if (controller != null) await controller.dispose();
    final clearPlaybackFilePath = _tempPlaybackPath;
    _tempPlaybackPath = null;
    if (clearPlaybackFilePath != null) {
      await _offline.deletePlaybackTemp(clearPlaybackFilePath);
    }
    if (!mounted) return;
    setState(() {
      _saved = false;
      _error = 'تم حذف الفيديو أو استبداله من لوحة الأدمن أو Bunny. أعد فتح الكورس لتحديث المحاضرة.';
    });
  }

  Future<void> _download() async {
    if (_downloading || _saved) return;
    final cancelToken = CancelToken();
    _offlineDownloadCancelToken = cancelToken;
    setState(() {
      _downloading = true;
      _progress = 0;
    });
    try {
      final details = await _bunny.getPlaybackDetails(
        widget.videoGuid,
        validity: const Duration(hours: 1),
        format: 'mp4',
        userUid: widget.userUid,
      );
      if (kIsWeb) {
        // Browsers cannot write into an app-private filesystem. Trigger a native
        // browser download and persist its metadata in browser-backed storage.
        await web_download.downloadUrl(details.url.toString(), _safeBrowserFileName(widget.title, '.mp4'));
        await _offline.recordBrowserDownload(
          userUid: widget.userUid,
          videoGuid: widget.videoGuid,
          title: widget.title,
          section: widget.section,
          courseId: widget.courseId,
          courseTitle: widget.courseTitle,
          cacheVersion: details.cacheVersion,
          sourceUrl: details.url.toString(),
        );
      } else {
        _encryptedFilePath = await _offline.download(
          signedUrl: details.url,
          videoGuid: widget.videoGuid,
          title: widget.title,
          section: widget.section,
          courseId: widget.courseId,
          courseTitle: widget.courseTitle,
          cacheVersion: details.cacheVersion,
          cancelToken: cancelToken,
          refreshSignedUrl: () async {
            final latest = await _bunny.getPlaybackDetails(
              widget.videoGuid,
              validity: const Duration(hours: 1),
              format: 'mp4',
              userUid: widget.userUid,
            );
            if (latest.cacheVersion != details.cacheVersion) {
              throw StateError('تم استبدال الفيديو أثناء التنزيل؛ أعد المحاولة للنسخة الجديدة.');
            }
            return latest.url;
          },
          onProgress: (received, total) {
            if (!mounted || total <= 0) return;
            setState(() => _progress = (received / total).clamp(0.0, 1.0).toDouble());
          },
        );
      }
      _offlineDownloadCancelToken = null;
      if (mounted) {
        setState(() {
          _saved = true;
          _downloading = false;
          _progress = 1;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(kIsWeb
              ? 'بدأ تنزيل الفيديو في المتصفح، وأضيف إلى قائمة المنزلات.'
              : 'تم حفظ الفيديو مشفّراً داخل التطبيق')),
        );
      }
    } catch (error) {
      _offlineDownloadCancelToken = null;
      if (mounted) {
        setState(() => _downloading = false);
        final message = error is DioException && error.response?.statusCode == 404
            ? 'لم يعثر Bunny على ملف MP4 لهذا الفيديو. تحقق من تفعيل MP4 Fallback واكتمال معالجة الفيديو، ثم أعد المحاولة.'
            : error.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل التنزيل: $message')),
        );
      }
    }
  }

  Future<void> _openFullscreen() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || !mounted) return;
    final navigator = Navigator.of(context);
    try {
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if (!mounted || !navigator.mounted) return;
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _BunnyFullscreenPage(controller: controller, title: widget.title),
        ),
      );
    } finally {
      await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  Future<void> _seekBy(VideoPlayerController controller, Duration position, int seconds) async {
    final duration = controller.value.duration;
    var target = position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    await controller.seekTo(target);
  }

  @override
  void dispose() {
    _offlineDownloadCancelToken?.cancel('تم إغلاق مشغل الفيديو');
    _offlineDownloadCancelToken = null;
    _remoteMediaValidationTimer?.cancel();
    _remoteMediaValidationTimer = null;
    final assetSubscription = _assetSubscription;
    final courseSubscription = _courseSubscription;
    _assetSubscription = null;
    _courseSubscription = null;
    if (assetSubscription != null) unawaited(assetSubscription.cancel());
    if (courseSubscription != null) unawaited(courseSubscription.cancel());
    final filePath = _tempPlaybackPath;
    final controller = _controller;
    final progressive = _progressiveCache;
    if (controller != null) {
      unawaited(controller.dispose().whenComplete(() async {
        if (filePath != null) await _offline.deletePlaybackTemp(filePath);
        await progressive?.close();
      }));
    } else {
      if (filePath != null) unawaited(_offline.deletePlaybackTemp(filePath));
      if (progressive != null) unawaited(progressive.close());
    }
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        shouldProtectScreenCaptures(
          isAdmin: widget.isAdmin,
          adminPerms: widget.adminPerms,
        )) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': false});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_loading) {
      return const ColoredBox(
        color: HyAcademyPalette.mediaBackdrop,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || controller == null || !controller.value.isInitialized) {
      return ColoredBox(
        color: HyAcademyPalette.mediaBackdrop,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _error ?? 'الفيديو غير متاح',
              textAlign: TextAlign.center,
              style: TextStyle(color: HyAcademyPalette.ivory),
            ),
          ),
        ),
      );
    }

    return ColoredBox(
      color: HyAcademyPalette.mediaBackdrop,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
          ),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) => Column(
              children: [
                VideoProgressIndicator(
                  controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'رجوع 10 ثوانٍ',
                      onPressed: () => _seekBy(controller, value.position, -10),
                      icon: Icon(Icons.replay_10, color: HyAcademyPalette.ivory),
                    ),
                    IconButton(
                      onPressed: () => value.isPlaying ? controller.pause() : controller.play(),
                      icon: Icon(
                        value.isPlaying ? Icons.pause_circle : Icons.play_circle,
                        color: HyAcademyPalette.ivory,
                        size: 34,
                      ),
                    ),
                    IconButton(
                      tooltip: 'تقديم 10 ثوانٍ',
                      onPressed: () => _seekBy(controller, value.position, 10),
                      icon: Icon(Icons.forward_10, color: HyAcademyPalette.ivory),
                    ),
                    IconButton(
                      tooltip: 'ملء الشاشة والوضع الأفقي',
                      onPressed: _openFullscreen,
                      icon: Icon(Icons.fullscreen, color: HyAcademyPalette.ivory, size: 28),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!_saved)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 8, right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _downloading ? null : _download,
                      icon: const Icon(Icons.download),
                      label: Text(
                        _downloading
                            ? 'جاري التنزيل ${(100 * _progress.clamp(0.0, 1.0)).toStringAsFixed(0)}%'
                            : (kIsWeb ? 'تنزيل إلى المتصفح' : 'تحميل أوفلاين'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BunnyFullscreenPage extends StatelessWidget {
  final VideoPlayerController controller;
  final String title;

  const _BunnyFullscreenPage({required this.controller, required this.title});

  Future<void> _returnPortrait(BuildContext context) async {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HyAcademyPalette.mediaBackdrop,
      body: SafeArea(
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (context, value, _) => Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'عودة للوضع العمودي',
                    onPressed: () => _returnPortrait(context),
                    icon:  Icon(Icons.stay_current_portrait, color: HyAcademyPalette.ivory),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:  TextStyle(color: HyAcademyPalette.ivory, fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _returnPortrait(context),
                    icon:  Icon(Icons.screen_rotation, color: HyAcademyPalette.ivory),
                    label:  Text('عودة للوضع العمودي', style: TextStyle(color: HyAcademyPalette.ivory)),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio > 0
                        ? controller.value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
              VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'رجوع 10 ثوانٍ',
                    onPressed: () {
                      final target = value.position - const Duration(seconds: 10);
                      controller.seekTo(target < Duration.zero ? Duration.zero : target);
                    },
                    icon:  Icon(Icons.replay_10, color: HyAcademyPalette.ivory, size: 34),
                  ),
                  IconButton(
                    onPressed: () => value.isPlaying ? controller.pause() : controller.play(),
                    icon: Icon(
                      value.isPlaying ? Icons.pause_circle : Icons.play_circle,
                      color: HyAcademyPalette.ivory,
                      size: 42,
                    ),
                  ),
                  IconButton(
                    tooltip: 'تقديم 10 ثوانٍ',
                    onPressed: () {
                      var target = value.position + const Duration(seconds: 10);
                      if (value.duration > Duration.zero && target > value.duration) {
                        target = value.duration;
                      }
                      controller.seekTo(target);
                    },
                    icon:  Icon(Icons.forward_10, color: HyAcademyPalette.ivory, size: 34),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class HyOfflineDownloadsScreen extends StatefulWidget {
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;
  const HyOfflineDownloadsScreen({
    super.key,
    required this.userUid,
    required this.isAdmin,
    this.adminPerms = const <String>[],
  });

  @override
  State<HyOfflineDownloadsScreen> createState() => _HyOfflineDownloadsScreenState();
}

class _HyOfflineDownloadsScreenState extends State<HyOfflineDownloadsScreen> {
  final _offline = OfflineVideoService();
  final _documents = OfflineDocumentService();
  late Future<List<Map<String, dynamic>>> _groups;
  late Future<List<Map<String, dynamic>>> _pdfDocuments;
  late Future<List<Map<String, dynamic>>> _questionDocuments;
  final Map<String, Future<bool>> _documentAuthorization = {};

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        shouldProtectScreenCaptures(
          isAdmin: widget.isAdmin,
          adminPerms: widget.adminPerms,
        )) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': true});
    }
    _groups = _loadGroups();
    _pdfDocuments = _loadDocuments(OfflineDocumentService.pdfCategory);
    _questionDocuments = _loadDocuments(OfflineDocumentService.questionBankCategory);
    unawaited(_migrateAndReloadLegacyPdfs());
  }

  Future<void> _migrateAndReloadLegacyPdfs() async {
    try {
      await _documents.migrateLegacyDownloads(userUid: widget.userUid);
      if (!mounted) return;
      setState(() {
        _pdfDocuments = _loadDocuments(OfflineDocumentService.pdfCategory);
      });
    } catch (error) {
      debugPrint('Legacy PDF migration skipped: $error');
    }
  }

  @override
  void dispose() {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        shouldProtectScreenCaptures(
          isAdmin: widget.isAdmin,
          adminPerms: widget.adminPerms,
        )) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': false});
    }
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadDocuments(String category) {
    return _documents.listDocuments(userUid: widget.userUid, category: category);
  }

  Future<List<Map<String, dynamic>>> _loadGroups() async {
    final items = await _offline.listAll(userUid: widget.userUid);
    final grouped = <String, Map<String, dynamic>>{};
    // Share one in-flight Firebase course read across all local videos in the same course.
    final courseReads = <String, Future<DocumentSnapshot<Map<String, dynamic>>>>{};
    Future<DocumentSnapshot<Map<String, dynamic>>> readCourse(String section, String courseId) {
      final key = '$section|$courseId';
      return courseReads.putIfAbsent(key, () {
        final collection = section == 'training' ? 'training_courses' : 'courses';
        return FirebaseFirestore.instance.collection(collection).doc(courseId).get();
      });
    }

    for (final item in items) {
      try {
        final section = (item['section'] ?? 'university').toString();
        final courseId = (item['courseId'] ?? '').toString();
        if (courseId.isEmpty) continue;
        final key = '$section|$courseId';
        final storedTitle = (item['courseTitle'] ?? '').toString();
        Map<String, dynamic> courseData = <String, dynamic>{};
        // Web entries are browser-download records, not readable app files.
        // Their local metadata must still be visible while offline; actual
        // re-download is authorization-checked when the user taps an item.
        final shouldReadCourse = storedTitle.isEmpty ||
            (!kIsWeb && !widget.isAdmin);
        if (shouldReadCourse) {
          try {
            final course = await readCourse(section, courseId);
            if (!course.exists) continue;
            courseData = course.data() ?? <String, dynamic>{};
          } catch (_) {
            if (!kIsWeb || storedTitle.isEmpty) rethrow;
          }
        }
        if (!widget.isAdmin && !kIsWeb) {
          final unlocked = courseData['unlockedUsers'] as Map?;
          if (!isSubscriptionActive(unlocked?[widget.userUid])) continue;
        }
        if (!grouped.containsKey(key)) {
          grouped[key] = {
            'key': key,
            'courseId': courseId,
            'section': section,
            'courseTitle': storedTitle.isNotEmpty
                ? storedTitle
                : (courseData['title'] ?? 'كورس غير معروف').toString(),
            'videos': <Map<String, dynamic>>[],
          };
        }
        (grouped[key]!['videos'] as List<Map<String, dynamic>>).add(item);
      } catch (_) {
        // Ignore inaccessible or stale downloads; the rest of the library remains usable.
      }
    }
    final result = grouped.values.toList();
    result.sort((a, b) =>
        (a['courseTitle'] as String).compareTo(b['courseTitle'] as String));
    return result;
  }

  Future<void> _refreshAll() async {
    setState(() {
      _groups = _loadGroups();
      _pdfDocuments = _loadDocuments(OfflineDocumentService.pdfCategory);
      _questionDocuments = _loadDocuments(OfflineDocumentService.questionBankCategory);
    });
    await Future.wait([_groups, _pdfDocuments, _questionDocuments]);
  }

  Future<bool> _canOpenDocument(Map<String, dynamic> item) {
    if (widget.isAdmin) return Future<bool>.value(true);
    final courseId = (item['courseId'] ?? '').toString();
    if (courseId.isEmpty) return Future<bool>.value(true);
    final section = (item['section'] ?? 'university').toString();
    final key = '$section|$courseId';
    return _documentAuthorization.putIfAbsent(key, () async {
      final collection = section == 'training' ? 'training_courses' : 'courses';
      try {
        final document = await FirebaseFirestore.instance
            .collection(collection)
            .doc(courseId)
            .get();
        if (!document.exists) return false;
        final unlocked = document.data()?['unlockedUsers'] as Map?;
        return isSubscriptionActive(unlocked?[widget.userUid]);
      } catch (_) {
        final savedAccess = item['authorizationSnapshot'];
        if (savedAccess is Map) {
          return isSubscriptionActive(Map<String, dynamic>.from(savedAccess));
        }
        return false;
      }
    });
  }

  Future<void> _openDocument(Map<String, dynamic> item) async {
    if (!await _canOpenDocument(item)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يعد لديك اشتراك فعال للوصول إلى هذا الملف.')),
        );
      }
      return;
    }
    if (kIsWeb) {
      try {
        final sourceUrl = (item['sourceUrl'] ?? '').toString();
        if (sourceUrl.isEmpty) {
          throw StateError('لا يوجد رابط مصدر محفوظ لهذا الملف في قائمة المنزلات.');
        }
        await web_download.downloadUrl(
          sourceUrl,
          (item['fileName'] ?? 'document.pdf').toString(),
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر بدء تنزيل الملف من المتصفح: $error')),
          );
        }
      }
      return;
    }
    String? temporaryFilePath;
    try {
      temporaryFilePath = await _documents.decryptToTemporaryPdf(item['filePath'].toString());
      if (!mounted) {
        await _documents.deleteTemporaryPdf(temporaryFilePath);
        return;
      }
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => HySecurePdfViewer(
            filePath: temporaryFilePath!,
            title: (item['fileName'] ?? 'ملف PDF').toString(),
            documents: _documents,
            userUid: widget.userUid,
            documentId: (item['id'] ?? '').toString(),
            protectScreenCapture: shouldProtectScreenCaptures(
              isAdmin: widget.isAdmin,
              adminPerms: widget.adminPerms,
            ),
          ),
        ),
      );
    } catch (error) {
      if (temporaryFilePath != null) {
        await _documents.deleteTemporaryPdf(temporaryFilePath);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الملف داخل التطبيق: $error')),
        );
      }
    }
  }

  Future<void> _deleteDocument(
    Map<String, dynamic> item,
    String category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الملف المحمّل؟'),
        content: Text(kIsWeb
            ? 'سيُحذف «${item['fileName'] ?? 'الملف'}» من قائمة المنزلات داخل HY Academy. لا يستطيع المتصفح حذف النسخة الموجودة مسبقاً في مجلد التنزيلات.'
            : 'سيتم حذف «${item['fileName'] ?? 'الملف'}» من مساحة التطبيق على الجهاز.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _documents.delete(
      item['id'].toString(),
      widget.userUid,
      category,
    );
    if (!mounted) return;
    setState(() {
      if (category == OfflineDocumentService.pdfCategory) {
        _pdfDocuments = _loadDocuments(category);
      } else {
        _questionDocuments = _loadDocuments(category);
      }
    });
  }

  Widget _buildVideoTab() => FutureBuilder<List<Map<String, dynamic>>>(
        future: _groups,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('تعذر تحميل الفيديوهات: ${snapshot.error}'));
          }
          final groups = snapshot.data ?? const <Map<String, dynamic>>[];
          if (groups.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('لا توجد فيديوهات محفوظة أوفلاين')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: groups.length,
              itemBuilder: (context, index) {
                final group = groups[index];
                final videos = group['videos'] as List<Map<String, dynamic>>;
                final isTraining = group['section'] == 'training';
                return Card(
                  color: HyAcademyPalette.surface,
                  child: ListTile(
                    leading: Icon(
                      isTraining ? Icons.workspace_premium : Icons.school,
                      color: HyAcademyPalette.accent,
                    ),
                    title: Text(
                      group['courseTitle'].toString(),
                      style:  TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${isTraining ? 'الدورات التدريبية' : 'الكورسات الجامعية'} • ${videos.length} فيديو',
                      style:  TextStyle(color: HyAcademyPalette.textSecondary),
                    ),
                    trailing:  Icon(Icons.chevron_left, color: HyAcademyPalette.textSecondary),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _OfflineCourseVideosScreen(
                          courseTitle: group['courseTitle'].toString(),
                          section: group['section'].toString(),
                          videos: videos,
                          userUid: widget.userUid,
                          isAdmin: widget.isAdmin,
                          protectScreenCapture: shouldProtectScreenCaptures(
                            isAdmin: widget.isAdmin,
                            adminPerms: widget.adminPerms,
                          ),
                          offline: _offline,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      );

  Widget _buildDocumentTab({
    required String category,
    required Future<List<Map<String, dynamic>>> future,
    required String emptyText,
  }) => FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('تعذر تحميل الملفات: ${snapshot.error}'));
          }
          final documents = snapshot.data ?? const <Map<String, dynamic>>[];
          if (documents.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                children: [
                  const SizedBox(height: 180),
                  Center(child: Text(emptyText)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: documents.length,
              itemBuilder: (context, index) {
                final item = documents[index];
                final questionBank = category == OfflineDocumentService.questionBankCategory;
                final size = (item['bytes'] as num?)?.toInt() ?? 0;
                final sizeLabel = size >= 1024 * 1024
                    ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
                    : '${(size / 1024).toStringAsFixed(0)} KB';
                return Card(
                  color: HyAcademyPalette.surface,
                  child: ListTile(
                    leading: Icon(
                      questionBank ? Icons.quiz_rounded : Icons.picture_as_pdf_rounded,
                      color: questionBank ? HyAcademyPalette.accent : HyAcademyPalette.error,
                      size: 30,
                    ),
                    title: Text(
                      (item['fileName'] ?? 'ملف PDF').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:  TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item['courseTitle'] ?? 'ملفات قديمة'} • $sizeLabel • محفوظ مشفّراً',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11),
                    ),
                    trailing: IconButton(
                      tooltip: 'حذف من الجهاز',
                      onPressed: () => _deleteDocument(item, category),
                      icon:  Icon(Icons.delete_outline, color: HyAcademyPalette.error),
                    ),
                    onTap: () => _openDocument(item),
                  ),
                );
              },
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('المنزّلات'),
            bottom: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(icon: Icon(Icons.video_library_outlined), text: 'الفيديوهات'),
                Tab(icon: Icon(Icons.picture_as_pdf_outlined), text: 'ملفات PDF'),
                Tab(icon: Icon(Icons.quiz_outlined), text: 'بنوك الأسئلة'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildVideoTab(),
              _buildDocumentTab(
                category: OfflineDocumentService.pdfCategory,
                future: _pdfDocuments,
                emptyText: 'لا توجد ملفات PDF محمّلة بعد',
              ),
              _buildDocumentTab(
                category: OfflineDocumentService.questionBankCategory,
                future: _questionDocuments,
                emptyText: 'لا توجد بنوك أسئلة محمّلة بعد',
              ),
            ],
          ),
        ),
      );
}

enum _PdfReaderTool { browse, pen, highlight }

class _PdfReaderStroke {
  final String tool;
  final List<Offset> points;
  final int colorValue;
  final double widthFactor;

  const _PdfReaderStroke({
    required this.tool,
    required this.points,
    required this.colorValue,
    required this.widthFactor,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tool': tool,
        'points': points.map((point) => <double>[point.dx, point.dy]).toList(),
        'color': colorValue,
        'widthFactor': widthFactor,
      };

  factory _PdfReaderStroke.fromJson(Map<dynamic, dynamic> json) {
    final points = <Offset>[];
    for (final item in (json['points'] as List? ?? const [])) {
      if (item is List && item.length >= 2) {
        final x = (item[0] as num).toDouble().clamp(0.0, 1.0).toDouble();
        final y = (item[1] as num).toDouble().clamp(0.0, 1.0).toDouble();
        points.add(Offset(x, y));
      }
    }
    return _PdfReaderStroke(
      tool: (json['tool'] ?? 'pen').toString(),
      points: points,
      colorValue: (json['color'] as num?)?.toInt() ?? 0xFFD4AF37,
      widthFactor: ((json['widthFactor'] as num?)?.toDouble() ?? 0.008)
          .clamp(0.001, 0.1).toDouble(),
    );
  }
}

class _HyPdfAnnotationPainter extends CustomPainter {
  final List<_PdfReaderStroke> strokes;
  final List<Offset> activePoints;
  final _PdfReaderTool activeTool;

  const _HyPdfAnnotationPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeTool,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawStroke(canvas, size, stroke.points, stroke.tool,
          Color(stroke.colorValue), stroke.widthFactor);
    }
    if (activePoints.isNotEmpty) {
      final isHighlight = activeTool == _PdfReaderTool.highlight;
      _drawStroke(
        canvas,
        size,
        activePoints,
        isHighlight ? 'highlight' : 'pen',
        isHighlight ? const Color(0x66FFE066) : const Color(0xFFD4AF37),
        isHighlight ? 0.045 : 0.008,
      );
    }
  }

  void _drawStroke(
    Canvas canvas,
    Size size,
    List<Offset> points,
    String tool,
    Color color,
    double widthFactor,
  ) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = (size.width * widthFactor).clamp(1.5, 34.0).toDouble()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (points.length == 1) {
      canvas.drawCircle(
        Offset(points.first.dx * size.width, points.first.dy * size.height),
        paint.strokeWidth / 2,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      return;
    }
    final path = Path()
      ..moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HyPdfAnnotationPainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.activePoints != activePoints ||
      oldDelegate.activeTool != activeTool;
}

class HySecurePdfViewer extends StatefulWidget {
  final String filePath;
  final String title;
  final OfflineDocumentService documents;
  final String userUid;
  final String documentId;
  final bool protectScreenCapture;

  const HySecurePdfViewer({
    super.key,
    required this.filePath,
    required this.title,
    required this.documents,
    required this.userUid,
    required this.documentId,
    this.protectScreenCapture = true,
  });

  @override
  State<HySecurePdfViewer> createState() => _HySecurePdfViewerState();
}

class _HySecurePdfViewerState extends State<HySecurePdfViewer> {
  static const MethodChannel _pdfChannel = MethodChannel('hy_academy/pdf_viewer');
  late final Future<int> _pageCount;
  late final PageController _pageController;
  final Map<int, Future<Uint8List>> _pageCache = <int, Future<Uint8List>>{};
  final Map<int, Future<Size>> _pageSizeCache = <int, Future<Size>>{};
  final Map<int, TransformationController> _zoomControllers =
      <int, TransformationController>{};
  final Map<int, VoidCallback> _zoomControllerListeners = <int, VoidCallback>{};
  Size _pageViewportSize = Size.zero;
  double _activeZoomScale = 1.0;
  final Map<int, List<_PdfReaderStroke>> _strokes = <int, List<_PdfReaderStroke>>{};
  final Set<int> _bookmarkedPages = <int>{};
  final List<Offset> _activePoints = <Offset>[];
  Timer? _saveDebounce;
  int _currentPage = 0;
  int _activeStrokePage = 0;
  bool _readerStateReady = false;
  _PdfReaderTool _tool = _PdfReaderTool.browse;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        widget.protectScreenCapture) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': true});
    }
    _pageCount = _readPageCount();
    _restoreReaderState();
  }

  Future<int> _readPageCount() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('عارض الملفات الآمن متاح حالياً على Android.');
    }
    try {
      final count = await _pdfChannel.invokeMethod<int>(
        'pageCount',
        {'path': widget.filePath},
      );
      if (count == null || count < 1) {
        throw StateError('ملف PDF لا يحتوي على صفحات.');
      }
      return count;
    } catch (error) {
      _error = error.toString();
      rethrow;
    }
  }

  Future<Size> _readPageSize(int pageIndex) {
    return _pageSizeCache.putIfAbsent(pageIndex, () async {
      final result = await _pdfChannel.invokeMapMethod<String, dynamic>(
        'pageSize',
        {'path': widget.filePath, 'pageIndex': pageIndex},
      );
      final width = (result?['width'] as num?)?.toDouble() ?? 595.0;
      final height = (result?['height'] as num?)?.toDouble() ?? 842.0;
      if (width <= 0 || height <= 0) return const Size(595, 842);
      return Size(width, height);
    });
  }

  Future<Uint8List> _renderPage(int pageIndex) {
    return _pageCache.putIfAbsent(pageIndex, () async {
      final bytes = await _pdfChannel.invokeMethod<Uint8List>(
        'renderPage',
        {
          'path': widget.filePath,
          'pageIndex': pageIndex,
          'maxWidth': 1800,
        },
      );
      if (bytes == null || bytes.isEmpty) {
        throw StateError('تعذر عرض صفحة PDF.');
      }
      return bytes;
    });
  }

  Future<void> _restoreReaderState() async {
    try {
      final saved = await widget.documents.loadReaderState(
        userUid: widget.userUid,
        documentId: widget.documentId,
      );
      final rawStrokes = saved['strokes'];
      if (rawStrokes is Map) {
        for (final entry in rawStrokes.entries) {
          final page = int.tryParse(entry.key.toString());
          if (page == null || entry.value is! List) continue;
          _strokes[page] = (entry.value as List)
              .whereType<Map>()
              .map(_PdfReaderStroke.fromJson)
              .where((stroke) => stroke.points.isNotEmpty)
              .toList();
        }
      }
      for (final value in (saved['bookmarks'] as List? ?? const [])) {
        final page = int.tryParse(value.toString());
        if (page != null && page >= 0) _bookmarkedPages.add(page);
      }
      final restoredPage = (saved['pageIndex'] as num?)?.toInt() ?? 0;
      final count = await _pageCount;
      _currentPage = restoredPage.clamp(0, max(0, count - 1)).toInt();
      if (mounted) {
        setState(() => _readerStateReady = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(_currentPage);
          }
        });
      }
    } catch (error) {
      debugPrint('PDF reader state restore failed: $error');
      if (mounted) setState(() => _readerStateReady = true);
    }
  }

  Map<String, dynamic> _readerStateJson() => <String, dynamic>{
        'pageIndex': _currentPage,
        'bookmarks': _bookmarkedPages.toList()..sort(),
        'strokes': _strokes.map(
          (page, strokes) => MapEntry(
            page.toString(),
            strokes.map((stroke) => stroke.toJson()).toList(),
          ),
        ),
        'updatedAt': DateTime.now().toIso8601String(),
      };

  Future<void> _saveReaderStateNow() async {
    // Do not overwrite a saved annotation file with empty defaults while the
    // asynchronous restore is still running (for example, if the viewer closes
    // immediately after opening).
    if (!_readerStateReady) return;
    try {
      await widget.documents.saveReaderState(
        userUid: widget.userUid,
        documentId: widget.documentId,
        state: _readerStateJson(),
      );
    } catch (error) {
      debugPrint('PDF reader state save failed: $error');
    }
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_saveReaderStateNow());
    });
  }

  TransformationController _zoomControllerFor(int pageIndex) {
    final existing = _zoomControllers[pageIndex];
    if (existing != null) return existing;

    final controller = TransformationController();
    void listener() {
      if (!mounted || pageIndex != _currentPage) return;
      final scale = controller.value.getMaxScaleOnAxis().clamp(1.0, 6.0).toDouble();
      if ((_activeZoomScale - scale).abs() >= 0.02) {
        setState(() => _activeZoomScale = scale);
      }
    }
    controller.addListener(listener);
    _zoomControllers[pageIndex] = controller;
    _zoomControllerListeners[pageIndex] = listener;
    return controller;
  }

  void _changeZoom(double delta) {
    _setZoomScale(_activeZoomScale + delta);
  }

  void _setZoomScale(double requestedScale) {
    if (_tool != _PdfReaderTool.browse) {
      setState(() {
        _tool = _PdfReaderTool.browse;
        _activePoints.clear();
      });
    }
    final controller = _zoomControllerFor(_currentPage);
    final matrix = controller.value;
    final currentScale = matrix.getMaxScaleOnAxis().clamp(1.0, 6.0).toDouble();
    final nextScale = requestedScale.clamp(1.0, 6.0).toDouble();
    if ((nextScale - currentScale).abs() < 0.001) return;

    // Keep the visual centre stable while changing zoom from the slider/buttons.
    final translation = matrix.getTranslation();
    final center = Offset(_pageViewportSize.width / 2, _pageViewportSize.height / 2);
    final factor = nextScale / currentScale;
    final nextX = center.dx - (center.dx - translation.x) * factor;
    final nextY = center.dy - (center.dy - translation.y) * factor;
    controller.value = Matrix4.identity()
      ..translate(nextX, nextY)
      ..scale(nextScale);
  }

  void _resetZoom() {
    final controller = _zoomControllerFor(_currentPage);
    controller.value = Matrix4.identity();
  }

  void _onPageChanged(int page) {
    final nextScale = _zoomControllers[page]?.value.getMaxScaleOnAxis() ?? 1.0;
    setState(() {
      _activePoints.clear();
      _activeStrokePage = page;
      _currentPage = page;
      _activeZoomScale = nextScale.clamp(1.0, 6.0).toDouble();
      _pageCache.removeWhere((index, _) => (index - page).abs() > 2);
      _pageSizeCache.removeWhere((index, _) => (index - page).abs() > 3);
    });
    _scheduleSave();
  }

  void _startStroke(DragStartDetails details, Size size) {
    if (_tool == _PdfReaderTool.browse || size.width <= 0 || size.height <= 0) return;
    _activeStrokePage = _currentPage;
    setState(() {
      _activePoints
        ..clear()
        ..add(Offset(
          (details.localPosition.dx / size.width).clamp(0.0, 1.0).toDouble(),
          (details.localPosition.dy / size.height).clamp(0.0, 1.0).toDouble(),
        ));
    });
  }

  void _updateStroke(DragUpdateDetails details, Size size) {
    if (_tool == _PdfReaderTool.browse || size.width <= 0 || size.height <= 0) return;
    setState(() {
      _activePoints.add(Offset(
        (details.localPosition.dx / size.width).clamp(0.0, 1.0).toDouble(),
        (details.localPosition.dy / size.height).clamp(0.0, 1.0).toDouble(),
      ));
    });
  }

  void _finishStroke(DragEndDetails details) {
    if (_activePoints.isEmpty) return;
    final isHighlight = _tool == _PdfReaderTool.highlight;
    final stroke = _PdfReaderStroke(
      tool: isHighlight ? 'highlight' : 'pen',
      points: List<Offset>.from(_activePoints),
      colorValue: isHighlight ? 0x66FFE066 : 0xFFD4AF37,
      widthFactor: isHighlight ? 0.045 : 0.008,
    );
    setState(() {
      _strokes.putIfAbsent(_activeStrokePage, () => <_PdfReaderStroke>[]).add(stroke);
      _activePoints.clear();
    });
    unawaited(_saveReaderStateNow());
  }

  void _undoCurrentPage() {
    final strokes = _strokes[_currentPage];
    if (strokes == null || strokes.isEmpty) return;
    setState(() {
      strokes.removeLast();
      if (strokes.isEmpty) _strokes.remove(_currentPage);
    });
    unawaited(_saveReaderStateNow());
  }

  void _toggleBookmark() {
    setState(() {
      if (!_bookmarkedPages.add(_currentPage)) {
        _bookmarkedPages.remove(_currentPage);
      }
    });
    unawaited(_saveReaderStateNow());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_bookmarkedPages.contains(_currentPage)
              ? 'تم حفظ علامة مرجعية لهذه الصفحة'
              : 'تمت إزالة العلامة المرجعية'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Widget _buildPage(int pageIndex) {
    return FutureBuilder<Size>(
      future: _readPageSize(pageIndex),
      builder: (context, sizeSnapshot) {
        if (!sizeSnapshot.hasData) {
          if (sizeSnapshot.hasError) {
            return Center(child: Text('تعذر قراءة أبعاد الصفحة: ${sizeSnapshot.error}'));
          }
          return Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
        }
        return FutureBuilder<Uint8List>(
          future: _renderPage(pageIndex),
          builder: (context, pageSnapshot) {
            if (pageSnapshot.hasError) {
              return Center(child: Text('تعذر تحميل الصفحة: ${pageSnapshot.error}'));
            }
            if (!pageSnapshot.hasData) {
              return Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                final pageSize = sizeSnapshot.data!;
                final aspect = pageSize.width / pageSize.height;
                final maxWidth = (constraints.maxWidth - 20).clamp(1.0, double.infinity).toDouble();
                final maxHeight = (constraints.maxHeight - 20).clamp(1.0, double.infinity).toDouble();
                final displayWidth = min(maxWidth, maxHeight * aspect).toDouble();
                final displayHeight = displayWidth / aspect;
                final strokes = List<_PdfReaderStroke>.unmodifiable(
                  _strokes[pageIndex] ?? const <_PdfReaderStroke>[],
                );
                final pageContent = SizedBox(
                  width: displayWidth,
                  height: displayHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(pageSnapshot.data!, fit: BoxFit.fill, gaplessPlayback: true),
                      CustomPaint(
                        painter: _HyPdfAnnotationPainter(
                          strokes: strokes,
                          activePoints: _activeStrokePage == pageIndex
                              ? List<Offset>.unmodifiable(_activePoints)
                              : const <Offset>[],
                          activeTool: _tool,
                        ),
                      ),
                      if (_tool != _PdfReaderTool.browse)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (details) => _startStroke(details, Size(displayWidth, displayHeight)),
                          onPanUpdate: (details) => _updateStroke(details, Size(displayWidth, displayHeight)),
                          onPanEnd: _finishStroke,
                          child: const SizedBox.expand(),
                        ),
                    ],
                  ),
                );
                return Container(
                  color: HyAcademyPalette.night,
                  alignment: Alignment.center,
                  child: _tool == _PdfReaderTool.browse
                      ? InteractiveViewer(
                          transformationController: _zoomControllerFor(pageIndex),
                          minScale: 1,
                          maxScale: 6,
                          boundaryMargin: const EdgeInsets.all(280),
                          alignment: Alignment.center,
                          // At fit scale, vertical drags belong to PageView.
                          // Once zoomed, InteractiveViewer owns the drag for panning.
                          panEnabled: _activeZoomScale > 1.01,
                          scaleEnabled: true,
                          clipBehavior: Clip.hardEdge,
                          child: pageContent,
                        )
                      : pageContent,
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    unawaited(_saveReaderStateNow());
    _pageController.dispose();
    for (final entry in _zoomControllers.entries) {
      final listener = _zoomControllerListeners[entry.key];
      if (listener != null) entry.value.removeListener(listener);
      entry.value.dispose();
    }
    _zoomControllers.clear();
    _zoomControllerListeners.clear();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        widget.protectScreenCapture) {
      const MethodChannel('hy_academy/video_security')
          .invokeMethod('secure', {'enabled': false});
    }
    widget.documents.deleteTemporaryPdf(widget.filePath);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HyAcademyPalette.night,
        appBar: AppBar(
          title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: _bookmarkedPages.contains(_currentPage)
                  ? 'إزالة العلامة المرجعية'
                  : 'حفظ علامة مرجعية',
              onPressed: _toggleBookmark,
              icon: Icon(
                _bookmarkedPages.contains(_currentPage)
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_add_outlined,
                color: HyAcademyPalette.accent,
              ),
            ),
            if (widget.protectScreenCapture)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Icon(Icons.lock_outline, color: HyAcademyPalette.success),
              ),
          ],
        ),
        body: FutureBuilder<int>(
          future: _pageCount,
          builder: (context, countSnapshot) {
            if (countSnapshot.connectionState == ConnectionState.waiting || !_readerStateReady) {
              return Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
            }
            if (countSnapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر عرض ملف PDF داخل التطبيق. ${_error ?? countSnapshot.error}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: HyAcademyPalette.textSecondary),
                  ),
                ),
              );
            }
            final count = countSnapshot.data ?? 0;
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 7),
                  color: HyAcademyPalette.surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _readerToolButton(_PdfReaderTool.browse, Icons.pan_tool_alt_outlined, 'التصفح والتكبير'),
                            _readerToolButton(_PdfReaderTool.pen, Icons.draw_outlined, 'القلم'),
                            _readerToolButton(_PdfReaderTool.highlight, Icons.border_color_outlined, 'تمييز'),
                            IconButton(
                              tooltip: 'تراجع عن آخر رسم في الصفحة',
                              onPressed: _undoCurrentPage,
                              icon: Icon(Icons.undo_rounded, color: HyAcademyPalette.textSecondary),
                            ),
                            IconButton(
                              tooltip: 'علامة مرجعية للصفحة الحالية',
                              onPressed: _toggleBookmark,
                              icon: Icon(
                                _bookmarkedPages.contains(_currentPage)
                                    ? Icons.bookmark_added_rounded
                                    : Icons.bookmark_add_outlined,
                                color: HyAcademyPalette.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'تصغير',
                            onPressed: _activeZoomScale > 1.0 ? () => _changeZoom(-0.25) : null,
                            icon: Icon(Icons.remove_circle_outline, color: HyAcademyPalette.textSecondary),
                          ),
                          Expanded(
                            child: Slider(
                              value: _activeZoomScale.clamp(1.0, 6.0).toDouble(),
                              min: 1.0,
                              max: 6.0,
                              divisions: 20,
                              activeColor: HyAcademyPalette.accent,
                              inactiveColor: HyAcademyPalette.divider,
                              onChanged: _setZoomScale,
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '${(_activeZoomScale * 100).round()}%',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: HyAcademyPalette.accent,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'تكبير',
                            onPressed: _activeZoomScale < 6.0 ? () => _changeZoom(0.25) : null,
                            icon: Icon(Icons.add_circle_outline, color: HyAcademyPalette.accent),
                          ),
                          IconButton(
                            tooltip: 'ملاءمة الصفحة من جديد',
                            onPressed: _resetZoom,
                            icon: Icon(Icons.fit_screen_rounded, color: HyAcademyPalette.textSecondary),
                          ),
                        ],
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          'قرّب إصبعين على الصفحة للتكبير، واسحبها للتحريك. استخدم الشريط لضبط الزوم بدقة.',
                          style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _pageViewportSize = Size(constraints.maxWidth, constraints.maxHeight);
                      return PageView.builder(
                        controller: _pageController,
                        scrollDirection: Axis.vertical,
                        physics: _tool == _PdfReaderTool.browse && _activeZoomScale <= 1.01
                            ? const PageScrollPhysics()
                            : const NeverScrollableScrollPhysics(),
                        itemCount: count,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, index) => _buildPage(index),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    color: HyAcademyPalette.surface,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'الصفحة السابقة',
                          onPressed: _currentPage > 0
                              ? () => _pageController.previousPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  )
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        ),
                        Text(
                          'صفحة ${_currentPage + 1} من $count${_bookmarkedPages.contains(_currentPage) ? ' • محفوظة' : ''}',
                          style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.w700),
                        ),
                        IconButton(
                          tooltip: 'الصفحة التالية',
                          onPressed: _currentPage < count - 1
                              ? () => _pageController.nextPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOut,
                                  )
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _readerToolButton(_PdfReaderTool tool, IconData icon, String tooltip) {
    final selected = _tool == tool;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: IconButton(
        tooltip: tooltip,
        onPressed: () => setState(() {
          _tool = tool;
          _activePoints.clear();
        }),
        style: IconButton.styleFrom(
          backgroundColor: selected ? HyAcademyPalette.accent.withValues(alpha: 0.18) : Colors.transparent,
          foregroundColor: selected ? HyAcademyPalette.accent : HyAcademyPalette.textSecondary,
        ),
        icon: Icon(icon),
      ),
    );
  }
}


class _OfflineCourseVideosScreen extends StatefulWidget {
  final String courseTitle;
  final String section;
  final List<Map<String, dynamic>> videos;
  final String userUid;
  final bool isAdmin;
  final bool protectScreenCapture;
  final OfflineVideoService offline;
  const _OfflineCourseVideosScreen({
    required this.courseTitle,
    required this.section,
    required this.videos,
    required this.userUid,
    required this.isAdmin,
    required this.protectScreenCapture,
    required this.offline,
  });

  @override
  State<_OfflineCourseVideosScreen> createState() => _OfflineCourseVideosScreenState();
}

class _OfflineCourseVideosScreenState extends State<_OfflineCourseVideosScreen> {
  Future<bool> _authorized(Map<String, dynamic> item) async {
    if (widget.isAdmin) return true;
    final collection = widget.section == 'training' ? 'training_courses' : 'courses';
    final doc = await FirebaseFirestore.instance.collection(collection).doc(item['courseId']).get();
    if (!doc.exists) return false;
    final unlocked = doc.data()?['unlockedUsers'] as Map?;
    return isSubscriptionActive(unlocked?[widget.userUid]);
  }

  Future<void> _openVideo(Map<String, dynamic> item) async {
    if (!await _authorized(item)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يعد لديك صلاحية مشاهدة هذا الكورس')));
      return;
    }
    if (kIsWeb) {
      // A web browser does not expose its Downloads folder as readable files
      // to the hosted application. Explain where the saved MP4 is and only
      // request a fresh signed URL if the user explicitly wants another copy.
      final downloadAgain = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('الفيديو محفوظ في تنزيلات المتصفح'),
          content: const Text(
            'لتشغيل الفيديو دون إنترنت، افتح ملف MP4 من مجلد التنزيلات في جهازك. لا يستطيع المتصفح قراءة مجلد التنزيلات وتشغيل الملف من داخل HY Academy. هل تريد تنزيل نسخة جديدة؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إغلاق'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('إعادة التنزيل'),
            ),
          ],
        ),
      );
      if (downloadAgain != true) return;
      try {
        final details = await BunnyStreamService().getPlaybackDetails(
          item['videoGuid'].toString(),
          validity: const Duration(hours: 1),
          format: 'mp4',
          userUid: widget.userUid,
        );
        await web_download.downloadUrl(
          details.url.toString(),
          '${(item['title'] ?? 'video').toString()}.mp4',
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر إعادة تنزيل الفيديو: $error')),
          );
        }
      }
      return;
    }
    final tempPath = await widget.offline.decryptForPlayback(item['filePath'].toString());
    if (!mounted) {
      await widget.offline.deletePlaybackTemp(tempPath);
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => _OfflineVideoPage(
      filePath: tempPath,
      title: (item['title'] ?? 'فيديو').toString(),
      offline: widget.offline,
      protectScreenCapture: widget.protectScreenCapture,
    )));
  }

  Future<void> _deleteVideo(Map<String, dynamic> item) async {
    if (kIsWeb) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('إزالة سجل التنزيل؟'),
          content: const Text(
            'سيُحذف العنصر من قائمة المنزلات داخل HY Academy. لا يستطيع المتصفح حذف الملف الذي سبق حفظه في مجلد التنزيلات؛ يمكنك حذفه يدوياً من المتصفح.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('إزالة'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await widget.offline.delete(
      item['videoGuid'].toString(),
      widget.section,
      userUid: widget.userUid,
    );
    if (mounted) setState(() => widget.videos.remove(item));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.courseTitle)),
    body: widget.videos.isEmpty
      ? const Center(child: Text('لا توجد فيديوهات في هذا الكورس'))
      : ListView.builder(
          itemCount: widget.videos.length,
          itemBuilder: (context, index) {
            final item = widget.videos[index];
            return ListTile(
              leading:  Icon(Icons.play_circle_outline, color: HyAcademyPalette.accent),
              title: Text((item['title'] ?? 'فيديو').toString()),
              subtitle: Text(kIsWeb
                  ? 'ملف MP4 في تنزيلات المتصفح؛ افتحه من الجهاز للتشغيل دون إنترنت'
                  : 'محفوظ داخل التطبيق بتشفير'),
              trailing: IconButton(
                tooltip: 'حذف التنزيل',
                icon:  Icon(Icons.delete_outline, color: HyAcademyPalette.error),
                onPressed: () => _deleteVideo(item),
              ),
              onTap: () => _openVideo(item),
            );
          },
        ),
  );
}

class _OfflineVideoPage extends StatefulWidget {
  final String filePath;
  final String title;
  final OfflineVideoService offline;
  final bool protectScreenCapture;
  const _OfflineVideoPage({
    required this.filePath,
    required this.title,
    required this.offline,
    required this.protectScreenCapture,
  });
  @override
  State<_OfflineVideoPage> createState() => _OfflineVideoPageState();
}

class _OfflineVideoPageState extends State<_OfflineVideoPage> {
  late final VideoPlayerController _controller = widget.offline.controllerForPlayback(widget.filePath);

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        widget.protectScreenCapture) {
      const MethodChannel('hy_academy/video_security').invokeMethod('secure', {'enabled': true});
    }
    _controller.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose().whenComplete(() => widget.offline.deletePlaybackTemp(widget.filePath));
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        widget.protectScreenCapture) {
      const MethodChannel('hy_academy/video_security').invokeMethod('secure', {'enabled': false});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    backgroundColor: HyAcademyPalette.mediaBackdrop,
    body: Center(
      child: _controller.value.isInitialized
        ? AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: Column(children: [
              Expanded(child: VideoPlayer(_controller)),
              IconButton(
                onPressed: () {
                  if (_controller.value.isPlaying) {
                    _controller.pause();
                  } else {
                    _controller.play();
                  }
                  setState(() {});
                },
                icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow, color: HyAcademyPalette.ivory, size: 38),
              ),
            ]),
          )
        : const CircularProgressIndicator(),
    ),
  );
}

class _PaginatedStoreGrid extends StatefulWidget {
  final String selectedCategory;
  final String searchQuery;
  final bool isDark;
  final String userName;
  final String userPhone;
  final String userUid;
  final bool isAdmin;

  const _PaginatedStoreGrid({
    super.key,
    required this.selectedCategory,
    required this.searchQuery,
    required this.isDark,
    required this.userName,
    required this.userPhone,
    required this.userUid,
    required this.isAdmin,
  });

  @override
  State<_PaginatedStoreGrid> createState() => _PaginatedStoreGridState();
}

class _PaginatedStoreGridState extends State<_PaginatedStoreGrid> {
  final List<Map<String, dynamic>> _items = [];
  DocumentSnapshot? _lastDoc;
  bool _isLoading = false;
  bool _hasMore = true;
  String? _loadError;
  final int _pageSize = 10;
  String get _cacheKey => 'catalog_store_${widget.selectedCategory}_${widget.searchQuery.trim().toLowerCase()}';

  @override
  void initState() {
    super.initState();
    _restoreCacheThenLoad();
  }

  Future<void> _restoreCacheThenLoad() async {
    final cache = await _readCatalogCache(_cacheKey);
    if (!mounted) return;
    if (cache != null) {
      final cached = (cache['items'] as List).cast<Map<String, dynamic>>();
      final collectionName = widget.selectedCategory == 'العروض' ? 'bundles' : 'products';
      _lastDoc = await _cachedCatalogCursor(
        collectionName,
        cache['lastDocumentId']?.toString(),
      );
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(cached);
        _hasMore = cache['hasMore'] == true;
      });
      return;
    }
    _loadMore();
  }

  @override
  void didUpdateWidget(covariant _PaginatedStoreGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory ||
        oldWidget.searchQuery != widget.searchQuery) {
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _restoreCacheThenLoad();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;
    setState(() { _isLoading = true; _loadError = null; });

    try {
      final collection = widget.selectedCategory == 'العروض'
          ? FirebaseFirestore.instance.collection('bundles')
          : FirebaseFirestore.instance.collection('products');

      Query query = collection.orderBy('title').limit(_pageSize);
      if (_lastDoc != null) {
        query = query.startAfterDocument(_lastDoc!);
      }

      final snap = await query.get().timeout(const Duration(seconds: 12));
      final docs = snap.docs;

      if (docs.isEmpty) {
        setState(() => _hasMore = false);
        await _writeCatalogCache(
          _cacheKey,
          _items,
          lastDocumentId: _lastDoc?.id,
          hasMore: false,
        );
      } else {
        final newItems = docs.map((d) {
          var data = d.data() as Map<String, dynamic>;
          data['id'] = d.id;
          return data;
        }).where((p) {
          bool matchCat = (widget.selectedCategory == 'الكل' ||
              widget.selectedCategory == 'العروض' ||
              p['category'] == widget.selectedCategory);
          bool matchQuery = (widget.searchQuery.isEmpty ||
              p['title'].toString().toLowerCase().contains(widget.searchQuery.toLowerCase()));
          return matchCat && matchQuery;
        }).toList();

        setState(() {
          final existingIds = _items.map((item) => item['id']).toSet();
          _items.addAll(newItems.where((item) => !existingIds.contains(item['id'])));
          _lastDoc = docs.last;
          _hasMore = docs.length == _pageSize;
        });
        await _writeCatalogCache(
          _cacheKey,
          _items,
          lastDocumentId: _lastDoc?.id,
          hasMore: _hasMore,
        );
      }
    } catch (e) {
      _loadError = e.toString();
      debugPrint('Load more error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> refreshFromNetwork() async {
    if (_isLoading || !mounted) return;
    setState(() {
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _loadError = null;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && !_isLoading && _loadError != null) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('تعذر تحميل بيانات المتجر حالياً. يمكنك إعادة المحاولة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: HyAcademyPalette.textSecondary)),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: refreshFromNetwork,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty && !_isLoading) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _hasMore
                    ? 'لا توجد نتائج في الصفحة الحالية. حمّل الصفحة التالية للمتابعة.'
                    : 'لا توجد منتجات أو عروض مضافة بعد',
                textAlign: TextAlign.center,
                style: TextStyle(color: HyAcademyPalette.textMuted),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _isLoading ? null : refreshFromNetwork,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تحديث المتجر'),
              ),
              if (_hasMore)
                TextButton.icon(
                  onPressed: _loadMore,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('تحميل الصفحة التالية'),
                ),
            ],
          ),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.72,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == _items.length) {
            // Load more button
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _isLoading
                    ?  CircularProgressIndicator(color: HyAcademyPalette.accent)
                    : _hasMore
                        ? ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: HyAcademyPalette.accent),
                            icon:  Icon(Icons.download_rounded, color: HyAcademyPalette.onAccent),
                            label:  Text('تحميل المزيد',
                                style: TextStyle(color: HyAcademyPalette.onAccent)),
                            onPressed: _loadMore,
                          )
                        :  Text('لا توجد عناصر إضافية',
                            style: TextStyle(color: HyAcademyPalette.textMuted)),
              ),
            );
          }

          var p = _items[index];
          bool isFav = globalFavorites.contains(p['id']);
          String? discountBadge = p['discountBadge'];

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProductDetailsScreen(
                    product: p,
                    userName: widget.userName,
                    userPhone: widget.userPhone,
                    userUid: widget.userUid,
                    isAdmin: widget.isAdmin,
                  ),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.isDark
                      ?  [HyAcademyPalette.card, HyAcademyPalette.surfaceVariant]
                      :  [HyAcademyPalette.field, HyAcademyPalette.card],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.isDark ? HyAcademyPalette.border : HyAcademyPalette.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: HyAcademyPalette.shadow,
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius:
                              const BorderRadius.vertical(top: Radius.circular(16)),
                          child: CachedNetworkImage(
                            imageUrl: p['image'] ?? '',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            memCacheWidth: 300,
                            memCacheHeight: 300,
                            errorWidget: (context, url, error) => Container(
                              color: HyAcademyPalette.surface,
                              child:  Center(
                                  child: Icon(Icons.broken_image, color: HyAcademyPalette.textMuted)),
                            ),
                          ),
                        ),
                        if (discountBadge != null && discountBadge.isNotEmpty)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: HyAcademyPalette.error,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                discountBadge,
                                style:  TextStyle(
                                    color: HyAcademyPalette.textPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isFav) {
                                  globalFavorites.remove(p['id']);
                                } else {
                                  globalFavorites.add(p['id']);
                                }
                              });
                            },
                            child: CircleAvatar(
                              backgroundColor: HyAcademyPalette.imageBadge,
                              radius: 14,
                              child: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: HyAcademyPalette.error,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p['title'] ?? '',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 1),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: HyAcademyPalette.accent.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: HyAcademyPalette.accent.withValues(alpha: 0.27)),
                          ),
                          child: Text(
                            p['price'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:  TextStyle(
                              color: HyAcademyPalette.accent,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 32,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: HyAcademyPalette.success,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ProductDetailsScreen(
                                          product: p,
                                          userName: widget.userName,
                                          userPhone: widget.userPhone,
                                          userUid: widget.userUid,
                                          isAdmin: widget.isAdmin,
                                        ),
                                      ),
                                    );
                                  },
                                  child:  Text('طلب',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: HyAcademyPalette.textPrimary,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              icon:  Icon(Icons.add_shopping_cart_rounded,
                                  color: HyAcademyPalette.accent, size: 20),
                              onPressed: () {
                                globalCart.add({
                                  'title': p['title'],
                                  'price': p['price'],
                                  'priceNum': p['priceNum'] ?? 0,
                                  'currency': p['currency'] ?? 'ل.س',
                                  'image': p['image'],
                                  'qty': 1,
                                });
                                setState(() {});
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                    content:
                                        Text('تمت إضافة المنتج إلى سلة المشتريات 🛒')));
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        childCount: _items.length + (_hasMore ? 1 : 0),
      ),
    );
  }
}

class _PaginatedCoursesGrid extends StatefulWidget {
  final String selectedUni;
  final String? selectedCollege;
  final String userName;
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;
  final Function(Map<String, dynamic>) onActivationTap;

  const _PaginatedCoursesGrid({
    required this.selectedUni,
    required this.selectedCollege,
    required this.userName,
    required this.userUid,
    required this.isAdmin,
    required this.adminPerms,
    required this.onActivationTap,
  });

  @override
  State<_PaginatedCoursesGrid> createState() => _PaginatedCoursesGridState();
}

class _PaginatedCoursesGridState extends State<_PaginatedCoursesGrid> {
  final List<Map<String, dynamic>> _items = [];
  DocumentSnapshot? _lastDoc;
  bool _isLoading = false;
  bool _hasMore = true;
  String? _loadError;
  final int _pageSize = 20;
  int _generation = 0;
  String get _cacheKey => 'catalog_courses_${widget.selectedUni}_${widget.selectedCollege ?? 'all'}';

  @override
  void initState() {
    super.initState();
    _restoreCacheThenLoad();
  }

  Future<void> _restoreCacheThenLoad() async {
    final cache = await _readCatalogCache(_cacheKey);
    if (!mounted) return;
    if (cache != null) {
      final cached = (cache['items'] as List).cast<Map<String, dynamic>>();
      await _applyLocalActivationSnapshots(widget.userUid, cached, 'courses');
      _lastDoc = await _cachedCatalogCursor('courses', cache['lastDocumentId']?.toString());
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(cached);
        _hasMore = cache['hasMore'] == true;
      });
      return;
    }
    _loadMore();
  }

  @override
  void didUpdateWidget(covariant _PaginatedCoursesGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedUni != widget.selectedUni || oldWidget.selectedCollege != widget.selectedCollege) {
      _generation++;
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _loadError = null;
      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _restoreCacheThenLoad();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || !mounted) return;
    final generation = _generation;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      // Filter by university in Firestore and by college locally for compatibility
      // with older course documents that do not contain a college field.
      bool reachedEnd = false;
      final initialItemCount = _items.length;
      while (mounted && _hasMore && _items.length == initialItemCount) {
        Query query = FirebaseFirestore.instance
            .collection('courses')
            .where('university', isEqualTo: widget.selectedUni)
            .limit(_pageSize);
        if (_lastDoc != null) query = query.startAfterDocument(_lastDoc!);

        final snap = await query.get().timeout(const Duration(seconds: 12));
        if (!mounted || generation != _generation) return;
        final docs = snap.docs;
        if (docs.isEmpty) {
          reachedEnd = true;
          break;
        }

        final pageItems = docs.map((doc) {
          final data = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
          data['id'] = doc.id;
          return data;
        }).where((course) {
          if (widget.selectedCollege == null) return true;
          return (course['college'] ?? '').toString().trim() ==
              widget.selectedCollege!.trim();
        }).toList();

        final existingIds = _items.map((item) => item['id']).toSet();
        final uniqueItems = pageItems
            .where((item) => !existingIds.contains(item['id']))
            .toList();
        _items.addAll(uniqueItems);
        _lastDoc = docs.last;
        _hasMore = docs.length == _pageSize;
        if (!_hasMore) reachedEnd = true;
        // If this page had no matching college, continue scanning instead of
        // presenting a false empty state while later pages still contain matches.
        if (_items.isNotEmpty || !_hasMore) break;
      }
      if (reachedEnd) _hasMore = false;
      await _writeCatalogCache(
        _cacheKey,
        _items,
        lastDocumentId: _lastDoc?.id,
        hasMore: _hasMore,
      );
    } catch (e, st) {
      debugPrint('Load university courses error: $e\n$st');
      if (mounted && generation == _generation) _loadError = e.toString();
    } finally {
      if (mounted && generation == _generation) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshFromNetwork() async {
    if (!mounted || _isLoading) return;
    final generation = ++_generation;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final refreshed = <Map<String, dynamic>>[];
      DocumentSnapshot? cursor;
      var hasMore = true;
      while (refreshed.isEmpty && hasMore) {
        Query query = FirebaseFirestore.instance
            .collection('courses')
            .where('university', isEqualTo: widget.selectedUni)
            .limit(_pageSize);
        if (cursor != null) query = query.startAfterDocument(cursor);
        final snapshot = await query.get().timeout(const Duration(seconds: 12));
        if (!mounted || generation != _generation) return;
        final docs = snapshot.docs;
        if (docs.isEmpty) {
          hasMore = false;
          break;
        }
        cursor = docs.last;
        hasMore = docs.length == _pageSize;
        refreshed.addAll(docs.map((doc) {
          final item = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
          item['id'] = doc.id;
          return item;
        }).where((item) => widget.selectedCollege == null ||
            (item['college'] ?? '').toString().trim() == widget.selectedCollege!.trim()));
      }
      await _applyLocalActivationSnapshots(widget.userUid, refreshed, 'courses');
      _lastDoc = cursor;
      _hasMore = hasMore;
      _items
        ..clear()
        ..addAll(refreshed);
      await _writeCatalogCache(
        _cacheKey,
        _items,
        lastDocumentId: _lastDoc?.id,
        hasMore: _hasMore,
      );
    } catch (error) {
      if (mounted && generation == _generation) _loadError = error.toString();
    } finally {
      if (mounted && generation == _generation) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_isLoading) {
        return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
      }
      if (_loadError != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
               Icon(Icons.cloud_off, color: HyAcademyPalette.warning, size: 38),
              const SizedBox(height: 10),
               Text('تعذر جلب المقررات. تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
                  textAlign: TextAlign.center, style: TextStyle(color: HyAcademyPalette.textSecondary)),
              const SizedBox(height: 10),
              ElevatedButton.icon(onPressed: _loadMore,
                  icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
            ]),
          ),
        );
      }
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
           Text('لا توجد مقررات منشورة لهذه الكلية حالياً.',
              style: TextStyle(color: HyAcademyPalette.textMuted)),
          TextButton.icon(
            onPressed: _isLoading ? null : _refreshFromNetwork,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('تحديث'),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshFromNetwork,
      color: HyAcademyPalette.accent,
      child: GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.62,
      ),
      itemCount: _items.length + (_hasMore || _loadError != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _items.length) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(16),
            child: _isLoading
                ?  CircularProgressIndicator(color: HyAcademyPalette.accent)
                : _loadError != null
                    ? TextButton.icon(onPressed: _loadMore,
                        icon: const Icon(Icons.refresh), label: const Text('فشل التحميل — أعد المحاولة'))
                    : _hasMore
                        ? ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                            icon:  Icon(Icons.download_rounded, color: HyAcademyPalette.onAccent),
                            label:  Text('تحميل المزيد', style: TextStyle(color: HyAcademyPalette.onAccent)),
                            onPressed: _loadMore,
                          )
                        :  Text('لا توجد عناصر إضافية', style: TextStyle(color: HyAcademyPalette.textMuted)),
          ));
        }

        final course = _items[index];
        final unlockedMap = course['unlockedUsers'] as Map?;
        final userUnlockInfo = unlockedMap?[widget.userUid] ?? unlockedMap?[widget.userName];
        final isUnlocked = isSubscriptionActive(userUnlockInfo);
        final description = (course['description'] ?? '').toString().trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (isUnlocked) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CoursePlayerScreen(
                      course: course, isAdmin: widget.isAdmin, userUid: widget.userUid,
                      adminPerms: widget.adminPerms,
                    )));
                  } else {
                    widget.onActivationTap(course);
                  }
                },
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: HyAcademyPalette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.accent, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if ((course['imageUrl'] ?? '').toString().trim().isNotEmpty)
                        SizedBox(
                          height: 82,
                          width: double.infinity,
                          child: CachedNetworkImage(
                            imageUrl: course['imageUrl'].toString(),
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(Icons.school_rounded, color: HyAcademyPalette.accent, size: 30),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 82,
                          child: Center(
                            child: Icon(isUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                                color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.accent, size: 30),
                          ),
                        ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(course['title']?.toString() ?? 'مقرر',
                                style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 6),
                              Text(course['price']?.toString() ?? '',
                                style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.w900, fontSize: 11)),
                              if (!isUnlocked)
                                Text('🔒 مقرر مقفل', style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (description.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  title: Text('عرض النبذة', textAlign: TextAlign.center,
                    style: TextStyle(color: HyAcademyPalette.accent, fontSize: 10, fontWeight: FontWeight.bold)),
                  trailing: Icon(Icons.keyboard_arrow_down, color: HyAcademyPalette.accent, size: 18),
                  children: [Text(description, textAlign: TextAlign.center,
                    maxLines: 5, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 10))],
                ),
              ),
          ],
        );
      },
      ),
    );
  }
}

class _PaginatedTrainingCoursesGrid extends StatefulWidget {
  final String selectedCategory;
  final String selectedSubCategory;
  final String userName;
  final String userUid;
  final bool isAdmin;
  final List<String> adminPerms;
  final Function(Map<String, dynamic>) onActivationTap;

  const _PaginatedTrainingCoursesGrid({
    required this.selectedCategory,
    required this.selectedSubCategory,
    required this.userName,
    required this.userUid,
    required this.isAdmin,
    required this.adminPerms,
    required this.onActivationTap,
  });

  @override
  State<_PaginatedTrainingCoursesGrid> createState() => _PaginatedTrainingCoursesGridState();
}

class _PaginatedTrainingCoursesGridState extends State<_PaginatedTrainingCoursesGrid> {
  final List<Map<String, dynamic>> _items = [];
  DocumentSnapshot? _lastDoc;
  bool _isLoading = false;
  bool _hasMore = true;
  String? _loadError;
  final int _pageSize = 20;
  int _generation = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String get _cacheKey => 'catalog_training_${widget.selectedCategory}_${widget.selectedSubCategory}';

  @override
  void initState() {
    super.initState();
    _restoreCacheThenLoad();
  }

  Future<void> _restoreCacheThenLoad() async {
    final cache = await _readCatalogCache(_cacheKey);
    if (!mounted) return;
    if (cache != null) {
      final cached = (cache['items'] as List).cast<Map<String, dynamic>>();
      await _applyLocalActivationSnapshots(widget.userUid, cached, 'training_courses');
      _lastDoc = await _cachedCatalogCursor('training_courses', cache['lastDocumentId']?.toString());
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(cached);
        _hasMore = cache['hasMore'] == true;
      });
      return;
    }
    _loadMore();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _PaginatedTrainingCoursesGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory || oldWidget.selectedSubCategory != widget.selectedSubCategory) {
      _generation++;
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _loadError = null;
      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _restoreCacheThenLoad();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore || !mounted) return;
    final generation = _generation;
    setState(() { _isLoading = true; _loadError = null; });
    try {
      final initialItemCount = _items.length;
      while (mounted && _hasMore && _items.length == initialItemCount) {
        Query query = FirebaseFirestore.instance
            .collection('training_courses')
            .where('category', isEqualTo: widget.selectedCategory)
            .limit(_pageSize);
        if (_lastDoc != null) query = query.startAfterDocument(_lastDoc!);
        final snap = await query.get().timeout(const Duration(seconds: 12));
        if (!mounted || generation != _generation) return;
        final docs = snap.docs;
        if (docs.isEmpty) { _hasMore = false; break; }

        final pageItems = docs.map((doc) {
          final data = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
          data['id'] = doc.id;
          return data;
        }).where((course) {
          if (widget.selectedSubCategory == 'عام') return true;
          return (course['subCategory'] ?? '').toString().trim() ==
              widget.selectedSubCategory.trim();
        }).toList();
        final existingIds = _items.map((item) => item['id']).toSet();
        _items.addAll(pageItems.where((item) => !existingIds.contains(item['id'])));
        _lastDoc = docs.last;
        _hasMore = docs.length == _pageSize;
        if (_items.isNotEmpty || !_hasMore) break;
      }
      await _writeCatalogCache(
        _cacheKey,
        _items,
        lastDocumentId: _lastDoc?.id,
        hasMore: _hasMore,
      );
    } catch (e, st) {
      debugPrint('Load training courses error: $e\n$st');
      if (mounted && generation == _generation) _loadError = e.toString();
    } finally {
      if (mounted && generation == _generation) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshFromNetwork() async {
    if (!mounted || _isLoading) return;
    final generation = ++_generation;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final refreshed = <Map<String, dynamic>>[];
      DocumentSnapshot? cursor;
      var hasMore = true;
      while (refreshed.isEmpty && hasMore) {
        Query query = FirebaseFirestore.instance
            .collection('training_courses')
            .where('category', isEqualTo: widget.selectedCategory)
            .limit(_pageSize);
        if (cursor != null) query = query.startAfterDocument(cursor);
        final snapshot = await query.get().timeout(const Duration(seconds: 12));
        if (!mounted || generation != _generation) return;
        final docs = snapshot.docs;
        if (docs.isEmpty) {
          hasMore = false;
          break;
        }
        cursor = docs.last;
        hasMore = docs.length == _pageSize;
        refreshed.addAll(docs.map((doc) {
          final item = Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
          item['id'] = doc.id;
          return item;
        }).where((item) => widget.selectedSubCategory == 'عام' ||
            (item['subCategory'] ?? '').toString().trim() == widget.selectedSubCategory.trim()));
      }
      await _applyLocalActivationSnapshots(widget.userUid, refreshed, 'training_courses');
      _lastDoc = cursor;
      _hasMore = hasMore;
      _items
        ..clear()
        ..addAll(refreshed);
      await _writeCatalogCache(
        _cacheKey,
        _items,
        lastDocumentId: _lastDoc?.id,
        hasMore: _hasMore,
      );
    } catch (error) {
      if (mounted && generation == _generation) _loadError = error.toString();
    } finally {
      if (mounted && generation == _generation) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_isLoading) return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
      if (_loadError != null) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
             Icon(Icons.cloud_off, color: HyAcademyPalette.warning, size: 38),
            const SizedBox(height: 10),
             Text('تعذر جلب الدورات التدريبية. تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
                textAlign: TextAlign.center, style: TextStyle(color: HyAcademyPalette.textSecondary)),
            const SizedBox(height: 10),
            ElevatedButton.icon(onPressed: _loadMore, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
          ]),
        ));
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('لا توجد دورات تدريبية منشورة لهذا التخصص حالياً.',
                style: TextStyle(color: HyAcademyPalette.textMuted)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _isLoading ? null : _refreshFromNetwork,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('تحديث'),
            ),
          ],
        ),
      );
    }

    final query = _searchQuery.trim().toLowerCase();
    final filteredItems = _items.where((course) {
      if (query.isEmpty) return true;
      final searchable = [
        course['title'], course['description'], course['category'], course['subCategory'],
      ].map((value) => (value ?? '').toString().toLowerCase()).join(' ');
      return searchable.contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            style:  TextStyle(color: HyAcademyPalette.textPrimary),
            decoration: InputDecoration(
              hintText: 'ابحث عن دورة تدريبية أو تخصص...',
              prefixIcon:  Icon(Icons.search, color: HyAcademyPalette.accent),
              suffixIcon: _searchQuery.isEmpty ? null : IconButton(
                icon:  Icon(Icons.close, color: HyAcademyPalette.textSecondary),
                onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); },
              ),
              filled: true,
              fillColor: HyAcademyPalette.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Expanded(
          child: filteredItems.isEmpty && _items.isNotEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                     Text('لا توجد نتائج مطابقة ضمن الدورات المحمّلة.',
                      style: TextStyle(color: HyAcademyPalette.textSecondary), textAlign: TextAlign.center),
                    if (_hasMore) TextButton.icon(
                      onPressed: _isLoading ? null : _loadMore,
                      icon: const Icon(Icons.download), label: const Text('تحميل المزيد للبحث فيها'),
                    ),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _refreshFromNetwork,
                  color: HyAcademyPalette.accent,
                  child: GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.62,
      ),
      itemCount: filteredItems.length + (_hasMore || _loadError != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == filteredItems.length) {
          return Center(child: _isLoading
              ?  CircularProgressIndicator(color: HyAcademyPalette.accent)
              : _loadError != null
                  ? TextButton.icon(onPressed: _loadMore, icon: const Icon(Icons.refresh), label: const Text('فشل التحميل — أعد المحاولة'))
                  : _hasMore
                      ? ElevatedButton.icon(onPressed: _loadMore,
                          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                          icon:  Icon(Icons.download_rounded, color: HyAcademyPalette.onAccent),
                          label:  Text('تحميل المزيد', style: TextStyle(color: HyAcademyPalette.onAccent)))
                      :  Text('لا توجد عناصر إضافية', style: TextStyle(color: HyAcademyPalette.textMuted)));
        }

        final course = filteredItems[index];
        final unlockedMap = course['unlockedUsers'] as Map?;
        final userUnlockInfo = unlockedMap?[widget.userUid] ?? unlockedMap?[widget.userName];
        final isUnlocked = isSubscriptionActive(userUnlockInfo);
        final imageUrl = (course['imageUrl'] ?? '').toString();
        final description = (course['description'] ?? '').toString().trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (isUnlocked) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => CoursePlayerScreen(
                      course: course, isAdmin: widget.isAdmin, userUid: widget.userUid,
                      adminPerms: widget.adminPerms, collection: 'training_courses',
                    )));
                  } else {
                    widget.onActivationTap(course);
                  }
                },
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: HyAcademyPalette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.accent, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (imageUrl.isNotEmpty)
                        SizedBox(
                          height: 82,
                          width: double.infinity,
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(isUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                                  color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.accent, size: 30),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 82,
                          child: Center(
                            child: Icon(isUnlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                                color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.accent, size: 30),
                          ),
                        ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(course['title']?.toString() ?? '',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: HyAcademyPalette.textPrimary),
                                textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 6),
                              Text(isUnlocked ? 'مفعلة (صالح 4 أشهر) ✅' : (course['price'] ?? '${course['priceNum'] ?? 25000} ل.س').toString(),
                                style: TextStyle(color: isUnlocked ? HyAcademyPalette.success : HyAcademyPalette.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (description.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  title: Text('عرض النبذة', textAlign: TextAlign.center,
                    style: TextStyle(color: HyAcademyPalette.accent, fontSize: 10, fontWeight: FontWeight.bold)),
                  trailing: Icon(Icons.keyboard_arrow_down, color: HyAcademyPalette.accent, size: 18),
                  children: [Text(description, textAlign: TextAlign.center,
                    maxLines: 5, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 10))],
                ),
              ),
          ],
        );
      },
                  ),
                ),
        ),
      ],
    );
  }
}

class AdminDashboard extends StatefulWidget {
  final String adminName;
  final List<String> adminPerms;

  const AdminDashboard({super.key, required this.adminName, required this.adminPerms});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedTab = 0;

  Future<void> _chooseBunnyVideoFor(
    TextEditingController controller,
    String section, {
    String? videoTitle,
    String courseId = 'draft',
  }) async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: false,
        withReadStream: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final pickedFile = picked.files.single;
      final length = pickedFile.size;
      if (length <= 0) throw StateError('ملف الفيديو فارغ أو تعذرت قراءة حجمه');
      if (kIsWeb && pickedFile.bytes == null && pickedFile.readStream == null) {
        throw StateError('لم يُرجع المتصفح bytes أو Stream للملف. أعد اختيار الفيديو.');
      }
      final title = (videoTitle ?? '').trim().isNotEmpty
          ? videoTitle!.trim()
          : pickedFile.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      if (!mounted) return;
      final progress = ValueNotifier<double>(0);
      final upload = BunnyStreamService().uploadVideo(
        fileName: pickedFile.name,
        length: length,
        openRead: () => openPickedFileStream(
          path: kIsWeb ? null : pickedFile.path,
          bytes: pickedFile.bytes,
          readStream: pickedFile.readStream,
        ),
        title: title,
        section: section,
        courseId: courseId,
        onProgress: (sent, total) {
          if (total > 0) {
            progress.value = (sent / total).clamp(0.0, 1.0).toDouble();
          }
        },
      );
      final result = await showDialog<Map<String, dynamic>>(
        context: context, barrierDismissible: false,
        builder: (dialogContext) => FutureBuilder<Map<String, dynamic>>(
          future: upload,
          builder: (ctx, snapshot) {
            if (snapshot.hasError) { return AlertDialog(
              backgroundColor: HyAcademyPalette.surface, title:  Text('فشل رفع الفيديو', style: TextStyle(color: HyAcademyPalette.textPrimary)),
              content: Text('${snapshot.error}', style:  TextStyle(color: HyAcademyPalette.textSecondary)),
              actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))]); }
            if (snapshot.hasData) { return AlertDialog(
              backgroundColor: HyAcademyPalette.surface, title:  Text('اكتمل الرفع', style: TextStyle(color: HyAcademyPalette.textPrimary)),
              content:  Text('تم رفع الفيديو وحفظ بياناته في سجل Bunny. احفظ الكورس لنشر videoGuid داخل المحاضرة.', style: TextStyle(color: HyAcademyPalette.textSecondary)),
              actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, snapshot.data), child: const Text('تم'))]); }
            return AlertDialog(
              backgroundColor: HyAcademyPalette.surface, title:  Text('جاري رفع الفيديو إلى Bunny', style: TextStyle(color: HyAcademyPalette.textPrimary)),
              content: ValueListenableBuilder<double>(valueListenable: progress, builder: (_, value, __) => Column(mainAxisSize: MainAxisSize.min, children: [
                LinearProgressIndicator(value: value > 0 ? value : null), const SizedBox(height: 10),
                Text('${(value * 100).toStringAsFixed(0)}%', style:  TextStyle(color: HyAcademyPalette.textPrimary)),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    picked.files.single.name,
                    textAlign: TextAlign.left,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                  ),
                ),
              ])));
          }),
      );
      progress.dispose();
      if (result != null) {
        controller.text = (result['videoGuid'] ?? '').toString();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم رفع الفيديو. احفظ الكورس لتثبيت الربط.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل رفع الفيديو: $e')));
    }
  }

  Future<void> _deleteBunnyVideoFor(TextEditingController controller) async {
    final guid = controller.text.trim();
    if (guid.isEmpty) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: HyAcademyPalette.surface, title:  Text('حذف الفيديو؟', style: TextStyle(color: HyAcademyPalette.textPrimary)),
      content:  Text('سيتم حذف الفيديو نهائياً من Bunny Stream وإزالة مرجعه من Firestore.', style: TextStyle(color: HyAcademyPalette.textSecondary)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), TextButton(onPressed: () => Navigator.pop(ctx, true), child:  Text('حذف', style: TextStyle(color: HyAcademyPalette.error)))]));
    if (confirmed != true) return;
    try { await BunnyStreamService().deleteVideo(guid); controller.clear(); if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الفيديو من Bunny وFirestore'))); }
    catch(e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حذف الفيديو: $e'))); }
  }

  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  String _productCurrency = 'ل.س';
  final _descController = TextEditingController();
  String _productImageUrl = '';
  bool _isUploadingProductImage = false;
  final _discountController = TextEditingController();
  String selectedCat = 'عمارة';

  final _bundleTitleController = TextEditingController();
  final _bundlePriceController = TextEditingController();
  String _bundleCurrency = 'ل.س';
  final _bundleDescController = TextEditingController();
  String _bundleImageUrl = '';
  bool _isUploadingBundleImage = false;
  final _bundleDiscountController = TextEditingController();
  String selectedBundleCat = 'عمارة';

  final _adUrlController = TextEditingController();
  bool _isAdVideo = false;
  bool _isAdActive = true;
  bool _isUploadingAdVideo = false;
  String _adStoragePath = '';
  String _previousAdStoragePath = '';
  final Set<String> _hiddenBroadcastNotificationIds = <String>{};

final _courseTitleController = TextEditingController();
  final _courseDescriptionController = TextEditingController();
  final _coursePriceController = TextEditingController();
  final _courseCodesCountController = TextEditingController(text: '50');
  String _courseCurrency = 'ل.س';
  String _courseImageUrl = '';
  bool _isUploadingCourseImage = false;
  String _coursePdfUrl = '';
  String selectedUniForCourse = globalUniversities.first;
  String selectedCollegeForCourse = 'هندسة معلوماتية';

  List<Map<String, dynamic>> lectureControllers = [
    {
      'title': TextEditingController(text: 'المحاضرة الأولى'),
      'url': TextEditingController(),
      'pdf': '',
      'questionBank': '',
      'isUploadingPdf': false,
      'isUploadingQB': false,
    }
  ];

  // متحكمات قسم الدورات التدريبية لسوق العمل (بنفس نظام المواد الجامعية تماماً)
  final _trainingCourseTitleController = TextEditingController();
  final _trainingCourseDescriptionController = TextEditingController();
  final _trainingCoursePriceController = TextEditingController();
  final _trainingCourseCodesCountController = TextEditingController(text: '50');
  String _trainingCourseCurrency = 'ل.س';
  String _trainingCourseImageUrl = '';
  String _trainingCoursePdfUrl = '';
  bool _isUploadingTrainingCourseImage = false;
  String _selectedTrainingCategory = '';
  String _selectedTrainingSubCategory = '';
  List<Map<String, dynamic>> _trainingLectureControllers = [
    {
      'title': TextEditingController(text: 'المحاضرة الأولى'),
      'url': TextEditingController(),
      'pdf': '',
      'questionBank': '',
      'isUploadingPdf': false,
      'isUploadingQB': false,
    }
  ];


  List<String> trainingCategories = [];
  Map<String, List<String>> trainingSubCategories = {};

  final TextEditingController _salesSearchController = TextEditingController();
  Stream<QuerySnapshot<Map<String, dynamic>>>? _salesLogStreamCache;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _salesStatsStreamCache;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _broadcastNotificationStreamCache;
  String salesSearchQuery = '';
  String salesDateFilter = 'الكل';
  final Set<String> _selectedSalesIds = {};

  final TextEditingController _whatsappController = TextEditingController(text: '963967834966');
  final TextEditingController _notifTitleController = TextEditingController();
  final TextEditingController _notifBodyController = TextEditingController();
  String _notifTargetSection = 'الجميع (كل الطلاب)';

  String statsFilterUni = 'الكل';
  String statsFilterCollege = 'الكل';

  bool permStore = true;
  bool permBundles = true;
  bool permCourses = true;
  bool permCodes = true;
  bool permSales = true;
  bool permStats = true;
  bool permSubAdmins = true;
  bool permAds = true;
  bool permWhatsapp = true;
  bool permNotif = true;
  bool permTrainingCourses = true;
  bool permTrainingCodes = true;
  bool permScreenCaptureBypass = false;

  Stream<QuerySnapshot<Map<String, dynamic>>> get _salesLogStream =>
      _salesLogStreamCache ??= FirebaseFirestore.instance
          .collection('sales_log')
          .orderBy('purchasedAt', descending: true)
          .limit(200)
          .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> get _salesStatsStream =>
      _salesStatsStreamCache ??= FirebaseFirestore.instance
          .collection('sales_log')
          .orderBy('purchasedAt', descending: true)
          .limit(500)
          .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> get _broadcastNotificationStream =>
      _broadcastNotificationStreamCache ??= FirebaseFirestore.instance
          .collection('broadcast_notifications')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots();

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadActiveAdBanner();
    _loadTrainingCategories();
    if (!widget.adminPerms.contains('all') && widget.adminPerms.isNotEmpty) {
      for (int i = 0; i < 12; i++) {
        if (_hasPermissionForTab(i)) {
          _selectedTab = i;
          break;
        }
      }
    }
  }

  Future<void> _loadTrainingCategories() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('training_categories')
          .orderBy('name')
          .limit(100)
          .get();
      final cats = <String>[];
      final subsMap = <String, List<String>>{};
      for (var doc in snap.docs) {
        final data = doc.data();
        final name = (data['name'] ?? '').toString();
        if (name.isNotEmpty) {
          cats.add(name);
          subsMap[name] = List<String>.from(data['subCategories'] ?? []);
        }
      }
      setState(() {
        trainingCategories = cats;
        trainingSubCategories = subsMap;
        if (trainingCategories.isNotEmpty &&
            (_selectedTrainingCategory.isEmpty ||
                !trainingCategories.contains(_selectedTrainingCategory))) {
          _selectedTrainingCategory = trainingCategories.first;
          final subs = trainingSubCategories[_selectedTrainingCategory] ?? [];
          _selectedTrainingSubCategory = subs.isNotEmpty ? subs.first : '';
        }
      });
    } catch (e) {
      debugPrint('Error loading training categories: $e');
    }
  }

  static const int _supabaseFreeMaxFileBytes = 50 * 1000 * 1000;

  void _showSupabaseFileLimitMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('حجم الملف يتجاوز حد الرفع المجاني في Supabase (50 MB).'),
      ),
    );
  }

  bool _hasPermissionForTab(int tabIndex) {
    if (widget.adminPerms.contains('all')) return true;
    switch (tabIndex) {
      case 0:
        return widget.adminPerms.contains('store');
      case 1:
        return widget.adminPerms.contains('bundles');
      case 2:
        return widget.adminPerms.contains('courses');
      case 3:
        return widget.adminPerms.contains('codes');
      case 4:
        return widget.adminPerms.contains('sales');
      case 5:
        return widget.adminPerms.contains('stats');
      case 6:
        return widget.adminPerms.contains('subAdmins');
      case 7:
        return widget.adminPerms.contains('ads');
      case 8:
        return widget.adminPerms.contains('whatsapp');
      case 9:
        return widget.adminPerms.contains('notif');
      case 10:
        return widget.adminPerms.contains('trainingCourses');
      case 11:
        return widget.adminPerms.contains('trainingCodes');
      default:
        return false;
    }
  }

  void _loadSettings() async {
    DocumentSnapshot doc =
        await FirebaseFirestore.instance.collection('settings').doc('app_config').get();
    if (doc.exists && doc.data() != null) {
      var data = doc.data() as Map<String, dynamic>;
      if (data['whatsapp'] != null) {
        setState(() {
          _whatsappController.text = data['whatsapp'];
        });
      }
    }
  }

  void _loadActiveAdBanner() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('ads')
          .doc('main_banner')
          .get()
          .timeout(const Duration(seconds: 10));
      if (!mounted || !doc.exists || doc.data() == null) return;
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _adUrlController.text = (data['url'] ?? '').toString();
        _isAdVideo = data['isVideo'] == true;
        _isAdActive = data['isActive'] != false;
        _adStoragePath = (data['storagePath'] ?? '').toString();
        _previousAdStoragePath = _adStoragePath;
      });
    } catch (error) {
      debugPrint('Active ad banner load deferred: $error');
    }
  }

  /// رفع صورة موحد إلى بكيت "images" في Supabase Storage
  /// يدعم المنتجات، الباكيجات، والدورات التدريبية عبر معامل folder
  Future<String?> _uploadImageToSupabase({
    required String folder,
    required void Function(bool) setLoading,
  }) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        maxHeight: 1440,
        imageQuality: 78,
      );
      if (image == null) return null;

      final imageSize = await image.length();
      if (imageSize > _supabaseFreeMaxFileBytes) {
        _showSupabaseFileLimitMessage();
        return null;
      }

      setLoading(true);

      // رفع إلى بكيت "images" في Supabase Storage.
      String fileName = '$folder/${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bytes = await image.readAsBytes();
      if (bytes.lengthInBytes > _supabaseFreeMaxFileBytes) {
        setLoading(false);
        _showSupabaseFileLimitMessage();
        return null;
      }

      await Supabase.instance.client.storage.from('images').uploadBinary(
        fileName, bytes,
        fileOptions: const FileOptions(cacheControl: '31536000', contentType: 'image/jpeg', upsert: false),
      );
      String downloadUrl = Supabase.instance.client.storage.from('images').getPublicUrl(fileName);

      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفع الصورة بنجاح وتخزينها! ✅')),
      );

      return downloadUrl;
    } catch (e) {
      setLoading(false);
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'فشل رفع الصورة: تأكد من اتصال الإنترنت أو حجم الملف أو صيغته ($e)',
          ),
        ),
      );
      return null;
    }
  }


  void _saveWhatsAppSettings() async {
    await FirebaseFirestore.instance.collection('settings').doc('app_config').set({
      'whatsapp': _whatsappController.text.trim(),
    }, SetOptions(merge: true));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم تحديث رقم الواتساب بنجاح! 📱')));
  }

  Future<void> _pickAndUploadAdVideo() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: false,
        withReadStream: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final pickedFile = picked.files.single;
      final extension = pickedFile.extension?.toLowerCase() ?? pickedFile.name.split('.').last.toLowerCase();
      if (extension != 'mp4') throw const FormatException('اختر ملف فيديو بصيغة MP4 فقط.');
      final length = pickedFile.size;
      if (length <= 0) throw StateError('ملف الفيديو فارغ.');
      if (length > _supabaseFreeMaxFileBytes) {
        _showSupabaseFileLimitMessage();
        return;
      }
      if (mounted) setState(() => _isUploadingAdVideo = true);
      final bytes = await readPickedFileBytes(
        path: kIsWeb ? null : pickedFile.path,
        bytes: pickedFile.bytes,
        readStream: pickedFile.readStream,
        expectedLength: length,
      );
      final safeName = pickedFile.name
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final storagePath = 'ads/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await Supabase.instance.client.storage.from('images').uploadBinary(
        storagePath,
        bytes,
        fileOptions: const FileOptions(
          cacheControl: '3600',
          contentType: 'video/mp4',
          upsert: false,
        ),
      );
      final publicUrl = Supabase.instance.client.storage.from('images').getPublicUrl(storagePath);
      if (!mounted) return;
      setState(() {
        _adUrlController.text = publicUrl;
        _adStoragePath = storagePath;
        _isAdVideo = true;
        _isAdActive = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفع فيديو الإعلان إلى Supabase. اضغط حفظ ونشر لتفعيله.')) ,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر رفع فيديو الإعلان: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAdVideo = false);
    }
  }

  void _saveAdBanner() async {
    final url = _adUrlController.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رابط الإعلان أو رفع ملف MP4 من الجهاز.')),
      );
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('ads').doc('main_banner').set({
        'url': url,
        'isVideo': _isAdVideo,
        'isActive': _isAdActive,
        'storageBucket': _adStoragePath.isEmpty ? '' : 'images',
        'storagePath': _adStoragePath,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final oldPath = _previousAdStoragePath;
      if (oldPath.isNotEmpty && oldPath != _adStoragePath) {
        try {
          await Supabase.instance.client.storage.from('images').remove([oldPath]);
        } catch (cleanupError) {
          debugPrint('Previous ad asset cleanup failed: $cleanupError');
        }
      }
      _previousAdStoragePath = _adStoragePath;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الإعلان ونشره في المتجر.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ الإعلان: $error')),
        );
      }
    }
  }

  void _deleteAdBanner() async {
    final ref = FirebaseFirestore.instance.collection('ads').doc('main_banner');
    final previousUrl = _adUrlController.text;
    final previousStoragePath = _adStoragePath;
    final retainedStoragePath = _previousAdStoragePath;
    final previousIsVideo = _isAdVideo;
    final previousIsActive = _isAdActive;

    // Hide the banner immediately; restore the form if remote deletion fails.
    _adUrlController.clear();
    if (mounted) {
      setState(() {
        _adStoragePath = '';
        _previousAdStoragePath = '';
        _isAdVideo = false;
        _isAdActive = false;
      });
    }

    try {
      final snap = await ref.get().timeout(const Duration(seconds: 12));
      final data = snap.data() ?? <String, dynamic>{};
      final storedPath = (data['storagePath'] ?? previousStoragePath).toString().trim();
      String legacyPath = '';
      final legacyUrl = (data['url'] ?? previousUrl).toString();
      const marker = '/storage/v1/object/public/images/';
      final markerIndex = legacyUrl.indexOf(marker);
      if (markerIndex >= 0) {
        legacyPath = Uri.decodeComponent(legacyUrl.substring(markerIndex + marker.length));
      }
      final paths = <String>{
        if (storedPath.isNotEmpty) storedPath,
        if (legacyPath.isNotEmpty) legacyPath,
        if (previousStoragePath.isNotEmpty) previousStoragePath,
        if (retainedStoragePath.isNotEmpty) retainedStoragePath,
      }.toList();
      if (paths.isNotEmpty) {
        await Supabase.instance.client.storage
            .from('images')
            .remove(paths)
            .timeout(const Duration(seconds: 20));
      }
      if (snap.exists) {
        await ref.delete().timeout(const Duration(seconds: 12));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الإعلان وسجلّه وملف Supabase المرتبط به.')),
      );
    } catch (error) {
      if (mounted) {
        _adUrlController.text = previousUrl;
        setState(() {
          _adStoragePath = previousStoragePath;
          _previousAdStoragePath = retainedStoragePath;
          _isAdVideo = previousIsVideo;
          _isAdActive = previousIsActive;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إكمال الحذف من Firestore أو Supabase؛ أُعيدت بيانات الإعلان لتتمكن من المحاولة مجدداً: $error')),
        );
      }
    }
  }

  Future<void> _deleteBroadcastNotification(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final id = doc.id;
    if (_hiddenBroadcastNotificationIds.contains(id)) return;
    setState(() => _hiddenBroadcastNotificationIds.add(id));
    try {
      // Firestore applies the deletion to its local view immediately and
      // queues the write for synchronization when connectivity returns.
      await FirebaseFirestore.instance
          .collection('broadcast_notifications')
          .doc(id)
          .delete();
    } catch (error) {
      if (mounted) {
        setState(() => _hiddenBroadcastNotificationIds.remove(id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حذف الإشعار من سجل Firestore: $error')),
        );
      }
    }
  }

  void _sendFcmBroadcast() async {
    String title = _notifTitleController.text.trim();
    String body = _notifBodyController.text.trim();

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('الرجاء إدخال عنوان ونص الإشعار')));
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('broadcast_notifications').add({
        'title': title,
        'message': body,
        'targetSection': _notifTargetSection,
        'sentBy': widget.adminName,
        'timestamp': FieldValue.serverTimestamp(),
      });

      addAppNotification(
        targetUserName: '',
        title: title,
        message: '[$_notifTargetSection] $body',
        icon: Icons.campaign_rounded,
        iconColor: HyAcademyPalette.accent,
      );

      _notifTitleController.clear();
      _notifBodyController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم إرسال الإشعار بنجاح إلى ($_notifTargetSection)! 🚀'),
          backgroundColor: HyAcademyPalette.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء إرسال الإشعار: $e')),
      );
    }
  }

  void _saveProduct() async {
    if (_titleController.text.isEmpty || _priceController.text.isEmpty) return;
    int priceNum = int.tryParse(_priceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    String formattedPrice = '$priceNum $_productCurrency';

    await FirebaseFirestore.instance.collection('products').add({
      'title': _titleController.text.trim(),
      'price': formattedPrice,
      'priceNum': priceNum,
      'currency': _productCurrency,
      'category': selectedCat,
      'discountBadge': _discountController.text.trim(),
      'image': _productImageUrl.isNotEmpty
          ? _productImageUrl
          : 'https://images.unsplash.com/photo-1581291518633-83b4ebd1d83e?w=400',
      'description': _descController.text.trim(),
    });

    await _invalidateCatalogCaches();
    await FirebaseFirestore.instance.collection('broadcast_notifications').add({
      'title': 'تم نشر منتج جديد في المتجر 🛒',
      'message': 'تمت إضافة (${_titleController.text.trim()}) إلى قسم ($selectedCat). تصفحه الآن!',
      'targetSection': 'المتجر',
      'timestamp': FieldValue.serverTimestamp(),
    });

    addAppNotification(
      targetUserName: '',
      title: 'تم نشر منتج جديد في المتجر 🛒',
      message: 'تمت إضافة (${_titleController.text.trim()}) إلى قسم ($selectedCat). تصفحه الآن!',
      icon: Icons.shopping_bag_rounded,
      iconColor: HyAcademyPalette.accent,
    );

    _titleController.clear();
    _priceController.clear();
    _discountController.clear();
    _descController.clear();
    _productImageUrl = '';
    setState(() {});
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تمت إضافة المنتج ونشر الإشعار بنجاح')));
  }

  void _saveBundle() async {
    if (_bundleTitleController.text.isEmpty || _bundlePriceController.text.isEmpty) return;
    int priceNum =
        int.tryParse(_bundlePriceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    String formattedPrice = '$priceNum $_bundleCurrency';

    await FirebaseFirestore.instance.collection('bundles').add({
      'title': _bundleTitleController.text.trim(),
      'price': formattedPrice,
      'priceNum': priceNum,
      'currency': _bundleCurrency,
      'category': selectedBundleCat,
      'discountBadge': _bundleDiscountController.text.trim(),
      'image': _bundleImageUrl.isNotEmpty
          ? _bundleImageUrl
          : 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=400',
      'description': _bundleDescController.text.trim(),
      'isBundle': true,
    });

    await _invalidateCatalogCaches();
    await FirebaseFirestore.instance.collection('broadcast_notifications').add({
      'title': 'عرض أو باكدج جديد في المتجر 🎁',
      'message': 'تم إطلاق عرض مميز (${_bundleTitleController.text.trim()}). تفقده في قسم العروض!',
      'targetSection': 'المتجر - العروض',
      'timestamp': FieldValue.serverTimestamp(),
    });

    addAppNotification(
      targetUserName: '',
      title: 'عرض أو باكدج جديد في المتجر 🎁',
      message: 'تم إطلاق عرض مميز (${_bundleTitleController.text.trim()}). تفقده في قسم العروض!',
      icon: Icons.local_offer_rounded,
      iconColor: HyAcademyPalette.accent,
    );

    _bundleTitleController.clear();
    _bundlePriceController.clear();
    _bundleDiscountController.clear();
    _bundleDescController.clear();
    _bundleImageUrl = '';
    setState(() {});
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تم نشر العرض/الباكدج بنجاح!')));
  }

  void _saveCourse() async {
    if (_courseTitleController.text.isEmpty) return;

    var lecturesList = <Map<String, dynamic>>[];
    for (var lec in lectureControllers) {
      String title = (lec['title'] as TextEditingController).text.trim();
      String url = (lec['url'] as TextEditingController).text.trim();
      final pdf = (lec['pdfCtrl'] is TextEditingController
          ? (lec['pdfCtrl'] as TextEditingController).text
          : (lec['pdf'] ?? '')).toString().trim();
      final qb = (lec['questionBankCtrl'] is TextEditingController
          ? (lec['questionBankCtrl'] as TextEditingController).text
          : (lec['questionBank'] ?? '')).toString().trim();
      final videoGuid = url.trim();
      if (videoGuid.isNotEmpty || pdf.isNotEmpty || qb.isNotEmpty || title.isNotEmpty) {
        lecturesList.add({
          'title': title.isNotEmpty ? title : 'محاضرة',
          'videoGuid': videoGuid,
          'pdfUrl': pdf,
          'questionBankUrl': qb,
        });
      }
    }

    if (lecturesList.isEmpty) {
      lecturesList.add({
        'title': 'المحاضرة الأولى',
        'videoGuid': '',
        'pdfUrl': '',
        'questionBankUrl': ''
      });
    }

    int priceNum = int.tryParse(_coursePriceController.text) ?? 25000;
    String formattedPrice = '$priceNum $_courseCurrency';

    // قراءة عدد الأكواد من حقل الإدخال (افتراضي 50)
    int codesCount = int.tryParse(_courseCodesCountController.text) ?? 50;
    codesCount = codesCount.clamp(1, 1000); // حد أدنى 1، حد أقصى 1000 لتخفيف استهلاك حصة الكتابة المجانية

    // 1. إنشاء مستند الكورس أولاً للحصول على الـ ID
    final courseRef = FirebaseFirestore.instance.collection('courses').doc();
    final courseId = courseRef.id;

    // 2. توليد الأكواد وحفظهم في مجموعة course_codes باستخدام WriteBatch مقسم
    // Firestore يحد الدفعة الواحدة بـ 500 عملية، لذا نقسمها إلى دفعات
    const int batchSize = 500;
    final generatedCodes = <String>{};
    for (int batchStart = 0; batchStart < codesCount; batchStart += batchSize) {
      int batchEnd = (batchStart + batchSize).clamp(0, codesCount);
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (int i = batchStart; i < batchEnd; i++) {
        String code;
        do {
          code = (100000 + Random().nextInt(900000)).toString();
        } while (!generatedCodes.add(code));
        final codeData = {
          'code': code,
          'courseId': courseId,
          'isUsed': false,
          'isDisabled': false,
          'usedBy': null,
          'userUid': null,
          'usedAt': null,
          'durationDays': 120,
        };
        batch.set(FirebaseFirestore.instance.collection('course_codes').doc(code), codeData);
      }
      await batch.commit();
    }

    // 3. حفظ الكورس مع عدد الأكواد فقط (لا نخزن المصفوفة الضخمة في المستند)
    await courseRef.set({
      'title': _courseTitleController.text.trim(),
      'description': _courseDescriptionController.text.trim(),
      'imageUrl': _courseImageUrl,
      'university': selectedUniForCourse,
      'college': selectedCollegeForCourse,
      'priceNum': priceNum,
      'currency': _courseCurrency,
      'price': formattedPrice,
      'pdfUrl': _coursePdfUrl,
      'lectures': lecturesList,
      'codesCount': codesCount,
      'codes': [], // مصفوفة فارغة لتقليل حجم المستند
    });
    await _invalidateCatalogCaches();

    final universityVideoGuids = lecturesList
        .map((lecture) => (lecture['videoGuid'] ?? '').toString())
        .where((guid) => guid.isNotEmpty).toList();
    if (universityVideoGuids.isNotEmpty) {
      try {
        await BunnyStreamService().linkVideosToCourse(
          courseId: courseId, section: 'university', videoGuids: universityVideoGuids)
            .timeout(const Duration(seconds: 8));
      } catch (error) {
        debugPrint('Bunny course index sync (university) deferred: $error');
      }
    }

    await FirebaseFirestore.instance.collection('broadcast_notifications').add({
      'title': 'تم نشر كورس جامعي جديد 🎓',
      'message':
          'تم إضافة كورس (${_courseTitleController.text.trim()}) في تخصص ($selectedCollegeForCourse) لجامعة ($selectedUniForCourse).',
      'targetSection': 'الكورسات والمواد الجامعية',
      'timestamp': FieldValue.serverTimestamp(),
    });

    addAppNotification(
      targetUserName: '',
      title: 'تم نشر كورس جامعي جديد 🎓',
      message:
          'تم إضافة كورس (${_courseTitleController.text.trim()}) في تخصص ($selectedCollegeForCourse) لجامعة ($selectedUniForCourse).',
      icon: Icons.school_rounded,
      iconColor: HyAcademyPalette.accent,
    );

    _courseTitleController.clear();
    _courseDescriptionController.clear();
    _coursePriceController.clear();
    _courseImageUrl = '';
    _coursePdfUrl = '';
    setState(() {
      lectureControllers = [
        {
          'title': TextEditingController(text: 'المحاضرة الأولى'),
          'url': TextEditingController(),
          'pdf': '',
          'questionBank': '',
          'isUploadingPdf': false,
          'isUploadingQB': false,
        }
      ];
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم نشر المقرر، توليد $codesCount كود تفعيل في course_codes، وإرسال الإشعار بنجاح!')));
  }

  void _showManageUniversitiesDialog() {
    final newUniController = TextEditingController();
    final newCatController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: HyAcademyPalette.surface,
              title:  Text('إدارة الجامعات والكليات وأقسام المتجر',
                  style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 450,
                height: 450,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                       Text('إدارة الجامعات والتخصصات:',
                          style:
                              TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newUniController,
                              decoration:
                                  const InputDecoration(hintText: 'اسم جامعة جديدة...', filled: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              if (newUniController.text.trim().isNotEmpty) {
                                setState(() {
                                  globalUniversities.add(newUniController.text.trim());
                                  universityColleges[newUniController.text.trim()] = [
                                    'هندسة معلوماتية',
                                    'هندسة مدنية'
                                  ];
                                });
                                newUniController.clear();
                                setDialogState(() {});
                              }
                            },
                            child: const Text('إضافة'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...globalUniversities.map((uni) => ExpansionTile(
                            title: Text(uni,
                                style:  TextStyle(
                                    color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                            trailing: IconButton(
                              icon:  Icon(Icons.delete, color: HyAcademyPalette.error),
                              onPressed: () {
                                setState(() {
                                  globalUniversities.remove(uni);
                                  universityColleges.remove(uni);
                                });
                                setDialogState(() {});
                              },
                            ),
                            children: [
                              ...(universityColleges[uni] ?? []).map((college) => ListTile(
                                    title: Text(college,
                                        style:  TextStyle(color: HyAcademyPalette.textSecondary)),
                                  )),
                            ],
                          )),
                       Divider(color: HyAcademyPalette.divider, height: 30),
                       Text('إدارة أقسام المتجر:',
                          style:
                              TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: newCatController,
                              decoration: const InputDecoration(
                                  hintText: 'اسم قسم جديد للمتجر...', filled: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              if (newCatController.text.trim().isNotEmpty) {
                                setState(() {
                                  globalCategories.add(newCatController.text.trim());
                                  categoryIcons[newCatController.text.trim()] =
                                      Icons.folder_rounded;
                                });
                                newCatController.clear();
                                setDialogState(() {});
                              }
                            },
                            child: const Text('إضافة'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8.0,
                        children: globalCategories
                            .where((c) => c != 'الكل' && c != 'العروض')
                            .map((cat) => Chip(
                                  label: Text(cat),
                                  deleteIcon: const Icon(Icons.close, size: 16),
                                  onDeleted: () {
                                    setState(() {
                                      globalCategories.remove(cat);
                                    });
                                    setDialogState(() {});
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم الأدمن'),
      ),
      drawer: Drawer(
        backgroundColor: HyAcademyPalette.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration:  BoxDecoration(
                gradient: LinearGradient(colors: [HyAcademyPalette.accent, HyAcademyPalette.surface]),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/icon/icon.jpg',
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                           Icon(Icons.admin_panel_settings, size: 50, color: HyAcademyPalette.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(widget.adminName,
                      style:  TextStyle(
                          color: HyAcademyPalette.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                   Text('أقسام لوحة الأدمن',
                      style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            if (_hasPermissionForTab(0))
              ListTile(
                leading:  Icon(Icons.storefront, color: HyAcademyPalette.accent),
                title:  Text('إدارة المتجر', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 0,
                onTap: () {
                  setState(() => _selectedTab = 0);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(1))
              ListTile(
                leading:  Icon(Icons.local_offer, color: HyAcademyPalette.accent),
                title:  Text('العروض والباكدجات 🎁', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 1,
                onTap: () {
                  setState(() => _selectedTab = 1);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(2))
              ListTile(
                leading:  Icon(Icons.school, color: HyAcademyPalette.accent),
                title:  Text('الكورسات والمواد الجامعية',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 2,
                onTap: () {
                  setState(() => _selectedTab = 2);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(3))
              ListTile(
                leading:  Icon(Icons.vpn_key, color: HyAcademyPalette.accent),
                title:  Text('أكواد المواد الجامعية وإدارتها',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 3,
                onTap: () {
                  setState(() => _selectedTab = 3);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(10))
              ListTile(
                leading:  Icon(Icons.work_outline, color: HyAcademyPalette.accent),
                title:  Text('الدورات التدريبية لسوق العمل 🎓',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 10,
                onTap: () {
                  setState(() => _selectedTab = 10);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(11))
              ListTile(
                leading:  Icon(Icons.vpn_key_outlined, color: HyAcademyPalette.accent),
                title:  Text('أكواد الدورات التدريبية وإدارتها',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 11,
                onTap: () {
                  setState(() => _selectedTab = 11);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(4))
              ListTile(
                leading:  Icon(Icons.analytics, color: HyAcademyPalette.accent),
                title:  Text('سجل المبيعات والتاريخ', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 4,
                onTap: () {
                  setState(() => _selectedTab = 4);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(5))
              ListTile(
                leading:  Icon(Icons.bar_chart_rounded, color: HyAcademyPalette.accent),
                title:  Text('إحصاءات المواد والجامعات 📊',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 5,
                onTap: () {
                  setState(() => _selectedTab = 5);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(6))
              ListTile(
                leading:  Icon(Icons.admin_panel_settings, color: HyAcademyPalette.accent),
                title:  Text('إدارة المشرفين 👥', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 6,
                onTap: () {
                  setState(() => _selectedTab = 6);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(7))
              ListTile(
                leading:  Icon(Icons.video_collection_rounded, color: HyAcademyPalette.accent),
                title:  Text('إدارة الإعلانات 🎬', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 7,
                onTap: () {
                  setState(() => _selectedTab = 7);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(8))
              ListTile(
                leading:  Icon(Icons.settings_phone, color: HyAcademyPalette.accent),
                title:  Text('إعدادات الواتساب', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 8,
                onTap: () {
                  setState(() => _selectedTab = 8);
                  Navigator.pop(context);
                },
              ),
            if (_hasPermissionForTab(9))
              ListTile(
                leading:  Icon(Icons.campaign, color: HyAcademyPalette.accent),
                title:  Text('إرسال إشعار عام 🔔', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                selected: _selectedTab == 9,
                onTap: () {
                  setState(() => _selectedTab = 9);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
      body: _getSelectedBodyTab(),
    );
  }

  Future<void> _editManagedCourse(String collection, DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data() ?? <String, dynamic>{};
    final titleController = TextEditingController(text: (data['title'] ?? '').toString());
    final descriptionController = TextEditingController(text: (data['description'] ?? '').toString());
    final imageController = TextEditingController(text: (data['imageUrl'] ?? '').toString());
    final priceController = TextEditingController(text: (data['price'] ?? '').toString());
    final pdfController = TextEditingController(text: (data['pdfUrl'] ?? '').toString());
    final section = collection == 'training_courses' ? 'training' : 'university';
    final originalVideoGuids = <String>{};
    final deletedVideoGuids = <String>{};
    final lectureEditors = <Map<String, TextEditingController>>[];
    final savingAttachmentRows = <int>{};

    Map<String, TextEditingController> makeLectureEditor(Map<String, dynamic> lecture) {
      final videoGuid = (lecture['videoGuid'] ?? '').toString().trim();
      if (videoGuid.isNotEmpty) originalVideoGuids.add(videoGuid);
      return <String, TextEditingController>{
        'title': TextEditingController(text: (lecture['title'] ?? '').toString()),
        'videoGuid': TextEditingController(text: videoGuid),
        'pdfUrl': TextEditingController(text: (lecture['pdfUrl'] ?? lecture['pdf'] ?? '').toString()),
        'questionBankUrl': TextEditingController(
          text: (lecture['questionBankUrl'] ?? lecture['questionBank'] ?? '').toString(),
        ),
      };
    }

    final rawLectures = data['lectures'];
    if (rawLectures is List) {
      for (final item in rawLectures) {
        if (item is Map) lectureEditors.add(makeLectureEditor(Map<String, dynamic>.from(item)));
      }
    }
    if (lectureEditors.isEmpty) {
      lectureEditors.add(makeLectureEditor(<String, dynamic>{'title': 'المحاضرة الأولى'}));
    }

    Future<void> removeLectureAt(
      int index,
      BuildContext dialogContext,
      StateSetter setDialogState,
    ) async {
      final editor = lectureEditors[index];
      final guid = editor['videoGuid']!.text.trim();
      final confirmed = await showDialog<bool>(
        context: dialogContext,
        builder: (confirmContext) => AlertDialog(
          backgroundColor: HyAcademyPalette.surface,
          title: const Text('حذف المحاضرة'),
          content: Text(guid.isEmpty
              ? 'هل تريد حذف هذه المحاضرة من الكورس؟'
              : 'سيتم حذف المحاضرة والفيديو المرتبط بها نهائياً من Bunny Stream وإزالة مرجع الفيديو من Firestore. هل تريد المتابعة؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(confirmContext, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
              onPressed: () => Navigator.pop(confirmContext, true),
              child: const Text('حذف نهائي'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (guid.isNotEmpty) {
        try {
          await BunnyStreamService().deleteVideo(guid);
          deletedVideoGuids.add(guid);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('لم تُحذف المحاضرة لأن حذف فيديو Bunny فشل: $error')),
            );
          }
          return;
        }
      }
      for (final controller in editor.values) {
        controller.dispose();
      }
      setDialogState(() => lectureEditors.removeAt(index));
    }

    List<Map<String, dynamic>> buildNormalizedLectureRows() {
      return lectureEditors.map((editor) => <String, dynamic>{
        'title': editor['title']!.text.trim().isEmpty
            ? 'محاضرة'
            : editor['title']!.text.trim(),
        'videoGuid': editor['videoGuid']!.text.trim(),
        'pdfUrl': editor['pdfUrl']!.text.trim(),
        'questionBankUrl': editor['questionBankUrl']!.text.trim(),
      }).where((lecture) =>
        (lecture['title'] as String).isNotEmpty ||
        (lecture['videoGuid'] as String).isNotEmpty ||
        (lecture['pdfUrl'] as String).isNotEmpty ||
        (lecture['questionBankUrl'] as String).isNotEmpty,
      ).toList();
    }

    Future<void> saveLectureAttachments(
      int rowIndex, StateSetter setDialogState, BuildContext dialogContext) async {
      if (rowIndex < 0 || rowIndex >= lectureEditors.length || savingAttachmentRows.contains(rowIndex)) return;
      setDialogState(() => savingAttachmentRows.add(rowIndex));
      try {
        final normalized = buildNormalizedLectureRows();
        await FirebaseFirestore.instance.collection(collection).doc(doc.id).update({
          'lectures': normalized,
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 12));
        await _invalidateCatalogCaches();
        final guids = normalized
            .map((lecture) => (lecture['videoGuid'] ?? '').toString())
            .where((guid) => guid.isNotEmpty)
            .toSet()
            .toList();
        if (guids.isNotEmpty) {
          try {
            await BunnyStreamService().linkVideosToCourse(
              courseId: doc.id,
              section: section,
              videoGuids: guids,
            ).timeout(const Duration(seconds: 12));
          } catch (error) {
            debugPrint('Bunny attachment-save indexing deferred: $error');
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حفظ روابط ملفات المحاضرات في Firestore.')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر حفظ روابط ملفات المحاضرة: $error')),
          );
        }
      } finally {
        if (dialogContext.mounted) setDialogState(() => savingAttachmentRows.remove(rowIndex));
      }
    }

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: HyAcademyPalette.surface,
            title: Text(
              section == 'training' ? 'إدارة محاضرات الدورة التدريبية' : 'إدارة محاضرات الكورس الجامعي',
              style: TextStyle(color: HyAcademyPalette.accent),
            ),
            content: SizedBox(
              width: 700,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'اسم الكورس / الدورة', filled: true),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descriptionController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'نبذة الكورس', filled: true),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: imageController,
                      decoration: const InputDecoration(labelText: 'رابط غلاف Supabase', filled: true),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(labelText: 'السعر المعروض', filled: true),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: pdfController,
                      decoration: const InputDecoration(labelText: 'رابط PDF الرئيسي / Google Drive', filled: true),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'المحاضرات (${lectureEditors.length})',
                            style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => setDialogState(() {
                            lectureEditors.add(makeLectureEditor(<String, dynamic>{
                              'title': 'المحاضرة ${lectureEditors.length + 1}',
                            }));
                          }),
                          icon: const Icon(Icons.add),
                          label: const Text('إضافة محاضرة'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...lectureEditors.asMap().entries.map((entry) {
                      final index = entry.key;
                      final editor = entry.value;
                      return Container(
                        key: ValueKey('managed_${doc.id}_lecture_$index'),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: HyAcademyPalette.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: HyAcademyPalette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'المحاضرة ${index + 1}',
                                    style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'حذف المحاضرة والفيديو المرتبط بها',
                                  onPressed: () => removeLectureAt(index, dialogContext, setDialogState),
                                  icon: Icon(Icons.delete_forever, color: HyAcademyPalette.error),
                                ),
                              ],
                            ),
                            TextField(
                              controller: editor['title'],
                              decoration: const InputDecoration(labelText: 'عنوان المحاضرة', filled: true),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: editor['videoGuid'],
                              decoration: InputDecoration(
                                labelText: 'معرّف فيديو Bunny (videoGuid)',
                                hintText: 'يمكن تغييره أو لصق معرّف الفيديو الجديد',
                                filled: true,
                                suffixIcon: IconButton(
                                  tooltip: 'حذف الفيديو نهائياً من Bunny',
                                  icon: Icon(Icons.delete_outline, color: HyAcademyPalette.error),
                                  onPressed: () async {
                                    final guid = editor['videoGuid']!.text.trim();
                                    if (guid.isEmpty) return;
                                    final confirmed = await showDialog<bool>(
                                      context: dialogContext,
                                      builder: (confirmContext) => AlertDialog(
                                        backgroundColor: HyAcademyPalette.surface,
                                        title: const Text('حذف الفيديو'),
                                        content: const Text('سيتم حذف الفيديو نهائياً من Bunny Stream، مع الإبقاء على بيانات المحاضرة وروابط ملفاتها.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(confirmContext, false), child: const Text('إلغاء')),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
                                            onPressed: () => Navigator.pop(confirmContext, true),
                                            child: const Text('حذف الفيديو'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true) return;
                                    try {
                                      await BunnyStreamService().deleteVideo(guid);
                                      deletedVideoGuids.add(guid);
                                      editor['videoGuid']!.clear();
                                      setDialogState(() {});
                                    } catch (error) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('تعذر حذف الفيديو من Bunny: $error')),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await _chooseBunnyVideoFor(
                                    editor['videoGuid']!,
                                    section,
                                    videoTitle: editor['title']!.text,
                                    courseId: doc.id,
                                  );
                                  if (dialogContext.mounted) setDialogState(() {});
                                },
                                icon: const Icon(Icons.video_library_outlined),
                                label: const Text('اختيار فيديو من الجهاز ورفعه إلى Bunny'),
                              ),
                            ),
                            const SizedBox(height: 7),
                            TextField(
                              controller: editor['pdfUrl'],
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'رابط PDF للمحاضرة / Google Drive',
                                filled: true,
                              ),
                            ),
                            const SizedBox(height: 7),
                            TextField(
                              controller: editor['questionBankUrl'],
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'رابط بنك الأسئلة ونماذج الامتحانات',
                                filled: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: OutlinedButton.icon(
                                onPressed: savingAttachmentRows.contains(index)
                                    ? null
                                    : () => saveLectureAttachments(index, setDialogState, dialogContext),
                                icon: savingAttachmentRows.contains(index)
                                    ? const SizedBox(width: 16, height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(Icons.save_outlined),
                                label: Text(savingAttachmentRows.contains(index)
                                    ? 'جارٍ حفظ روابط الملفات...'
                                    : 'حفظ روابط PDF وبنك الأسئلة لهذه المحاضرة'),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(
                      'تُحفظ المحاضرات وروابط ملفاتها مع الكورس نفسه. حذف المحاضرة يحذف فيديو Bunny المرتبط بها أيضاً.',
                      style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إغلاق دون حفظ'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('حفظ بيانات الكورس والمحاضرات'),
                onPressed: () async {
                  try {
                    final priceText = priceController.text.trim();
                    final priceNum = int.tryParse(priceText.replaceAll(RegExp(r'[^0-9]'), ''));
                    final normalizedLectures = buildNormalizedLectureRows();

                    await FirebaseFirestore.instance.collection(collection).doc(doc.id).update({
                      'title': titleController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'imageUrl': imageController.text.trim(),
                      'price': priceText,
                      if (priceNum != null) 'priceNum': priceNum,
                      'pdfUrl': pdfController.text.trim(),
                      'lectures': normalizedLectures,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                    await _invalidateCatalogCaches();

                    final newGuids = normalizedLectures
                        .map((lecture) => (lecture['videoGuid'] ?? '').toString())
                        .where((guid) => guid.isNotEmpty)
                        .toSet();
                    if (newGuids.isNotEmpty) {
                      try {
                        await BunnyStreamService().linkVideosToCourse(
                          courseId: doc.id,
                          section: section,
                          videoGuids: newGuids.toList(),
                        ).timeout(const Duration(seconds: 12));
                      } catch (error) {
                        debugPrint('Bunny edited-course index sync deferred: $error');
                      }
                    }

                    final removedGuids = originalVideoGuids.difference(newGuids);
                    for (final guid in removedGuids.difference(deletedVideoGuids)) {
                      try {
                        await BunnyStreamService().deleteVideo(guid);
                      } catch (error) {
                        debugPrint('Removed lecture video cleanup failed ($guid): $error');
                      }
                    }

                    if (!dialogContext.mounted || !mounted) return;
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حفظ بيانات الكورس ومحاضراته وروابط PDF وبنك الأسئلة.')),
                    );
                  } catch (error) {
                    if (!dialogContext.mounted || !mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تعذر حفظ التعديلات: $error')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
    } finally {
      titleController.dispose();
      descriptionController.dispose();
      imageController.dispose();
      priceController.dispose();
      pdfController.dispose();
      for (final editor in lectureEditors) {
        for (final controller in editor.values) {
          controller.dispose();
        }
      }
    }
  }

  Future<void> _deleteManagedCourse(String collection, String codesCollection, DocumentSnapshot<Map<String, dynamic>> doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.surface,
        title: const Text('حذف الكورس نهائياً'),
        content: Text('هل تريد حذف "${doc.data()?['title'] ?? 'الكورس'}" وجميع أكواد التفعيل المرتبطة به؟ سجلات المبيعات ستبقى محفوظة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error), child: const Text('حذف نهائي')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final firestore = FirebaseFirestore.instance;
      final courseData = doc.data() ?? <String, dynamic>{};
      final videoGuids = (courseData['lectures'] as List? ?? const [])
          .whereType<Map>()
          .map((lecture) => (lecture['videoGuid'] ?? '').toString().trim())
          .where((guid) => guid.isNotEmpty)
          .toSet();
      // Remove the media objects first. If Bunny rejects a deletion, keep the
      // course record so the administrator can retry instead of orphaning media.
      for (final guid in videoGuids) {
        await BunnyStreamService().deleteVideo(guid);
      }
      final codeDocs = await firestore
          .collection(codesCollection)
          .where('courseId', isEqualTo: doc.id)
          .get()
          .timeout(const Duration(seconds: 15));
      for (var start = 0; start < codeDocs.docs.length; start += 400) {
        final batch = firestore.batch();
        for (final codeDoc in codeDocs.docs.skip(start).take(400)) {
          batch.delete(codeDoc.reference);
        }
        await batch.commit();
      }
      await firestore.collection(collection).doc(doc.id).delete();
      await _invalidateCatalogCaches();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الكورس وأكواد التفعيل وفيديوهات Bunny المرتبطة به.')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حذف الكورس: $e')));
    }
  }

  void _showManagedCoursesDialog({required bool training}) {
    final collection = training ? 'training_courses' : 'courses';
    final codesCollection = training ? 'training_codes' : 'course_codes';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HyAcademyPalette.surface,
        title: Text(training ? 'إدارة الدورات التدريبية' : 'إدارة المواد الجامعية',
            style:  TextStyle(color: HyAcademyPalette.accent)),
        content: SizedBox(
          width: 620,
          height: 520,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection(collection).limit(100).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('تعذر جلب الكورسات: ${snapshot.error}', style:  TextStyle(color: HyAcademyPalette.textSecondary)));
              if (!snapshot.hasData) return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return  Center(child: Text('لا توجد كورسات منشورة حالياً.', style: TextStyle(color: HyAcademyPalette.textMuted)));
              return ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (_, __) =>  Divider(color: HyAcademyPalette.divider),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  return ListTile(
                    title: Text((data['title'] ?? 'بدون عنوان').toString(), style:  TextStyle(color: HyAcademyPalette.textPrimary)),
                    subtitle: Text('${data['price'] ?? ''} • ${data['lectures'] is List ? (data['lectures'] as List).length : 0} محاضرة', style:  TextStyle(color: HyAcademyPalette.textSecondary)),
                    trailing: Wrap(spacing: 4, children: [
                      IconButton(tooltip: 'تعديل الكورس والفيديوهات وملفات PDF', icon:  Icon(Icons.edit, color: HyAcademyPalette.accent),
                        onPressed: () => _editManagedCourse(collection, doc)),
                      IconButton(tooltip: 'حذف الكورس وأكواد التفعيل', icon:  Icon(Icons.delete_forever, color: HyAcademyPalette.error),
                        onPressed: () => _deleteManagedCourse(collection, codesCollection, doc)),
                    ]),
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
      ),
    );
  }

  Future<void> _addExternalActivationCode({required String collection, required String courseId}) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HyAcademyPalette.surface,
        title: const Text('إضافة كود تفعيل'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'الكود', filled: true)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('إضافة')),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.isEmpty) return;
    if (code.contains('/') || code.length > 128) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الكود غير صالح: لا تستخدم / ويجب ألا يتجاوز 128 حرفاً.')),
        );
      }
      return;
    }
    try {
      final ref = FirebaseFirestore.instance.collection(collection).doc(code);
      final existing = await ref.get();
      if (existing.exists) throw StateError('هذا الكود موجود مسبقاً.');
      await ref.set({
        'code': code, 'courseId': courseId, 'isUsed': false, 'isDisabled': false,
        'usedBy': null, 'userUid': null, 'usedAt': null, 'durationDays': 120,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة كود التفعيل.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إضافة الكود: $e')));
    }
  }

  Widget _buildExternalCodeManagement({required bool training}) {
    final coursesCollection = training ? 'training_courses' : 'courses';
    final codesCollection = training ? 'training_codes' : 'course_codes';
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(coursesCollection).limit(100).snapshots(),
      builder: (context, coursesSnapshot) {
        if (coursesSnapshot.hasError) return Center(child: Text('تعذر جلب الكورسات: ${coursesSnapshot.error}', style:  TextStyle(color: HyAcademyPalette.textSecondary)));
        if (!coursesSnapshot.hasData) return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
        final courses = coursesSnapshot.data!.docs;
        if (courses.isEmpty) return  Center(child: Text('لا توجد كورسات منشورة حالياً.', style: TextStyle(color: HyAcademyPalette.textMuted)));
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: courses.length,
          itemBuilder: (context, index) {
            final courseDoc = courses[index];
            final course = courseDoc.data();
            return _LazyCourseCodeExpansion(
              key: ValueKey(courseDoc.id),
              courseTitle: (course['title'] ?? 'بدون عنوان').toString(),
              codesQuery: FirebaseFirestore.instance.collection(codesCollection)
                  .where('courseId', isEqualTo: courseDoc.id).limit(1000),
              onAddCode: () => _addExternalActivationCode(
                  collection: codesCollection, courseId: courseDoc.id),
            );
          },
        );
      },
    );
  }

  Widget _getSelectedBodyTab() {
    switch (_selectedTab) {
      case 0:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text('إضافة منتج جديد للمتجر',
                      style: TextStyle(
                          color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.card),
                    onPressed: _showManageUniversitiesDialog,
                    icon:  Icon(Icons.settings, color: HyAcademyPalette.accent),
                    label:  Text('إدارة الأقسام',
                        style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'اسم المنتج', filled: true)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'السعر الرقمي', filled: true))),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _productCurrency,
                    dropdownColor: HyAcademyPalette.surface,
                    items:  [
                      DropdownMenuItem(
                          value: 'ل.س',
                          child: Text('ل.س', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                      DropdownMenuItem(
                          value: '\$', child: Text('\$', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                    ],
                    onChanged: (val) => setState(() => _productCurrency = val ?? 'ل.س'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _discountController,
                  decoration: const InputDecoration(
                      labelText: 'نسبة الحسم (مثال: خصم 20% أو عرض محدود)', filled: true)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCat,
                dropdownColor: HyAcademyPalette.surface,
                items: globalCategories
                    .where((c) => c != 'الكل' && c != 'العروض')
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => selectedCat = v!),
                decoration: const InputDecoration(labelText: 'القسم', filled: true),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: HyAcademyPalette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text('صورة المنتج (من الاستوديو)',
                            style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                          onPressed: _isUploadingProductImage
                              ? null
                              : () async {
                                  final url = await _uploadImageToSupabase(
                                    folder: 'products',
                                    setLoading: (v) => setState(() => _isUploadingProductImage = v),
                                  );
                                  if (!mounted) return;
                                  if (url != null) {
                                    setState(() => _productImageUrl = url);
                                  }
                                },
                          icon: _isUploadingProductImage
                              ?  SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: HyAcademyPalette.onAccent, strokeWidth: 2))
                              :  Icon(Icons.photo_library_rounded, color: HyAcademyPalette.onAccent),
                          label: Text(
                              _isUploadingProductImage
                                  ? 'جاري الرفع...'
                                  : 'اختر صورة من الاستوديو 🖼️',
                              style:  TextStyle(color: HyAcademyPalette.onAccent)),
                        ),
                      ],
                    ),
                    if (_productImageUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                            imageUrl: _productImageUrl,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 4),
                       Text('تم حفظ الصورة بنجاح للأبد ✅',
                          style: TextStyle(
                              color: HyAcademyPalette.success, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'التفاصيل', filled: true)),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _saveProduct,
                  child: const Text('نشر المنتج وإرسال إشعار للطلاب')),
            ],
          ),
        );
      case 1:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('إضافة عرض أو باكدج جديد في المتجر',
                  style: TextStyle(
                      color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
               Text('اختر صورة الباكدج مباشرة من استوديو هاتفك.',
                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 12)),
              const SizedBox(height: 14),
              TextField(
                  controller: _bundleTitleController,
                  decoration:
                      const InputDecoration(labelText: 'عنوان العرض أو الباكدج', filled: true)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _bundlePriceController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'السعر الرقمي', filled: true))),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _bundleCurrency,
                    dropdownColor: HyAcademyPalette.surface,
                    items:  [
                      DropdownMenuItem(
                          value: 'ل.س',
                          child: Text('ل.س', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                      DropdownMenuItem(
                          value: '\$', child: Text('\$', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                    ],
                    onChanged: (val) => setState(() => _bundleCurrency = val ?? 'ل.س'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _bundleDiscountController,
                  decoration: const InputDecoration(
                      labelText: 'نسبة الحسم (مثال: حسم 30%)', filled: true)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedBundleCat,
                dropdownColor: HyAcademyPalette.surface,
                items: globalCategories
                    .where((c) => c != 'الكل' && c != 'العروض')
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => selectedBundleCat = v!),
                decoration: const InputDecoration(labelText: 'القسم التابع له', filled: true),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: HyAcademyPalette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text('صورة الباكدج (من الاستوديو)',
                            style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                          onPressed: _isUploadingBundleImage
                              ? null
                              : () async {
                                  final url = await _uploadImageToSupabase(
                                    folder: 'bundles',
                                    setLoading: (v) => setState(() => _isUploadingBundleImage = v),
                                  );
                                  if (!mounted) return;
                                  if (url != null) {
                                    setState(() => _bundleImageUrl = url);
                                  }
                                },
                          icon: _isUploadingBundleImage
                              ?  SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: HyAcademyPalette.onAccent, strokeWidth: 2))
                              :  Icon(Icons.photo_library_rounded, color: HyAcademyPalette.onAccent),
                          label: Text(
                              _isUploadingBundleImage
                                  ? 'جاري الرفع...'
                                  : 'اختر صورة العرض 🖼️',
                              style:  TextStyle(color: HyAcademyPalette.onAccent)),
                        ),
                      ],
                    ),
                    if (_bundleImageUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                            imageUrl: _bundleImageUrl,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 4),
                       Text('تم حفظ الصورة بنجاح للأبد ✅',
                          style: TextStyle(
                              color: HyAcademyPalette.success, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _bundleDescController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'تفاصيل العرض ومحتويات الباكدج', filled: true)),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _saveBundle, child: const Text('نشر العرض/الباكدج بقمة المتجر')),
            ],
          ),
        );
      case 2:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Expanded(
                    child: Text('إضافة مادة جامعية ورفع محاضراتها إلى Bunny Stream',
                        style: TextStyle(
                            color: HyAcademyPalette.accent, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.card),
                    onPressed: _showManageUniversitiesDialog,
                    icon:  Icon(Icons.settings, color: HyAcademyPalette.accent),
                    label:  Text('إدارة الجامعات',
                        style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _showManagedCoursesDialog(training: false),
                icon: const Icon(Icons.manage_search),
                label: const Text('إدارة الكورسات المنشورة: تعديل الفيديوهات وملفات PDF أو الحذف'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: _courseTitleController,
                  decoration:
                      const InputDecoration(labelText: 'اسم المادة التعليمية', filled: true)),
              const SizedBox(height: 10),
              TextField(
                controller: _courseDescriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'نبذة عن المادة / الكورس', hintText: 'اكتب وصفاً مختصراً يظهر للطالب داخل صفحة الكورس', filled: true),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedUniForCourse,
                dropdownColor: HyAcademyPalette.surface,
                items: globalUniversities
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) => setState(() {
                  selectedUniForCourse = v!;
                  var cols = universityColleges[selectedUniForCourse] ?? [];
                  if (cols.isNotEmpty) selectedCollegeForCourse = cols.first;
                }),
                decoration: const InputDecoration(labelText: 'الجامعة السورية', filled: true),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCollegeForCourse,
                dropdownColor: HyAcademyPalette.surface,
                items: (universityColleges[selectedUniForCourse] ?? ['هندسة معلوماتية'])
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => selectedCollegeForCourse = v!),
                decoration: const InputDecoration(labelText: 'الكلية / التخصص', filled: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _coursePriceController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'السعر الرقمي', filled: true))),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _courseCurrency,
                    dropdownColor: HyAcademyPalette.surface,
                    items:  [
                      DropdownMenuItem(
                          value: 'ل.س',
                          child: Text('ل.س', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                      DropdownMenuItem(
                          value: '\$', child: Text('\$', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                    ],
                    onChanged: (val) => setState(() => _courseCurrency = val ?? 'ل.س'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _courseCodesCountController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'عدد الأكواد المراد توليدها (افتراضي 50، الحد الأقصى 1000)', filled: true))),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: HyAcademyPalette.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: HyAcademyPalette.accent, width: 1.5)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                     Expanded(child: Text('غلاف المادة التعليمية (Supabase)', style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold))),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                      onPressed: _isUploadingCourseImage ? null : () async {
                        final url = await _uploadImageToSupabase(folder: 'courses', setLoading: (v) { if (mounted) setState(() => _isUploadingCourseImage = v); });
                        if (!mounted) return;
                        if (url != null) setState(() => _courseImageUrl = url);
                      },
                      icon: _isUploadingCourseImage
                          ?  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: HyAcademyPalette.onAccent))
                          :  Icon(Icons.photo_library_rounded, color: HyAcademyPalette.onAccent),
                      label: Text(_isUploadingCourseImage ? 'جاري الرفع...' : 'رفع الغلاف', style:  TextStyle(color: HyAcademyPalette.onAccent)),
                    ),
                  ]),
                  if (_courseImageUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: _courseImageUrl, height: 100, width: 140, fit: BoxFit.cover)),
                  ],
                ]),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('course_google_drive_pdf_url'),
                initialValue: _coursePdfUrl,
                style:  TextStyle(color: HyAcademyPalette.textSecondary),
                decoration: const InputDecoration(
                  labelText: 'رابط PDF الرئيسي من Google Drive (اختياري)',
                  hintText: 'الصق رابط المشاركة من Google Drive',
                  filled: true,
                ),
                onChanged: (value) => _coursePdfUrl = value.trim(),
              ),
              const SizedBox(height: 20),
               Text(
                  'إدارة المحاضرات (رفع فيديو إلى Bunny Stream + ملفات PDF وبنك الأسئلة)',
                  style: TextStyle(color: HyAcademyPalette.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...lectureControllers.asMap().entries.map((entry) {
                int idx = entry.key;
                var lec = entry.value;
                if (lec['pdfCtrl'] == null) {
                  lec['pdfCtrl'] = TextEditingController(text: (lec['pdf'] as String? ?? ''));
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: HyAcademyPalette.surface, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: lec['title'] as TextEditingController,
                                    decoration: InputDecoration(
                                        labelText: 'عنوان المحاضرة ${idx + 1}', filled: true))),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: lec['url'] as TextEditingController,
                                keyboardType: TextInputType.text,
                                decoration: InputDecoration(
                                  labelText: 'معرّف فيديو Bunny ${idx + 1}',
                                  hintText: 'ارفع ملف الفيديو أو أدخل videoGuid',
                                  filled: true,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'رفع فيديو إلى Bunny Stream',
                              icon:  Icon(Icons.cloud_upload, color: HyAcademyPalette.accent),
                              onPressed: () => _chooseBunnyVideoFor(lec['url'] as TextEditingController, 'university', videoTitle: (lec['title'] as TextEditingController).text),
                            ),
                            IconButton(tooltip: 'حذف فيديو Bunny', icon:  Icon(Icons.delete_outline, color: HyAcademyPalette.error), onPressed: () => _deleteBunnyVideoFor(lec['url'] as TextEditingController)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                             Expanded(
                              child: Text('رابط PDF من Google Drive',
                                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                            ),
                            IconButton(
                              tooltip: 'حذف المحاضرة',
                              icon:  Icon(Icons.delete_forever_rounded,
                                  color: HyAcademyPalette.error, size: 20),
                              onPressed: () {
                                setState(() => lectureControllers.removeAt(idx));
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: lec['pdfCtrl'] as TextEditingController,
                          style:  TextStyle(fontSize: 12, color: HyAcademyPalette.textSecondary),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'رابط PDF للمحاضرة (أو رابط Google Drive)',
                            hintText: 'الصق رابط ملف PDF أو Google Drive',
                            filled: true,
                          ),
                          onChanged: (v) => lec['pdf'] = v.trim(),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: (lec['questionBankCtrl'] ??= TextEditingController(
                              text: (lec['questionBank'] ?? '').toString())) as TextEditingController,
                          style: TextStyle(fontSize: 12, color: HyAcademyPalette.textSecondary),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'رابط بنك الأسئلة من Google Drive (اختياري)',
                            hintText: 'الصق رابط المشاركة من Google Drive',
                            filled: true,
                          ),
                          onChanged: (v) => lec['questionBank'] = v.trim(),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    lectureControllers.add({
                      'title': TextEditingController(
                          text: 'المحاضرة ${lectureControllers.length + 1}'),
                      'url': TextEditingController(),
                      'pdf': '',
                      'questionBank': '',
                      'isUploadingPdf': false,
                      'isUploadingQB': false,
                    });
                  });
                },
                icon:  Icon(Icons.add_rounded, color: HyAcademyPalette.accent),
                label:
                     Text('إضافة محاضرة أخرى', style: TextStyle(color: HyAcademyPalette.accent)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _saveCourse,
                  child: Text('نشر المقرر وتوليد ${_courseCodesCountController.text} كود تفعيل')),
            ],
          ),
        );
      case 3:
        return _buildExternalCodeManagement(training: false);
      case 4:
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _salesLogStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
            }
            var salesDocs = snapshot.data!.docs;

            var filteredSales = salesDocs.where((doc) {
              var data = doc.data();
              String name = (data['userName'] ?? '').toLowerCase();
              String uid = (data['userUid'] ?? '').toLowerCase();
              String course = (data['courseTitle'] ?? '').toLowerCase();

              bool matchQuery = salesSearchQuery.isEmpty ||
                  name.contains(salesSearchQuery) ||
                  uid.contains(salesSearchQuery) ||
                  course.contains(salesSearchQuery);

              bool matchDate = true;
              if (salesDateFilter != 'الكل' && data['purchasedAt'] != null) {
                Timestamp ts = data['purchasedAt'];
                DateTime dt = ts.toDate();
                DateTime now = DateTime.now();
                if (salesDateFilter == 'اليوم') {
                  matchDate = dt.year == now.year && dt.month == now.month && dt.day == now.day;
                } else if (salesDateFilter == 'آخر 7 أيام') {
                  matchDate = now.difference(dt).inDays <= 7;
                } else if (salesDateFilter == 'آخر 30 يوم') {
                  matchDate = now.difference(dt).inDays <= 30;
                }
              }
              return matchQuery && matchDate;
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _salesSearchController,
                          decoration: InputDecoration(
                            hintText: 'ابحث عن طالب بالاسم، الأيدي أو المقرر...',
                            prefixIcon:  Icon(Icons.search, color: HyAcademyPalette.accent),
                            filled: true,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none),
                          ),
                          onChanged: (val) =>
                              setState(() => salesSearchQuery = val.trim().toLowerCase()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: salesDateFilter,
                        dropdownColor: HyAcademyPalette.surface,
                        items:  [
                          DropdownMenuItem(
                              value: 'الكل',
                              child: Text('كل الأيام',
                                  style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 12))),
                          DropdownMenuItem(
                              value: 'اليوم',
                              child: Text('اليوم',
                                  style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 12))),
                          DropdownMenuItem(
                              value: 'آخر 7 أيام',
                              child: Text('آخر 7 أيام',
                                  style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 12))),
                          DropdownMenuItem(
                              value: 'آخر 30 يوم',
                              child: Text('آخر 30 يوم',
                                  style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 12))),
                        ],
                        onChanged: (val) => setState(() => salesDateFilter = val ?? 'الكل'),
                      ),
                    ],
                  ),
                ),
                if (_selectedSalesIds.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('تم تحديد ${_selectedSalesIds.length} عملية بيع',
                            style:  TextStyle(
                                color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.error),
                          icon:  Icon(Icons.delete, color: HyAcademyPalette.textPrimary),
                          label:  Text('حذف المحدد', style: TextStyle(color: HyAcademyPalette.textPrimary)),
                          onPressed: () async {
                            for (String id in _selectedSalesIds) {
                              await FirebaseFirestore.instance
                                  .collection('sales_log')
                                  .doc(id)
                                  .delete();
                            }
                            setState(() {
                              _selectedSalesIds.clear();
                            });
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم حذف المبيعات المحددة بنجاح')));
                          },
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: filteredSales.isEmpty
                      ?  Center(
                          child: Text('لا توجد عمليات بيع مطابقة للبحث أو الفترة',
                              style: TextStyle(color: HyAcademyPalette.textMuted)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredSales.length,
                          itemBuilder: (context, index) {
                            var doc = filteredSales[index];
                            var sData = doc.data();
                            String docId = doc.id;
                            bool isSelected = _selectedSalesIds.contains(docId);

                            String courseTitle = sData['courseTitle'] ?? 'مقرر';
                            String university = sData['university'] ?? 'غير محدد';
                            String college = sData['college'] ?? 'غير محدد';
                            String price = (sData['price'] ?? '0').toString();
                            String userName = sData['userName'] ?? 'طالب';
                            String userUid = sData['userUid'] ?? '';
                            String codeUsed = sData['codeUsed'] ?? '';
                            Timestamp? time = sData['purchasedAt'] as Timestamp?;
                            String timeStr = time != null
                                ? '${time.toDate().year}/${time.toDate().month}/${time.toDate().day} - ${time.toDate().hour}:${time.toDate().minute.toString().padLeft(2, '0')}'
                                : 'الآن';

                            return Card(
                              color: isSelected
                                  ? HyAcademyPalette.accent.withValues(alpha: 0.15)
                                  : HyAcademyPalette.surface,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                      color: isSelected
                                          ? HyAcademyPalette.accent
                                          : HyAcademyPalette.surfaceVariant)),
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: ListTile(
                                leading: Checkbox(
                                  value: isSelected,
                                  activeColor: HyAcademyPalette.accent,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedSalesIds.add(docId);
                                      } else {
                                        _selectedSalesIds.remove(docId);
                                      }
                                    });
                                  },
                                ),
                                title: Text('الطالب: $userName (ID: $userUid)',
                                    style:  TextStyle(
                                        color: HyAcademyPalette.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text('المادة / الدورة: $courseTitle ($university - $college)',
                                        style:  TextStyle(
                                            color: HyAcademyPalette.accent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                    Text('السعر: $price | الكود: $codeUsed',
                                        style:  TextStyle(
                                            color: HyAcademyPalette.textSecondary, fontSize: 11)),
                                    Text('التاريخ: $timeStr',
                                        style:
                                             TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon:  Icon(Icons.delete_outline, color: HyAcademyPalette.error),
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection('sales_log')
                                        .doc(docId)
                                        .delete();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('تم حذف سجل البيع بنجاح')));
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      case 5:
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _salesStatsStream,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return  Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
            }
            var salesDocs = snapshot.data!.docs;

            var filtered = salesDocs.where((doc) {
              var data = doc.data();
              bool matchUni = statsFilterUni == 'الكل' || data['university'] == statsFilterUni;
              bool matchCol =
                  statsFilterCollege == 'الكل' || data['college'] == statsFilterCollege;
              return matchUni && matchCol;
            }).toList();

            Map<String, int> courseSalesCount = {};
            double totalRevenueSyp = 0;
            double totalRevenueUsd = 0;

            for (var doc in filtered) {
              var data = doc.data();
              String cTitle = data['courseTitle'] ?? 'مقرر غير محدد';
              courseSalesCount[cTitle] = (courseSalesCount[cTitle] ?? 0) + 1;

              String priceStr = (data['price'] ?? '0').toString();
              double val =
                  double.tryParse(priceStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
              if (priceStr.contains('\$')) {
                totalRevenueUsd += val;
              } else {
                totalRevenueSyp += val;
              }
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   Text('إحصاءات المبيعات والفلترة المتقدمة 📊',
                      style: TextStyle(
                          color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                   Text('الإحصاءات محسوبة من آخر 500 عملية بيع لتقليل قراءات Firestore.',
                      style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: statsFilterUni,
                          dropdownColor: HyAcademyPalette.surface,
                          items: ['الكل', ...globalUniversities]
                              .map((u) => DropdownMenuItem(
                                  value: u, child: Text(u, style: const TextStyle(fontSize: 11))))
                              .toList(),
                          onChanged: (v) => setState(() {
                            statsFilterUni = v!;
                            statsFilterCollege = 'الكل';
                          }),
                          decoration: const InputDecoration(
                              labelText: 'تصفية حسب الجامعة / المجال', filled: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: statsFilterCollege,
dropdownColor: HyAcademyPalette.surface,
items: <String>[
  'الكل',
  if (statsFilterUni != 'الكل')
    ...(universityColleges[statsFilterUni] ?? const []).map((e) => e.toString()),
]
    .map<DropdownMenuItem<String>>(
      (c) => DropdownMenuItem<String>(
        value: c,
        child: Text(c, style: const TextStyle(fontSize: 11)),
      ),
    )
    .toList(),
onChanged: (v) => setState(() => statsFilterCollege = v!),
decoration: const InputDecoration(
    labelText: 'تصفية حسب الكلية', filled: true),
                  ),
                  ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard('إجمالي الاشتراكات', '${filtered.length} اشتراك',
                            Icons.people_alt, HyAcademyPalette.infoBlue),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                            'الإيرادات (ل.س)',
                            '${totalRevenueSyp.toStringAsFixed(0)} ل.س',
                            Icons.monetization_on,
                            HyAcademyPalette.success),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildStatCard(
                      'الإيرادات بالدولار (\$)',
                      '${totalRevenueUsd.toStringAsFixed(2)} \$',
                      Icons.attach_money,
                      HyAcademyPalette.accent),
                   Divider(color: HyAcademyPalette.divider, height: 30),
                   Text('تفصيل المبيعات لكل مادة / دورة تدريبية:',
                      style: TextStyle(
                          color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 10),
                  if (courseSalesCount.isEmpty)
                     Center(
                        child: Text('لا توجد بيانات مبيعات مسجلة وفق الفلتر المختار',
                            style: TextStyle(color: HyAcademyPalette.textMuted)))
                  else
                    ...courseSalesCount.entries.map((entry) {
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: HyAcademyPalette.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: HyAcademyPalette.surfaceVariant),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                                child: Text(entry.key,
                                    style:  TextStyle(
                                        color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: HyAcademyPalette.accent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text('${entry.value} مبيعة 🎓',
                                  style:  TextStyle(
                                      color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        );
      case 6:
        return _buildSubAdminsTab();
      case 7:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('إدارة إعلانات المتجر 🎬',
                  style: TextStyle(
                      color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
               Text(
                  'يمكنك رفع فيديو MP4 من جهازك إلى تخزين Supabase أو استخدام رابط صورة/فيديو مستضاف خارجياً.',
                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 12)),
              const SizedBox(height: 16),
              const SizedBox(height: 12),
              TextField(
                controller: _adUrlController,
                keyboardType: TextInputType.url,
                onChanged: (value) {
                  if (_adStoragePath.isEmpty) return;
                  final uploadedUrl = Supabase.instance.client.storage
                      .from('images').getPublicUrl(_adStoragePath);
                  if (value.trim() != uploadedUrl) {
                    setState(() => _adStoragePath = '');
                  }
                },
                decoration: const InputDecoration(
                    labelText: 'رابط الإعلان (صورة أو فيديو خارجي / رابط الملف المرفوع)', filled: true),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isUploadingAdVideo ? null : _pickAndUploadAdVideo,
                icon: _isUploadingAdVideo
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.video_library_outlined),
                label: Text(_isUploadingAdVideo ? 'جارٍ رفع فيديو الإعلان...' : 'اختيار فيديو MP4 من الاستوديو ورفعه إلى Supabase'),
              ),
              if (_adStoragePath.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('ملف Supabase: $_adStoragePath', maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                ),
              const SizedBox(height: 12),
              SwitchListTile(
                title:  Text('نوع الإعلان: فيديو (مباشر أو رابط)',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                value: _isAdVideo,
                activeThumbColor: HyAcademyPalette.accent,
                onChanged: (v) => setState(() => _isAdVideo = v),
              ),
              SwitchListTile(
                title:  Text('تفعيل وعرض الإعلان في قمة المتجر للطلاب',
                    style: TextStyle(color: HyAcademyPalette.textPrimary)),
                value: _isAdActive,
                activeThumbColor: HyAcademyPalette.success,
                onChanged: (v) => setState(() => _isAdActive = v),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _saveAdBanner,
                icon:  Icon(Icons.publish_rounded, color: HyAcademyPalette.textPrimary),
                label: const Text('حفظ ونشر الإعلان في المتجر'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(side:  BorderSide(color: HyAcademyPalette.error)),
                onPressed: _deleteAdBanner,
                icon:  Icon(Icons.delete_forever, color: HyAcademyPalette.error),
                label:
                     Text('حذف الإعلان نهائياً', style: TextStyle(color: HyAcademyPalette.error)),
              ),
            ],
          ),
        );
      case 8:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('إعدادات رقم واتساب استقبال الطلبات وتفعيل الكورسات 📱',
                  style: TextStyle(
                      color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              TextField(
                controller: _whatsappController,
                decoration: const InputDecoration(
                    labelText: 'رقم الواتساب النشط (بدون إشارة + مثل: 963967834966)',
                    filled: true),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _saveWhatsAppSettings, child: const Text('حفظ وتفعيل الرقم الجديد')),
            ],
          ),
        );
      case 9:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('إرسال إشعار عام للطلاب والأقسام 🔔',
                  style: TextStyle(
                      color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
               Text(
                  'سيصل الإشعار فوراً إلى جميع الطلاب في جرس الإشعارات داخل التطبيق حسب القسم المحدد.',
                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 12)),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _notifTargetSection,
                dropdownColor: HyAcademyPalette.surface,
                items:  [
                  DropdownMenuItem(
                      value: 'الجميع (كل الطلاب)',
                      child: Text('الجميع (كل الطلاب)', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                  DropdownMenuItem(
                      value: 'المتجر',
                      child: Text('قسم المتجر', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                  DropdownMenuItem(
                      value: 'الكورسات والمواد الجامعية',
                      child: Text('قسم الكورسات والمواد الجامعية',
                          style: TextStyle(color: HyAcademyPalette.textPrimary))),
                  DropdownMenuItem(
                      value: 'الدورات التدريبية لسوق العمل',
                      child: Text('قسم الدورات التدريبية لسوق العمل',
                          style: TextStyle(color: HyAcademyPalette.textPrimary))),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _notifTargetSection = val);
                },
                decoration: const InputDecoration(
                  labelText: 'القسم المستهدف بالإشعار',
                  filled: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notifTitleController,
                decoration: const InputDecoration(
                    labelText: 'عنوان الإشعار (مثال: خصم خاص أو محاضرة جديدة)', filled: true),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notifBodyController,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'نص الإشعار بالتفصيل', filled: true),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                  onPressed: _sendFcmBroadcast,
                  icon:  Icon(Icons.send_rounded, color: HyAcademyPalette.onAccent),
                  label: const Text('إرسال الإشعار الآن لجميع الطلاب 🚀')),
               Divider(color: HyAcademyPalette.divider, height: 32),
               Text('سجل الإشعارات المرسلة سابقاً:',
                  style: TextStyle(
                      color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _broadcastNotificationStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('تعذر تحميل سجل الإشعارات: ${snapshot.error}',
                        style: TextStyle(color: HyAcademyPalette.error));
                  }
                  if (!snapshot.hasData) {
                    return Center(child: CircularProgressIndicator(color: HyAcademyPalette.accent));
                  }
                  final docs = snapshot.data!.docs
                      .where((doc) => !_hiddenBroadcastNotificationIds.contains(doc.id))
                      .toList();
                  if (docs.isEmpty) {
                    return Text('لا توجد إشعارات مرسلة بعد',
                        style: TextStyle(color: HyAcademyPalette.textMuted));
                  }
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data();
                      return Card(
                        color: HyAcademyPalette.surface,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: Icon(Icons.notifications_active, color: HyAcademyPalette.accent),
                          title: Text((data['title'] ?? '').toString(),
                              style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            '${data['message'] ?? ''}\nالقسم: ${data['targetSection'] ?? 'الجميع'}',
                            style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12),
                          ),
                          trailing: IconButton(
                            tooltip: 'حذف الإشعار نهائياً',
                            icon: Icon(Icons.delete_outline, color: HyAcademyPalette.error),
                            onPressed: () => _deleteBroadcastNotification(doc),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      case 10:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Expanded(
                    child: Text(
                        'إضافة دورة تدريبية لسوق العمل وتوليد 2000 كود (بنفس نظام المواد الجامعية)',
                        style: TextStyle(
                            color: HyAcademyPalette.accent, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.card),
                    onPressed: _showManageTrainingCategoriesDialog,
                    icon:  Icon(Icons.settings, color: HyAcademyPalette.accent),
                    label:  Text('إدارة المجالات',
                        style: TextStyle(color: HyAcademyPalette.textPrimary, fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _showManagedCoursesDialog(training: true),
                icon: const Icon(Icons.manage_search),
                label: const Text('إدارة الدورات المنشورة: تعديل الفيديوهات وملفات PDF أو الحذف'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: _trainingCourseTitleController,
                  decoration: const InputDecoration(
                      labelText: 'عنوان الدورة التدريبية (مثال: برمجة Flutter متقدم)',
                      filled: true)),
              const SizedBox(height: 10),
              TextField(
                controller: _trainingCourseDescriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'نبذة عن الدورة التدريبية', hintText: 'اكتب وصفاً مختصراً يظهر للطالب داخل صفحة الدورة', filled: true),
              ),
              const SizedBox(height: 12),
              if (trainingCategories.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: HyAcademyPalette.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: HyAcademyPalette.accent),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                       Expanded(
                        child: Text('يرجى إضافة مجال تدريبي أولاً من زر إدارة المجالات',
                            style: TextStyle(color: HyAcademyPalette.accent, fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: _showManageTrainingCategoriesDialog,
                        child: const Text('إضافة مجال الآن'),
                      ),
                    ],
                  ),
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: trainingCategories.contains(_selectedTrainingCategory)
                      ? _selectedTrainingCategory
                      : trainingCategories.first,
                  dropdownColor: HyAcademyPalette.surface,
                  items: trainingCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedTrainingCategory = v;
                      final subs = trainingSubCategories[v] ?? [];
                      _selectedTrainingSubCategory = subs.isNotEmpty ? subs.first : 'عام';
                    });
                  },
                  decoration: const InputDecoration(
                      labelText: 'المجال التدريبي الرئيسي (مثل: برمجة، لغات، تصميم...)',
                      filled: true),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: (trainingSubCategories[_selectedTrainingCategory] ?? ['عام'])
                          .contains(_selectedTrainingSubCategory)
                      ? _selectedTrainingSubCategory
                      : (trainingSubCategories[_selectedTrainingCategory]?.isNotEmpty == true
                          ? trainingSubCategories[_selectedTrainingCategory]!.first
                          : 'عام'),
                  dropdownColor: HyAcademyPalette.surface,
                  items: (trainingSubCategories[_selectedTrainingCategory]?.isNotEmpty == true
                          ? trainingSubCategories[_selectedTrainingCategory]!
                          : ['عام'])
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedTrainingSubCategory = v);
                  },
                  decoration: const InputDecoration(
                      labelText: 'التخصص الفرعي داخل المجال', filled: true),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _trainingCoursePriceController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'السعر الرقمي', filled: true))),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _trainingCourseCurrency,
                    dropdownColor: HyAcademyPalette.surface,
                    items:  [
                      DropdownMenuItem(
                          value: 'ل.س',
                          child: Text('ل.س', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                      DropdownMenuItem(
                          value: '\$', child: Text('\$', style: TextStyle(color: HyAcademyPalette.textPrimary))),
                    ],
                    onChanged: (val) => setState(() => _trainingCourseCurrency = val ?? 'ل.س'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: _trainingCourseCodesCountController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'عدد الأكواد المراد توليدها (افتراضي 50، الحد الأقصى 1000)', filled: true))),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: HyAcademyPalette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HyAcademyPalette.accent, width: 1.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text('صورة الدورة التدريبية (اختياري)',
                            style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                          onPressed: _isUploadingTrainingCourseImage
                              ? null
                              : () async {
                                  final url = await _uploadImageToSupabase(
                                    folder: 'training_courses',
                                    setLoading: (v) => setState(() => _isUploadingTrainingCourseImage = v),
                                  );
                                  if (!mounted) return;
                                  if (url != null) {
                                    setState(() => _trainingCourseImageUrl = url);
                                  }
                                },
                          icon: _isUploadingTrainingCourseImage
                              ?  SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: HyAcademyPalette.onAccent, strokeWidth: 2))
                              :  Icon(Icons.photo_library_rounded, color: HyAcademyPalette.onAccent),
                          label: Text(
                              _isUploadingTrainingCourseImage ? 'جاري الرفع...' : 'رفع صورة 🖼️',
                              style:  TextStyle(color: HyAcademyPalette.onAccent)),
                        ),
                      ],
                    ),
                    if (_trainingCourseImageUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                            imageUrl: _trainingCourseImageUrl,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('training_course_google_drive_pdf_url'),
                initialValue: _trainingCoursePdfUrl,
                style:  TextStyle(color: HyAcademyPalette.textSecondary),
                decoration: const InputDecoration(
                  labelText: 'رابط PDF الرئيسي للدورة من Google Drive (اختياري)',
                  hintText: 'الصق رابط المشاركة من Google Drive',
                  filled: true,
                ),
                onChanged: (value) => _trainingCoursePdfUrl = value.trim(),
              ),
              const SizedBox(height: 20),
               Text(
                  'إدارة محاضرات الدورة التدريبية (رفع فيديو إلى Bunny Stream + ملفات PDF وبنك الأسئلة)',
                  style: TextStyle(color: HyAcademyPalette.textSecondary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ..._trainingLectureControllers.asMap().entries.map((entry) {
                int idx = entry.key;
                var lec = entry.value;
                if (lec['pdfCtrl'] == null) {
                  lec['pdfCtrl'] = TextEditingController(text: (lec['pdf'] as String? ?? ''));
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: HyAcademyPalette.surface, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: TextField(
                                    controller: lec['title'] as TextEditingController,
                                    decoration: InputDecoration(
                                        labelText: 'عنوان المحاضرة ${idx + 1}', filled: true))),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: lec['url'] as TextEditingController,
                                keyboardType: TextInputType.text,
                                decoration: InputDecoration(
                                  labelText: 'معرّف فيديو Bunny ${idx + 1}',
                                  hintText: 'ارفع ملف الفيديو أو أدخل videoGuid',
                                  filled: true,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'رفع فيديو إلى Bunny Stream',
                              icon:  Icon(Icons.cloud_upload, color: HyAcademyPalette.accent),
                              onPressed: () => _chooseBunnyVideoFor(lec['url'] as TextEditingController, 'training', videoTitle: (lec['title'] as TextEditingController).text),
                            ),
                            IconButton(tooltip: 'حذف فيديو Bunny', icon:  Icon(Icons.delete_outline, color: HyAcademyPalette.error), onPressed: () => _deleteBunnyVideoFor(lec['url'] as TextEditingController)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                             Expanded(
                              child: Text('رابط PDF من Google Drive',
                                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                            ),
                            IconButton(
                              tooltip: 'حذف المحاضرة',
                              icon:  Icon(Icons.delete_forever_rounded,
                                  color: HyAcademyPalette.error, size: 20),
                              onPressed: () {
                                setState(() => _trainingLectureControllers.removeAt(idx));
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: lec['pdfCtrl'] as TextEditingController,
                          style:  TextStyle(fontSize: 12, color: HyAcademyPalette.textSecondary),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'رابط PDF للمحاضرة (أو رابط Google Drive)',
                            hintText: 'الصق رابط ملف PDF أو Google Drive',
                            filled: true,
                          ),
                          onChanged: (v) => lec['pdf'] = v.trim(),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: (lec['questionBankCtrl'] ??= TextEditingController(
                              text: (lec['questionBank'] ?? '').toString())) as TextEditingController,
                          style: TextStyle(fontSize: 12, color: HyAcademyPalette.textSecondary),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'رابط بنك الأسئلة من Google Drive (اختياري)',
                            hintText: 'الصق رابط المشاركة من Google Drive',
                            filled: true,
                          ),
                          onChanged: (v) => lec['questionBank'] = v.trim(),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _trainingLectureControllers.add({
                      'title': TextEditingController(
                          text: 'المحاضرة ${_trainingLectureControllers.length + 1}'),
                      'url': TextEditingController(),
                      'pdf': '',
                      'questionBank': '',
                      'isUploadingPdf': false,
                      'isUploadingQB': false,
                    });
                  });
                },
                icon:  Icon(Icons.add_rounded, color: HyAcademyPalette.accent),
                label:
                     Text('إضافة محاضرة أخرى', style: TextStyle(color: HyAcademyPalette.accent)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: _saveTrainingCourse,
                  child: Text('نشر الدورة التدريبية وتوليد ${_trainingCourseCodesCountController.text} كود تفعيل')),
            ],
          ),
        );
      case 11:
        return _buildExternalCodeManagement(training: true);
      default:
        return  Center(
            child: Text('يرجى اختيار قسم من القائمة الجانبية',
                style: TextStyle(color: HyAcademyPalette.textMuted)));
    }
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HyAcademyPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(title, style:  TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
          const SizedBox(height: 4),
          Text(value,
              style:  TextStyle(
                  color: HyAcademyPalette.textPrimary, fontSize: 16, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Future<String> _createSubAdminFirebaseIdentity(
    String phone,
    String password,
  ) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final email = 's$digits@hyacademy.local';
    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: 'hySubAdmin${DateTime.now().microsecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        throw StateError('Firebase لم يُرجع UID لحساب المشرف الجديد.');
      }
      return uid;
    } finally {
      if (secondaryApp != null) {
        try {
          await FirebaseAuth.instanceFor(app: secondaryApp).signOut();
        } catch (_) {}
        try {
          await secondaryApp.delete();
        } catch (_) {}
      }
    }
  }

  Widget _buildSubAdminsTab() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+963');
    final passCtrl = TextEditingController();

    return StatefulBuilder(
      builder: (context, setSubState) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
               Text('إضافة مشرف فرعي وتعيين صلاحياته 👥',
                  style: TextStyle(
                      color: HyAcademyPalette.accent, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
               Text(
                  'يمكنك تعيين مشرفين لمساعدتك في إدارة الأقسام (سيسجلون الدخول برقم الهاتف وكلمة السر المحددة هنا).',
                  style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 12)),
              const SizedBox(height: 14),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المشرف', filled: true)),
              const SizedBox(height: 10),
              TextField(
                  controller: phoneCtrl,
                  decoration:
                      const InputDecoration(labelText: 'رقم هاتف المشرف (+963...)', filled: true),
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 10),
              TextField(
                  controller: passCtrl,
                  decoration: const InputDecoration(labelText: 'كلمة سر المشرف', filled: true)),
              const SizedBox(height: 16),
               Text('اختر الصلاحيات المسموحة لهذا المشرف:',
                  style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
              CheckboxListTile(
                  title:  Text('إدارة المتجر', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permStore,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permStore = v!)),
              CheckboxListTile(
                  title:
                       Text('العروض والباكدجات', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permBundles,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permBundles = v!)),
              CheckboxListTile(
                  title:  Text('الكورسات والمواد الجامعية',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permCourses,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permCourses = v!)),
              CheckboxListTile(
                  title:  Text('أكواد المواد الجامعية',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permCodes,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permCodes = v!)),
              CheckboxListTile(
                  title:  Text('الدورات التدريبية لسوق العمل',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permTrainingCourses,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permTrainingCourses = v!)),
              CheckboxListTile(
                  title:  Text('أكواد الدورات التدريبية',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permTrainingCodes,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permTrainingCodes = v!)),
              CheckboxListTile(
                  title:  Text('سجل المبيعات', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permSales,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permSales = v!)),
              CheckboxListTile(
                  title:
                       Text('إحصاءات الجامعات', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permStats,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permStats = v!)),
              CheckboxListTile(
                  title:  Text('إدارة الإعلانات', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permAds,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permAds = v!)),
              CheckboxListTile(
                  title:
                       Text('إعدادات الواتساب', style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permWhatsapp,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permWhatsapp = v!)),
              CheckboxListTile(
                  title:  Text('إرسال إشعارات عامة',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  value: permNotif,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permNotif = v!)),
              CheckboxListTile(
                  title: Text('السماح للمشرف بالتقاط الشاشة وتسجيلها',
                      style: TextStyle(color: HyAcademyPalette.textSecondary)),
                  subtitle: Text('عند التفعيل، تُعطّل حماية الشاشة لهذا المشرف فقط، ويسري التغيير بعد تسجيل دخوله مجدداً.',
                      style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11)),
                  value: permScreenCaptureBypass,
                  activeColor: HyAcademyPalette.accent,
                  onChanged: (v) => setSubState(() => permScreenCaptureBypass = v == true)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final moderatorName = nameCtrl.text.trim();
                  final moderatorPhone = phoneCtrl.text.trim();
                  final moderatorPassword = passCtrl.text.trim();
                  final moderatorDigits =
                      moderatorPhone.replaceAll(RegExp(r'[^0-9]'), '');
                  if (moderatorName.isEmpty ||
                      !moderatorPhone.startsWith('+') ||
                      moderatorDigits.length < 8 ||
                      moderatorDigits == '963967834966' ||
                      moderatorPassword.length < 8) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('أدخل الاسم ورقم هاتف صحيحاً غير رقم الأدمن وكلمة مرور من 8 خانات على الأقل.'),
                      ),
                    );
                    return;
                  }

                  try {
                    final existingModerator = await FirebaseFirestore.instance
                        .collection('sub_admins')
                        .where('phone', isEqualTo: moderatorPhone)
                        .limit(1)
                        .get();
                    if (!context.mounted) return;
                    if (existingModerator.docs.isNotEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('يوجد مشرف مسجل بهذا الرقم مسبقاً.')),
                      );
                      return;
                    }

                    final permissions = <String, bool>{
                      'store': permStore,
                      'bundles': permBundles,
                      'courses': permCourses,
                      'codes': permCodes,
                      'trainingCourses': permTrainingCourses,
                      'trainingCodes': permTrainingCodes,
                      'sales': permSales,
                      'stats': permStats,
                      'ads': permAds,
                      'whatsapp': permWhatsapp,
                      'notif': permNotif,
                      'screenCaptureBypass': permScreenCaptureBypass,
                    };
                    final moderatorRef = await FirebaseFirestore.instance
                        .collection('sub_admins')
                        .add({
                      'name': moderatorName,
                      'phone': moderatorPhone,
                      'isActive': false,
                      'permissions': permissions,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    try {
                      // Create the Firebase Auth account in a secondary Firebase
                      // app so the primary admin session is not signed out.
                      final moderatorAuthUid =
                          await _createSubAdminFirebaseIdentity(
                        moderatorPhone,
                        moderatorPassword,
                      );
                      await moderatorRef.update({
                        'authEmail': 's$moderatorDigits@hyacademy.local',
                        'authUid': moderatorAuthUid,
                        'isActive': true,
                      });
                    } catch (provisionError) {
                      try {
                        await moderatorRef.delete();
                      } catch (_) {}
                      rethrow;
                    }

                    nameCtrl.clear();
                    passCtrl.clear();
                    if (!context.mounted) return;
                    setSubState(() => permScreenCaptureBypass = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم إنشاء حساب المشرف وربطه بـ Firebase. يستطيع الدخول مباشرة بالرقم وكلمة المرور المحددين. ✅'),
                      ),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تعذر إنشاء حساب المشرف: $error')),
                    );
                  }
                },
                child: const Text('إنشاء حساب المشرف'),
              ),
               Divider(color: HyAcademyPalette.divider, height: 35),
               Text('المشرفون الحاليون في المنصة:',
                  style: TextStyle(
                      color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 10),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('sub_admins').limit(100).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox();
                  return Column(
                    children: snapshot.data!.docs.map((doc) {
                      var s = doc.data() as Map<String, dynamic>;
                      bool isActive = s['isActive'] ?? true;
                      final moderatorPermissions =
                          (s['permissions'] as Map?)?.cast<String, dynamic>() ??
                              <String, dynamic>{};
                      final canBypassScreenProtection =
                          moderatorPermissions['screenCaptureBypass'] == true;
                      return Card(
                        color: HyAcademyPalette.surface,
                        child: Column(
                          children: [
                            ListTile(
                              title: Text('${s['name']} (${s['phone']})',
                                  style: TextStyle(color: HyAcademyPalette.textPrimary)),
                              subtitle: Text(
                                (s['authEmail'] ?? '').toString().isNotEmpty
                                    ? 'تم ربط حساب Firebase'
                                    : 'بانتظار أول تسجيل دخول للمشرف',
                                style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: isActive,
                                    activeThumbColor: HyAcademyPalette.success,
                                    onChanged: (val) async {
                                      await FirebaseFirestore.instance
                                          .collection('sub_admins')
                                          .doc(doc.id)
                                          .update({'isActive': val});
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete, color: HyAcademyPalette.error),
                                    onPressed: () async {
                                      await FirebaseFirestore.instance
                                          .collection('sub_admins')
                                          .doc(doc.id)
                                          .delete();
                                    },
                                  ),
                                ],
                              ),
                            ),
                            SwitchListTile(
                              dense: true,
                              activeColor: HyAcademyPalette.accent,
                              value: canBypassScreenProtection,
                              title: Text(
                                'السماح بالتقاط الشاشة وتسجيلها لهذا المشرف',
                                style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 13),
                              ),
                              subtitle: Text(
                                canBypassScreenProtection
                                    ? 'الحماية معطّلة لهذا المشرف.'
                                    : 'الحماية مفعّلة لهذا المشرف مثل الطلاب. يسري تغيير الصلاحية بعد تسجيل دخوله مجدداً.',
                                style: TextStyle(color: HyAcademyPalette.textMuted, fontSize: 11),
                              ),
                              onChanged: (value) async {
                                try {
                                  await doc.reference.update({
                                    'permissions.screenCaptureBypass': value,
                                  });
                                } catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('تعذر تحديث صلاحية الشاشة: $error')),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showManageTrainingCategoriesDialog() {
    final newCatCtrl = TextEditingController();
    final newSubCtrl = TextEditingController();
    String selectedCatForSub = trainingCategories.isNotEmpty ? trainingCategories.first : '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HyAcademyPalette.surface,
          title:  Text('إدارة مجالات الدورات التدريبية لسوق العمل',
              style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 450,
            height: 430,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   Text('إضافة مجال تدريبي رئيسي جديد:',
                      style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newCatCtrl,
                          style:  TextStyle(color: HyAcademyPalette.textPrimary),
                          decoration: const InputDecoration(
                              hintText: 'اسم المجال (مثل: برمجة، تصميم، لغات)', filled: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                        onPressed: () async {
                          final name = newCatCtrl.text.trim();
                          if (name.isEmpty) return;
                          await FirebaseFirestore.instance.collection('training_categories').add({
                            'name': name,
                            'subCategories': ['عام'],
                          });
                          newCatCtrl.clear();
                          await _loadTrainingCategories();
                          setDialogState(() {
                            if (trainingCategories.isNotEmpty) {
                              selectedCatForSub = trainingCategories.last;
                            }
                          });
                        },
                        child: const Text('إضافة'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                   Text('إضافة تخصص فرعي لمجال:',
                      style: TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (trainingCategories.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: trainingCategories.contains(selectedCatForSub)
                          ? selectedCatForSub
                          : trainingCategories.first,
                      dropdownColor: HyAcademyPalette.card,
                      items: trainingCategories
                          .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, style:  TextStyle(color: HyAcademyPalette.textPrimary))))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedCatForSub = v!),
                      decoration: const InputDecoration(labelText: 'اختر المجال', filled: true),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: newSubCtrl,
                            style:  TextStyle(color: HyAcademyPalette.textPrimary),
                            decoration: const InputDecoration(
                                hintText: 'اسم التخصص الفرعي (مثل: تطبيقات موبايل)', filled: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style:
                              ElevatedButton.styleFrom(backgroundColor: HyAcademyPalette.accent),
                          onPressed: () async {
                            final subName = newSubCtrl.text.trim();
                            if (subName.isEmpty) return;
                            final query = await FirebaseFirestore.instance
                                .collection('training_categories')
                                .where('name', isEqualTo: selectedCatForSub)
                                .limit(1)
                                .get();
                            if (query.docs.isNotEmpty) {
                              await query.docs.first.reference.update({
                                'subCategories': FieldValue.arrayUnion([subName]),
                              });
                              newSubCtrl.clear();
                              await _loadTrainingCategories();
                              setDialogState(() {});
                            }
                          },
                          child: const Text('إضافة'),
                        ),
                      ],
                    ),
                  ],
                   Divider(color: HyAcademyPalette.divider, height: 24),
                   Text('المجالات والتخصصات الحالية:',
                      style: TextStyle(color: HyAcademyPalette.accent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...trainingCategories.map((cat) {
                    final subs = trainingSubCategories[cat] ?? [];
                    return Card(
                      color: HyAcademyPalette.card,
                      child: ExpansionTile(
                        title: Text(cat,
                            style:  TextStyle(
                                color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
                        trailing: IconButton(
                          icon:  Icon(Icons.delete, color: HyAcademyPalette.error),
                          onPressed: () async {
                            final query = await FirebaseFirestore.instance
                                .collection('training_categories')
                                .where('name', isEqualTo: cat)
                                .limit(1)
                                .get();
                            for (var doc in query.docs) {
                              await doc.reference.delete();
                            }
                            await _loadTrainingCategories();
                            setDialogState(() {});
                          },
                        ),
                        children: subs
                            .map((s) => ListTile(
                                  title: Text(s, style:  TextStyle(color: HyAcademyPalette.textSecondary)),
                                  trailing: IconButton(
                                    icon:  Icon(Icons.close,
                                        color: HyAcademyPalette.error, size: 16),
                                    onPressed: () async {
                                      final query = await FirebaseFirestore.instance
                                          .collection('training_categories')
                                          .where('name', isEqualTo: cat)
                                          .limit(1)
                                          .get();
                                      if (query.docs.isNotEmpty) {
                                        await query.docs.first.reference.update({
                                          'subCategories': FieldValue.arrayRemove([s]),
                                        });
                                        await _loadTrainingCategories();
                                        setDialogState(() {});
                                      }
                                    },
                                  ),
                                ))
                            .toList(),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ],
        ),
      ),
    );
  }

  Future<void> _saveTrainingCourse() async {
    if (_trainingCourseTitleController.text.isEmpty || _selectedTrainingCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الرجاء إدخال عنوان الدورة واختيار المجال التدريبي')));
      return;
    }

    var lecturesList = <Map<String, dynamic>>[];
    for (var lec in _trainingLectureControllers) {
      String title = (lec['title'] as TextEditingController).text.trim();
      String url = (lec['url'] as TextEditingController).text.trim();
      final pdf = (lec['pdfCtrl'] is TextEditingController
          ? (lec['pdfCtrl'] as TextEditingController).text
          : (lec['pdf'] ?? '')).toString().trim();
      final qb = (lec['questionBankCtrl'] is TextEditingController
          ? (lec['questionBankCtrl'] as TextEditingController).text
          : (lec['questionBank'] ?? '')).toString().trim();
      final videoGuid = url.trim();
      if (videoGuid.isNotEmpty || pdf.isNotEmpty || qb.isNotEmpty || title.isNotEmpty) {
        lecturesList.add({
          'title': title.isNotEmpty ? title : 'محاضرة',
          'videoGuid': videoGuid,
          'pdfUrl': pdf,
          'questionBankUrl': qb,
        });
      }
    }

    if (lecturesList.isEmpty) {
      lecturesList.add({
        'title': 'المحاضرة الأولى',
        'videoGuid': '',
        'pdfUrl': '',
        'questionBankUrl': ''
      });
    }

    int priceNum = int.tryParse(_trainingCoursePriceController.text) ?? 25000;
    String formattedPrice = '$priceNum $_trainingCourseCurrency';

    // قراءة عدد الأكواد من حقل الإدخال (افتراضي 50)
    int codesCount = int.tryParse(_trainingCourseCodesCountController.text) ?? 50;
    codesCount = codesCount.clamp(1, 1000); // حد أدنى 1، حد أقصى 1000 لتخفيف استهلاك حصة الكتابة المجانية

    // 1. إنشاء مستند الدورة أولاً للحصول على الـ ID
    final courseRef = FirebaseFirestore.instance.collection('training_courses').doc();
    final courseId = courseRef.id;

    // 2. توليد الأكواد وحفظهم في مجموعة training_codes باستخدام WriteBatch مقسم
    // Firestore يحد الدفعة الواحدة بـ 500 عملية، لذا نقسمها إلى دفعات
    const int batchSize = 500;
    final generatedCodes = <String>{};
    for (int batchStart = 0; batchStart < codesCount; batchStart += batchSize) {
      int batchEnd = (batchStart + batchSize).clamp(0, codesCount);
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (int i = batchStart; i < batchEnd; i++) {
        String code;
        do {
          code = (100000 + Random().nextInt(900000)).toString();
        } while (!generatedCodes.add(code));
        final codeData = {
          'code': code,
          'courseId': courseId,
          'isUsed': false,
          'isDisabled': false,
          'usedBy': null,
          'userUid': null,
          'usedAt': null,
          'durationDays': 120,
        };
        batch.set(FirebaseFirestore.instance.collection('training_codes').doc(code), codeData);
      }
      await batch.commit();
    }

    // 3. حفظ الدورة مع عدد الأكواد فقط (لا نخزن المصفوفة الضخمة في المستند)
    await courseRef.set({
      'title': _trainingCourseTitleController.text.trim(),
      'description': _trainingCourseDescriptionController.text.trim(),
      'category': _selectedTrainingCategory,
      'subCategory':
          _selectedTrainingSubCategory.isEmpty ? 'عام' : _selectedTrainingSubCategory,
      'priceNum': priceNum,
      'currency': _trainingCourseCurrency,
      'price': formattedPrice,
      'imageUrl': _trainingCourseImageUrl,
      'pdfUrl': _trainingCoursePdfUrl,
      'lectures': lecturesList,
      'codesCount': codesCount,
      'codes': [], // مصفوفة فارغة لتقليل حجم المستند
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _invalidateCatalogCaches();

    final trainingVideoGuids = lecturesList
        .map((lecture) => (lecture['videoGuid'] ?? '').toString())
        .where((guid) => guid.isNotEmpty).toList();
    if (trainingVideoGuids.isNotEmpty) {
      try {
        await BunnyStreamService().linkVideosToCourse(
          courseId: courseId, section: 'training', videoGuids: trainingVideoGuids)
            .timeout(const Duration(seconds: 8));
      } catch (error) {
        debugPrint('Bunny course index sync (training) deferred: $error');
      }
    }

    await FirebaseFirestore.instance.collection('broadcast_notifications').add({
      'title': 'تم نشر دورة تدريبية جديدة لسوق العمل 💼',
      'message':
          'تم إضافة دورة (${_trainingCourseTitleController.text.trim()}) في مجال ($_selectedTrainingCategory).',
      'targetSection': 'الدورات التدريبية لسوق العمل',
      'timestamp': FieldValue.serverTimestamp(),
    });

    addAppNotification(
      targetUserName: '',
      title: 'تم نشر دورة تدريبية جديدة لسوق العمل 💼',
      message:
          'تم إضافة دورة (${_trainingCourseTitleController.text.trim()}) في مجال ($_selectedTrainingCategory).',
      icon: Icons.work_rounded,
      iconColor: HyAcademyPalette.accent,
    );

    _trainingCourseTitleController.clear();
    _trainingCourseDescriptionController.clear();
    _trainingCoursePriceController.clear();
    _trainingCourseImageUrl = '';
    _trainingCoursePdfUrl = '';
    setState(() {
      _trainingLectureControllers = [
        {
          'title': TextEditingController(text: 'المحاضرة الأولى'),
          'url': TextEditingController(),
          'pdf': '',
          'questionBank': '',
          'isUploadingPdf': false,
          'isUploadingQB': false,
        }
      ];
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم نشر الدورة، توليد $codesCount كود تفعيل في training_codes، وإرسال الإشعار بنجاح!')));
  }
}

/// Loads a course's activation-code stream only while its expansion is open.
/// Previously every course subscribed to up to 1,000 code documents immediately.
class _LazyCourseCodeExpansion extends StatefulWidget {
  final String courseTitle;
  final Query<Map<String, dynamic>> codesQuery;
  final VoidCallback onAddCode;

  const _LazyCourseCodeExpansion({
    super.key,
    required this.courseTitle,
    required this.codesQuery,
    required this.onAddCode,
  });

  @override
  State<_LazyCourseCodeExpansion> createState() => _LazyCourseCodeExpansionState();
}

class _LazyCourseCodeExpansionState extends State<_LazyCourseCodeExpansion> {
  bool _expanded = false;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _codesStream;

  @override
  Widget build(BuildContext context) {
    if (_expanded) _codesStream ??= widget.codesQuery.snapshots();
    return Card(
      color: HyAcademyPalette.surface,
      child: ExpansionTile(
        onExpansionChanged: (expanded) => setState(() => _expanded = expanded),
        title: Text(widget.courseTitle,
            style:  TextStyle(color: HyAcademyPalette.textPrimary, fontWeight: FontWeight.bold)),
        subtitle:  Text('افتح لعرض الأكواد وإدارتها',
            style: TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11)),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: widget.onAddCode,
              icon: const Icon(Icons.add),
              label: const Text('إضافة كود لهذا الكورس'),
            ),
          ),
          if (!_expanded)
            const SizedBox.shrink()
          else
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _codesStream,
              builder: (context, codesSnapshot) {
                if (codesSnapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('تعذر جلب الأكواد: ${codesSnapshot.error}',
                        style:  TextStyle(color: HyAcademyPalette.warning)),
                  );
                }
                if (!codesSnapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final codeDocs = codesSnapshot.data!.docs;
                final available = codeDocs.where((doc) {
                  final data = doc.data();
                  return data['isUsed'] != true && data['isDisabled'] != true;
                }).length;
                final usedOrDisabled = codeDocs.length - available;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'متاحة: $available • مستعملة/معطلة: $usedOrDisabled • الإجمالي: ${codeDocs.length}',
                          style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 12),
                        ),
                      ),
                    ),
                    if (codeDocs.isEmpty)
                       Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('لا توجد أكواد مسجلة لهذا الكورس.',
                            style: TextStyle(color: HyAcademyPalette.textMuted)),
                      ),
                    ...codeDocs.map((codeDoc) {
                      final data = codeDoc.data();
                      final isUsed = data['isUsed'] == true;
                      final isDisabled = data['isDisabled'] == true;
                      final isAvailable = !isUsed && !isDisabled;
                      final label = isAvailable
                          ? 'متاح'
                          : (isDisabled ? 'معطل' : 'مستعمل بواسطة ${data['usedBy'] ?? 'طالب'}');
                      return ListTile(
                        dense: true,
                        title: Text((data['code'] ?? codeDoc.id).toString(),
                            style: TextStyle(
                                color: isAvailable ? HyAcademyPalette.success : HyAcademyPalette.warning,
                                fontWeight: FontWeight.bold)),
                        subtitle: Text(label,
                            style:  TextStyle(color: HyAcademyPalette.textSecondary, fontSize: 11)),
                        trailing: Wrap(
                          spacing: 2,
                          children: [
                            IconButton(
                              tooltip: 'نسخ الكود',
                              icon:  Icon(Icons.copy, color: HyAcademyPalette.textSecondary),
                              onPressed: () {
                                final code = (data['code'] ?? codeDoc.id).toString();
                                Clipboard.setData(ClipboardData(text: code));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('تم نسخ الكود')),
                                );
                              },
                            ),
                            TextButton(
                              onPressed: () async {
                                try {
                                  if (isAvailable) {
                                    await codeDoc.reference.update({
                                      'isDisabled': true,
                                      'disabledAt': FieldValue.serverTimestamp(),
                                    });
                                  } else {
                                    await codeDoc.reference.update({
                                      'isUsed': false,
                                      'isDisabled': false,
                                      'usedBy': null,
                                      'userUid': null,
                                      'usedAt': null,
                                    });
                                  }
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('تعذر تحديث الكود: $error')),
                                  );
                                }
                              },
                              child: Text(isAvailable ? 'تعطيل' : 'إعادة إتاحة',
                                  style: TextStyle(
                                      color: isAvailable ? HyAcademyPalette.error : HyAcademyPalette.accent)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
