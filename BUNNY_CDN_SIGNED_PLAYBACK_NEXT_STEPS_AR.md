# تشغيل روابط Bunny الموقعة عبر Supabase

## ما تم تجهيزه

- يقرأ `supabase/functions/bunny-admin/index.ts` السر `BUNNY_CDN_TOKEN_AUTH_KEY` من Supabase Edge Function Secrets.
- يصدر الإجراء `signPlaybackUrl` رابط CDN موقّعاً قصير الصلاحية باستخدام Directory Token حتى يشمل HLS playlist والمقاطع النسبية التابعة له.
- لا يوجد مفتاح CDN Token Authentication أو Stream API داخل ملفات Flutter.
- خدمة Flutter في `lib/services/bunny_stream_service.dart` تستدعي `bunny-admin` وترسل Firebase ID Token، ثم تستخدم الرابط الموقّع.
- رفع بايتات الفيديو ما زال مباشراً إلى Bunny عبر TUS بالتصريح المؤقت؛ لا تمر ملفات الفيديو عبر Supabase Storage.
- لم يتم تعديل Supabase Storage أو Bucket الصور أو كود رفع الصور.

## المطلوب بعد إضافة السر إلى Supabase

1. في Supabase Dashboard افتح Edge Functions ثم `bunny-admin` ثم Code.
2. استبدل ملف `index.ts` بالمحتوى الموجود في `supabase/functions/bunny-admin/index.ts` داخل هذا المشروع.
3. تأكد أن إعداد Verify JWT للدالة فقط OFF، لأن الدالة تتحقق من Firebase ID Token بنفسها.
4. اضغط Deploy updates.
5. بعد نجاح النشر، ابنِ نسخة Flutter الجديدة واختبر تشغيل فيديو من حساب طالب لديه اشتراك نشط.

## الأسرار المطلوبة في Supabase Edge Function Secrets

- `BUNNY_STREAM_API_KEY`
- `BUNNY_CDN_TOKEN_AUTH_KEY`

لا تضع أيّاً منهما داخل Flutter أو GitHub أو YAML.

## ملاحظات

- يجب أن يبقى CDN token authentication مفعّلاً في إعدادات مكتبة Bunny Stream كما هو الآن.
- لا تفعّل Embed view token authentication؛ المشغّل الحالي يستخدم روابط CDN مباشرة وليس iframe.
- صلاحية رابط المشاهدة الافتراضية ساعتان، وتُحدّد داخل الخادم، ويمكن تجديدها بطلب رابط جديد.
- لا تغيّر إعدادات Supabase Storage أو Buckets الخاصة بالصور.
- لم يتم تنفيذ اتصال فعلي إلى Bunny أو حساب Supabase من بيئة التطوير؛ يلزم اختبار التشغيل بعد نشر الدالة.
