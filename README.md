# HY Academy

تطبيق Flutter يستخدم Firebase Authentication وCloud Firestore للحسابات والبيانات، وSupabase للملفات والصور، وBunny Stream للفيديوهات.

## Bunny Stream بدون Cloud Run

رفع الفيديو وتشغيله وحذفه يتم مباشرة من التطبيق عبر Bunny Stream. لا توجد خدمة Cloud Run أو خادم إضافي في هذا المشروع. راجع `BUNNY_DIRECT_SETUP_AR.md` قبل البناء.

## تسجيل الدخول

يعتمد تسجيل الدخول على Firebase Authentication. الحسابات القديمة التي كانت محفوظة في Firestore فقط يمكن ترحيلها عند إدخال كلمة المرور القديمة الصحيحة. راجع `FIREBASE_LOGIN_REPAIR_AR.md`.
