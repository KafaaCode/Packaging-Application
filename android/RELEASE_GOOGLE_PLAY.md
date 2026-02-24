# ترخيص التطبيق للنشر على Google Play

## الخطوة ١: إنشاء مفتاح التوقيع (مرة واحدة فقط)

افتح **PowerShell** أو **CMD** من مجلد المشروع ثم نفّذ:

```powershell
cd "c:\Users\DELL\Desktop\newfrip trad\Packaging-Application\android"

keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

سيطلب منك:
- **كلمة مرور المتجر (store password)** – اختر كلمة مرور واحفظها.
- **الاسم، المؤسسة، إلخ** – يمكنك الإجابة أو الضغط Enter.
- **كلمة مرور المفتاح (key password)** – غالباً نفس كلمة مرور المتجر (أو اضغط Enter لاستخدام نفسها).

**مهم:** احفظ كلمة المرور واسم الـ alias (`upload`) في مكان آمن. إذا فقدت الملف أو كلمة المرور لا تستطيع تحديث التطبيق على Play Store.

---

## الخطوة ٢: إنشاء ملف `key.properties`

في مجلد `android` أنشئ ملفاً اسمه **`key.properties`** (بدون .example) وضعه فيه:

```properties
storePassword=كلمة_مرور_المتجر_اللي_حطيتها
keyPassword=كلمة_مرور_المفتاح_اللي_حطيتها
keyAlias=upload
storeFile=../upload-keystore.jks
```

- غيّر `كلمة_مرور_المتجر_...` و `كلمة_مرور_المفتاح_...` إلى الكلمات اللي استخدمتها في الخطوة ١.
- الـ **keyAlias** يكون `upload` إذا ما غيّرته في keytool.
- **لا ترفع هذا الملف ولا ملف `.jks` إلى Git** (موجودين في .gitignore).

---

## الخطوة ٣: بناء حزمة التطبيق (AAB) للـ Play Store

من مجلد المشروع الرئيسي:

```powershell
cd "c:\Users\DELL\Desktop\newfrip trad\Packaging-Application"
flutter build appbundle --release
```

الملف الجاهز للرفع سيكون في:

`build\app\outputs\bundle\release\app-release.aab`

---

## الخطوة ٤: رفع التطبيق على Google Play

1. ادخل إلى [Google Play Console](https://play.google.com/console).
2. اختر التطبيق (أو أنشئ تطبيقاً جديداً).
3. من القائمة: **الإنتاج** أو **Testing** → **إنشاء إصدار جديد**.
4. ارفع ملف **app-release.aab**.
5. املأ بيانات الإصدار (ما يطلبه المتجر) ثم أرسل للمراجعة.

---

## نسخ احتياطي (مهم)

- انسخ **upload-keystore.jks** و **key.properties** (أو على الأقل كلمات المرور واسم الـ alias) إلى مكان آمن (محرك خارجي أو تخزين سحابي خاص).
- بدون الملف وكلمة المرور لا يمكنك تحديث نفس التطبيق لاحقاً على Play Store.
