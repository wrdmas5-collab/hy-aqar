# ربط Bunny Stream الآمن عبر Supabase Edge Function

## البنية المعتمدة

- Firebase Authentication وFirestore يبقيان مسؤولين عن حسابات HY Academy والكورسات والأكواد وصلاحيات الأدمن والمشرفين.
- Supabase Storage يبقى مسؤولاً عن صور التطبيق وإعلانات MP4 كما هو؛ لا تتطلب هذه الإضافة أي تغيير في Buckets أو سياسات Storage أو روابط الصور.
- Supabase Edge Function باسم `bunny-admin` تنفذ عمليات Bunny الإدارية فقط.
- فيديوهات الملف لا تمر عبر Supabase: ينشئ الخادم فيديو Bunny ويصدر تصريح TUS مؤقتاً، ثم يرفع Flutter بايتات الفيديو مباشرة إلى `video.bunnycdn.com/tusupload`.

## الأسرار والإعدادات

### داخل Supabase → Edge Functions → Secrets

يجب أن يوجد السر التالي:

- `BUNNY_STREAM_API_KEY`: مفتاح Stream API الخاص بمكتبة Bunny نفسها. يبقى على الخادم ولا يُضمَّن في Flutter أو APK أو ملفات Web.
- `BUNNY_CDN_TOKEN_AUTH_KEY`: مفتاح Token Authentication الخاص بـ Pull Zone المرتبطة بـ Bunny Stream. يُستخدم على الخادم لتوقيع روابط التشغيل المباشر وHLS؛ لا تضعه في Flutter أو GitHub أو `--dart-define`.

معرّف مكتبة Stream مضبوط افتراضياً في Edge Function على `828001`. يمكن تغييره من أسرار Supabase باستخدام `BUNNY_STREAM_LIBRARY_ID` أو `BUNNY_LIBRARY_ID` دون وضع مفتاح API في التطبيق.

### داخل Flutter

- لا تستخدم `BUNNY_STREAM_API_KEY` أو `BUNNY_CDN_TOKEN_AUTH_KEY` ولا تمررهما في `--dart-define` أو `--dart-define-from-file`.
- يحصل التطبيق على تصريح TUS المؤقت ورابط CDN الموقّع من Edge Function. لم تعد خدمة Flutter توقّع روابط التشغيل محلياً.
- `BUNNY_STREAM_LIBRARY_ID` لم يعد مطلوباً لتنفيذ الرفع والحذف أو إصدار روابط التشغيل من Flutter؛ الخادم هو مصدر Library ID.

## إعداد Edge Function

ملف المصدر الموجود في `supabase/functions/bunny-admin/index.ts`.

إعداد الدالة في `supabase/config.toml`:

```toml
[functions.bunny-admin]
verify_jwt = false
```

يُترك تحقق Supabase JWT الافتراضي معطلاً لهذه الدالة فقط لأن التطبيق يرسل Firebase ID Token في ترويسة `Authorization`. تتحقق الدالة من توقيع Firebase token و`iss` و`aud` عبر Google JWKS، ثم تقرأ سجل `users/{uid}` وسجل المشرف المرتبط من `sub_admins` وتتحقق من الصلاحيات قبل استدعاء Bunny. لا يعني ذلك أن الدالة عامة بلا مصادقة.

العمليات المتاحة:

- `createUpload`: إنشاء سجل الفيديو في Bunny وإرجاع `videoId` و`libraryId` و`expirationTime` و`signature` و`tusEndpoint` لتوقيع TUS مؤقت.
- `deleteVideo`: حذف الفيديو من Bunny بعد التحقق من الأدمن وصلاحية القسم.
- `checkVideo`: التحقق من وجود فيديو مسجل في `video_assets` وحالته في Bunny.
- `signPlaybackUrl`: التحقق من سجل الفيديو وربطه بمحاضرة منشورة واشتراك الطالب الفعّال أو صلاحية الأدمن، ثم إصدار رابط CDN مؤقت موقّع.

صلاحيات المشرف الفرعي المطابقة لكود HY Academy:

- الكورسات الجامعية: `permissions.courses`.
- دورات سوق العمل: `permissions.trainingCourses`.

الأدمن الأساسي لا يحتاج صلاحية قسم منفصلة. حساب المشرف يجب أن يكون `isActive: true` وأن يتطابق `users/{uid}.subAdminId` مع `sub_admins/{id}.authUid`.

## استدعاء الدالة من Flutter

يستدعي `BunnyStreamService` الدالة بواسطة Supabase Flutter Functions Client، ويرسل Firebase ID Token في `Authorization: Bearer ...`. يضيف Supabase client مفتاحه العام `apikey` تلقائياً. يجب أن يكون Supabase قد تم تهيئته بالفعل في التطبيق.

بعد إنشاء التصريح، يرسل التطبيق ملف الفيديو مباشرة إلى Bunny عبر TUS، مع `AuthorizationSignature` و`AuthorizationExpire` و`VideoId` و`LibraryId` في طلب إنشاء جلسة TUS وكل طلب PATCH. لا تُرسل `BUNNY_STREAM_API_KEY` من التطبيق.

## CORS لرفع الويب

لأن المتصفح يرفع بايتات الملف مباشرة إلى `video.bunnycdn.com`، يجب أن تسمح إعدادات Bunny CORS بطلبات `OPTIONS` و`POST` و`PATCH`، وأن تسمح بعناوين TUS مثل `Tus-Resumable` و`Upload-Length` و`Upload-Metadata` و`Upload-Offset` و`AuthorizationSignature` و`AuthorizationExpire` و`VideoId` و`LibraryId` و`Content-Type`. يجب أيضاً إظهار ترويستي الاستجابة `Location` و`Upload-Offset` للمتصفح.

لا يحتاج رفع TUS من Flutter إلى إرسال `AccessKey`؛ التصريح المؤقت يصدره الخادم.

## ملاحظة بشأن حذف الفيديو

تؤكد الدالة حذف الأصل من Bunny أولاً. بعد نجاحها ينظف Flutter كاش الفيديو المحلي، وسجل `video_assets`، ومرجع المحاضرة في Firestore. لا تعدّل هذه الدالة Supabase Storage أو صور المتجر.

## CDN Token Authentication

`BUNNY_CDN_TOKEN_AUTH_KEY` ليس `BUNNY_STREAM_API_KEY`. يجب إضافته كسِر منفصل في Supabase → Edge Functions → Secrets. خذ قيمته من إعدادات Token Authentication في Pull Zone المرتبطة بالمضيف `vz-24a7540d-e3b.b-cdn.net`، ولا ترسلها في المحادثة. تقوم عملية `signPlaybackUrl` بتوقيع الرابط داخل الخادم فقط، وتتحقق من أن الفيديو ما زال مرتبطاً بمحاضرة وأن اشتراك الطالب فعال أو أن المستخدم أدمن/مشرف مخوّل. إذا ظهر خطأ بأن السر غير موجود، أضفه ثم أعد Deploy updates للدالة.

## البناء والاختبار

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build web --release
```

اختبر أولاً بحساب الأدمن الأساسي: ارفع فيديو صغيراً في كورس جامعي، ثم جرّب فيديو في دورة سوق العمل، ثم اختبر حذف فيديو تجريبي. بعد نجاح الأدمن، اختبر المشرف الفرعي بحساب لديه `courses: true` أو `trainingCourses: true` حسب القسم. لا تستخدم فيديو إنتاجياً للاختبار الأول.
