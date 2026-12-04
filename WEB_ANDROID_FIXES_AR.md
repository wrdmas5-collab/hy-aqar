# ملخص تعديلات توافق الويب وAndroid

- `lib/main.dart`: إزالة الاعتماد المباشر على `dart:io`، استخدام خدمات تنزيل شرطية، السماح بتنزيل الملفات من الويب، وتجنب تقييم `PlatformFile.path` في المتصفح. اختيار الملفات يفعّل `readStream` ويستخدم `bytes` كبديل، مع إبقاء قراءة المسار الأصلية على Android.
- `lib/platform/file_chunk_reader.dart`: واجهة قراءة مشتركة بتحميل شرطي حسب المنصة.
- `lib/platform/file_chunk_reader_io.dart`: قراءة ملفات Android من المسار كتدفق، أو من `bytes`/`readStream` عند غياب المسار.
- `lib/platform/file_chunk_reader_web.dart`: قراءة الملف في المتصفح من `readStream` أو `bytes` من دون أي وصول إلى نظام الملفات.
- `lib/platform/web_download_service.dart` وملفا `*_web.dart` و`*_stub.dart`: تنزيل الرابط أو البايتات عبر المتصفح، مع بديل آمن للمنصات غير الويب.
- `lib/services/offline_document_service.dart`: اختيار خدمة مستندات Android أو الويب.
- `lib/services/offline_document_service_web.dart`: حفظ فهرس PDF وبنك الأسئلة وحالة القراءة في تخزين المتصفح، وإرسال المصدر إلى تنزيلات المتصفح.
- `lib/services/offline_document_service_io.dart`: إبقاء التنزيل المشفر والفتح من مساحة التطبيق على الأجهزة.
- `lib/services/offline_video_service.dart`: اختيار تنفيذ تنزيل الفيديو حسب المنصة.
- `lib/services/offline_video_service_web.dart`: تنزيل MP4 من المتصفح وحفظ سجل المنزلات في تخزين الويب.
- `lib/services/offline_video_service_io.dart`: الإبقاء على التخزين المشفر والاستكمال والتشغيل المحلي على Android.
- `lib/services/progressive_video_cache_service.dart` ونسخة الويب: منع استدعاء وسيط `localhost` المعتمد على `dart:io` عند تشغيل الويب.
- `lib/services/bunny_stream_service.dart`: رفع TUS من تدفق أجزاء دون الحاجة إلى `File` أو `path`، مع التحقق من الطول والإزاحة وإبقاء `Content-Length` خارج طلبات المتصفح.
- `WEB_ANDROID_COMPATIBILITY_AR.md`: توثيق آلية التشغيل وحدود المتصفح وإعداد CORS والتنبيه الأمني.
