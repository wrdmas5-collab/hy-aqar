# الخطوة التالية – تشغيل وفحص HY Academy على Windows

افتح PowerShell داخل مجلد `HY_Academy` بعد فك ضغط الملف، ثم نفّذ الأوامر بالترتيب:

```powershell
flutter pub get
flutter analyze
flutter run --dart-define-from-file=bunny_keys.json
```

إذا انتهى `flutter analyze` برسالة `No issues found!` شغّل التطبيق بالأمر الثالث.

لإنشاء APK بعد نجاح الفحص:

```powershell
flutter build apk --release --dart-define-from-file=bunny_keys.json
```

تأكد في Firebase Console من تفعيل `Authentication > Sign-in method > Email/Password`.

اختبار الدخول المقترح:

1. جرّب دخول الأدمن الأساسي من صفحة تسجيل الدخول، وليس إنشاء الحساب.
2. من لوحة الأدمن أنشئ مشرفاً فرعياً بصلاحيات محددة، ثم سجّل الخروج وجرّب دخوله برقم هاتفه وكلمة المرور التي حددتها.
3. سجّل بحساب طالب وتأكد من عدم ظهور زر أو لوحة الأدمن.
4. أغلق التطبيق وافتحه مجدداً للتأكد من استعادة الجلسة.

لا تختبر حذف التطبيق وإعادة تثبيته قبل التأكد من تفعيل Android Backup على الهاتف وانتظار إنشاء نسخة احتياطية. حتى عند تفعيله، لا يمكن ضمان استعادة جلسة Firebase على كل جهاز؛ قد يطلب التطبيق تسجيل الدخول مجدداً بينما تبقى بيانات الحساب السحابية محفوظة.

إذا ظهر خطأ في `flutter analyze`، انسخ النتيجة كاملة وأرسلها كما هي.
