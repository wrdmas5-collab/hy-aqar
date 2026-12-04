# نشر تحديث Bunny Admin

تم تعديل تطبيق Flutter لاستخدام الدالة المنشورة `bunny-admin` بدلاً من تضمين Stream API Key داخل التطبيق.

## قبل تجربة Flutter

1. افتح Supabase → Edge Functions → `bunny-admin` → Code.
2. استبدل `index.ts` بمحتوى `supabase/functions/bunny-admin/index.ts` الموجود في هذا المشروع.
3. تأكد أن Secret `BUNNY_STREAM_API_KEY` موجود كما أضفته سابقاً.
4. أضف Secret ثانياً باسم `BUNNY_CDN_TOKEN_AUTH_KEY` وضع فيه Token Authentication Key الخاص بالـ Pull Zone المرتبطة بالمضيف `vz-24a7540d-e3b.b-cdn.net`. لا ترسل قيمة المفتاح في المحادثة ولا تضعه في Flutter أو GitHub Actions.
5. اترك Verify JWT with legacy secret على OFF لهذه الدالة فقط؛ الدالة تتحقق من Firebase ID Token داخل الكود.
6. انشر التحديث (Deploy updates).

سبب إعادة النشر: إصدار الدالة السابق كان يربط صلاحية دورات سوق العمل بالحقل `bundles`، بينما واجهة HY Academy تخزنها بالحقل `trainingCourses`. النسخة الحالية تستخدم `courses` للجامعي و`trainingCourses` لسوق العمل.

## ما الذي يفعله Flutter؟

- يطلب Firebase ID Token من المستخدم الحالي.
- يستدعي `bunny-admin` مع `action=createUpload` أو `action=deleteVideo` أو `action=signPlaybackUrl`.
- الرفع الفعلي للملف يبقى مباشراً إلى Bunny عبر TUS باستخدام توقيع مؤقت يعيده الخادم.
- رابط المشاهدة HLS/MP4 يوقّع على الخادم باستخدام سر CDN، بعد التحقق من صلاحيات المستخدم والاشتراك وربط الفيديو بالكورس.
- بعد نجاح الحذف، ينظف Flutter سجلات Firestore وكاش الجهاز بنفس المنطق الموجود سابقاً.

## صور Supabase

هذا التعديل لا يغيّر Supabase Storage إطلاقاً: لا يحذف Buckets، ولا يغيّر سياسات Storage، ولا يغيّر `images` bucket أو روابط الصور/الإعلانات. الدالة تستخدم Edge Functions فقط.
