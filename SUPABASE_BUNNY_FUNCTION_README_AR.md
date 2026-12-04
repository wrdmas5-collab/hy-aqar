# HY Academy – bunny-admin Edge Function

هذا الملف هو المصدر الكامل للدالة `bunny-admin`.

## ما الذي تدعمه؟
- `createUpload`: يتحقق من Firebase Admin/صلاحية المشرف، ينشئ سجل فيديو في Bunny، ويعيد تصريح TUS مؤقتاً. بايتات الفيديو تُرفع من Flutter مباشرة إلى Bunny، ولا تمر عبر Supabase Storage.
- `deleteVideo`: يتحقق من الصلاحية ثم يحذف الفيديو من Bunny.
- `checkVideo`: يتحقق من وجود الفيديو وحالته في Bunny.
- `signPlaybackUrl`: يتحقق من ارتباط الفيديو بمحاضرة منشورة واشتراك الطالب أو صلاحية الإدارة، ثم يصدر رابط تشغيل CDN موقّعاً قصير الصلاحية.

## أسرار Supabase المطلوبة
- `BUNNY_STREAM_API_KEY` (مطلوب، ويجب أن يبقى في Supabase Secrets فقط).
- `BUNNY_CDN_TOKEN_AUTH_KEY` (مطلوب لتوقيع روابط تشغيل CDN؛ يؤخذ من Token Authentication في Pull Zone المرتبطة بمكتبة Stream).
- `BUNNY_STREAM_LIBRARY_ID` أو `BUNNY_LIBRARY_ID` (اختياري؛ الافتراضي `828001`).

لا تضع `BUNNY_STREAM_API_KEY` أو `BUNNY_CDN_TOKEN_AUTH_KEY` في Flutter أو داخل هذا الملف أو GitHub Actions. أضفهما فقط من Supabase → Edge Functions → Secrets.

## إعداد الدالة
1. افتح Supabase → Edge Functions → bunny-admin → Code.
2. استبدل كل محتوى `index.ts` بالمحتوى الموجود في هذا المجلد.
3. تأكد أن Verify JWT with legacy secret مغلق OFF لهذه الدالة فقط؛ الدالة تتحقق من Firebase ID Token بنفسها.
4. اضغط Deploy updates.
5. لا تغيّر Storage أو buckets أو سياسات الصور؛ هذه الدالة لا تلمسها.

## الربط مع HY Academy
- Firebase project ID: `hy-aqar`.
- الأدمن الأساسي: ملف `users/{authUid}`، `isAdmin=true` أو `role=admin`، ورقم الهاتف المحجوز `+963967834966`.
- المشرف الفرعي: `users/{authUid}.subAdminId` يشير إلى مستند `sub_admins/{id}`؛ يجب أن يطابق `authUid`، وأن يكون `isActive=true`.
- صلاحية الكورسات الجامعية: `permissions.courses`.
- صلاحية دورات سوق العمل: `permissions.trainingCourses`.

هذه الحقول تمت مطابقتها مع كود Flutter في النسخة التي فُحصت. إذا تغير رقم الأدمن الأساسي أو أسماء الصلاحيات لاحقاً، حدّث الثوابت/الربط هنا أيضاً.

## ملاحظة أمان مهمة
يجب أن تمنع Firestore Security Rules المستخدمين العاديين من تعديل `isAdmin` أو `role` أو `subAdminId` أو `sub_admins.permissions` و`isActive`. الدالة تتحقق من سجلات Firestore الحالية، لذلك لا بد أن تكون هذه الحقول محمية من التعديل الذاتي.

هذه الدالة مخصصة لإدارة Bunny فقط. لا تُعدّل أو تحذف Supabase Storage buckets أو كود صور التطبيق.
