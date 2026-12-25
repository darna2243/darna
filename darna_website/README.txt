دارنا - مشروع أولي متعدد الأجهزة

الملفات:
- index.html: واجهة الموقع كاملة.
- setup.sql: الجداول والصلاحيات وإعداد Realtime في Supabase.

خطوات التشغيل:
1) افتح https://supabase.com وأنشئ مشروعاً جديداً.
2) من SQL Editor الصق محتوى setup.sql وشغّله.
3) من Project Settings > API انسخ Project URL و anon/public key.
4) افتح index.html في Visual Studio Code.
5) في آخر الملف ابحث عن:
   const SUPABASE_URL = "ضع_رابط_مشروعك_هنا";
   const SUPABASE_ANON_KEY = "ضع_مفتاح_anon_public_هنا";
   واستبدل النصين بالقيم من Supabase.
6) قبل أن ينشئ الأعضاء حساباتهم، أضف عناوين بريدهم المسموح بها في SQL Editor:
   insert into public.allowed_emails(email) values ('email1@example.com'), ('email2@example.com');
   استبدل العناوين ببريد أفراد المنزل فقط. هذا يمنع أي شخص آخر من الوصول لبياناتكم.
7) من Authentication > Providers تأكد أن Email مفعّل.
   للتجربة السهلة يمكن تعطيل Confirm email من Authentication settings.
8) شغّل index.html باستخدام إضافة Live Server في VS Code.
8) كل فرد يفتح رابط الموقع، وينشئ حساباً باسمه وبريده الإلكتروني وكلمة مرور.
   يجب أن يستخدم الجميع نفس نسخة الموقع ونفس مشروع Supabase.

مهم:
- البيانات محفوظة على Supabase وتظهر لجميع الأعضاء من هواتف مختلفة.
- هذه نسخة أولية لمنزل واحد. فقط عناوين البريد التي أضفتها إلى allowed_emails تستطيع الوصول إلى بيانات المنزل.
- لا تشارك anon key في أي مكان عام غير واجهة الموقع، ولا تستخدم service_role key في المتصفح مطلقاً.
- لا توجد حالياً إشعارات Push فعلية؛ التذكيرات تظهر داخل لوحة الموقع عند فتحه. يمكن إضافة إشعارات لاحقاً.
- للنشر على الإنترنت استخدم Netlify أو Vercel وارفع index.html، ثم شارك الرابط مع أفراد المنزل.
