# تحديث كامل لدالة bunny-admin

تم استبدال `supabase/functions/bunny-admin/index.ts` بمصدر كامل من 538 سطراً.

## التحقق من الحسابات
- Firebase Project ID: `hy-aqar`.
- يقرأ الدالة ملف `users/{Firebase Auth UID}` الذي ينشئه التطبيق عند تسجيل الدخول.
- الأدمن الأساسي يجب أن يكون `isAdmin=true` أو `role=admin`، وألا يحتوي على `subAdminId`، وأن يطابق رقم الهاتف المحجوز `+963967834966`.
- المشرف الفرعي يجب أن يكون له `subAdminId` في ملف users، وأن يطابق `sub_admins/{subAdminId}.authUid`، وأن تكون `isActive=true`.
- صلاحية الجامعي: `permissions.courses`.
- صلاحية سوق العمل: `permissions.trainingCourses` (مطابقة لحقول النموذج الفعلية في lib/main.dart).

## العمليات
- `createUpload`: إنشاء سجل Bunny وإصدار تصريح TUS مؤقت.
- `deleteVideo`: حذف الفيديو من Bunny بعد التحقق من الصلاحية.
- `checkVideo`: التحقق من وجود فيديو مسجل في HY Academy وفحص حالته في Bunny.

## الأسرار
- يقرأ `BUNNY_STREAM_API_KEY` من Supabase Edge Function Secrets فقط.
- Library ID يقرأ `BUNNY_STREAM_LIBRARY_ID` أو `BUNNY_LIBRARY_ID`، والافتراضي `828001`.
- لا يوجد مفتاح Bunny Stream API داخل ملفات Flutter.

## إعدادات لم تُمس
لم يتم تغيير كود Supabase Storage أو bucket الصور أو تهيئة رفع الصور وعرضها. `supabase/config.toml` يحتفظ بإعداد `verify_jwt = false` لهذه الدالة فقط، لأنها تتحقق من Firebase ID Token داخل الكود.

## مهم قبل النشر
تأكد من أن Firestore Security Rules تمنع المستخدم العادي من تعديل `isAdmin` و`role` و`subAdminId`، وتمنع المشرف من تعديل `permissions` أو `isActive` لنفسه. لم يتضمن أرشيف Flutter ملف قواعد Firestore، لذلك لم يتم تعديلها أو الادعاء بمراجعتها.


## إضافة توقيع روابط التشغيل من الخادم
- أضيف الإجراء `signPlaybackUrl` لإصدار روابط HLS/MP4 موقعة بمفتاح `BUNNY_CDN_TOKEN_AUTH_KEY` الموجود في Supabase Secrets.
- يتحقق الإجراء من Firebase ID Token، وربط `video_assets` بمحاضرة داخل `courses` أو `training_courses`، واشتراك الطالب عبر `unlockedUsers` أو صلاحية الإدارة/المشرف للقسم.
- لا يحتاج تطبيق Flutter إلى مفتاح CDN Token Authentication؛ يستقبل URL موقّعاً قصير الصلاحية فقط.
