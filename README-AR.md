# MedTrack — مشروع قيد التنفيذ

هذه نسخة تطويرية موسعة وليست إصدارًا نهائيًا معتمدًا. تتضمن واجهة Android-ready، تسجيل دخول باسم المستخدم عبر Supabase Edge Function، أساس قاعدة بيانات متعدد المستخدمين، تقدم الموديولات، أهدافًا، مؤقتًا أوليًا، دردشة Realtime، ومخزن Offline Queue مبدئي.

## المتطلبات
- Node.js 22 LTS
- Git
- حساب GitHub وSupabase وCloudflare
- Android Studio (للتشغيل المحلي على Android)

## الإعداد المحلي
1. فك ضغط المشروع.
2. افتح مجلد MedTrack في VS Code.
3. افتح Terminal داخل المجلد وشغّل `npm install`.
4. انسخ `.env.example` إلى `.env.local`.
5. ضع Supabase Project URL وPublishable/anon key في `.env.local`.
6. أنشئ مشروع Supabase، ثم نفّذ `supabase/migrations/0001_initial_schema.sql` في SQL Editor.
7. انشر Edge Function `username-login` واضبط Secrets `SUPABASE_URL` و`SUPABASE_SERVICE_ROLE_KEY` من Supabase CLI/Dashboard.
8. شغّل `npm run dev`.

## ملاحظة مصادقة مهمة
Edge Function الحالية تبحث عن اسم المستخدم النشط وتعيد البريد المرتبط به، ثم يتم التحقق من كلمة المرور بواسطة Supabase Auth في العميل. لا تضع Service Role Key في تطبيق العميل. أنشئ حسابات المستخدمين من Supabase Dashboard أو Edge Function إدارية موثوقة بعد إضافة تحقق admin كامل.

## المزامنة والاختبارات
Offline Queue الحالية أساس أولي؛ يلزم إضافة تعارضات الإصدارات (optimistic concurrency)، وسجل نقاط ذري server-side، واختبارات تكامل على مشروع Supabase فعلي قبل اعتبارها جاهزة للإنتاج.

## بناء Android
بعد `npm install` و`npm run build`: `npx cap add android` ثم `npx cap sync android`. افتح مجلد `android` في Android Studio وابنِ APK. GitHub Actions workflow يخرج Debug APK كـ Artifact.

## لا ترفع الأسرار
لا ترفع `.env.local` أو مفاتيح service role أو مفاتيح توقيع Android إلى GitHub.
