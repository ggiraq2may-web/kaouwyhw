# دليل بناء KroSecret XP على Codemagic

يحتوي المستودع على ملف `codemagic.yaml` في الجذر، ويعرض سيرَي عمل:

- **unsigned-ios**: يختبر المشروع ويبني IPA غير موقّع دون بيانات Apple.
- **signed-ios**: يبني IPA بتوزيع Ad Hoc باستخدام الشهادة وملف التوفير اللذين تختارهما في Codemagic.

## ربط المستودع وبدء البناء

1. ادخل إلى [codemagic.io](https://codemagic.io) وسجّل الدخول بواسطة GitHub.
2. أضف تطبيقاً جديداً، واختر GitHub ثم المستودع الذي يحتوي `codemagic.yaml` في جذره.
3. وافق على صلاحية قراءة المستودع، وانتظر أن يكتشف Codemagic إعداد YAML. لا تنقل الملف إلى مجلد `KroSecret`.
4. افتح **Start new build** واختر الفرع.
5. اختر `unsigned-ios` إذا أردت البناء من دون إعداد Apple، أو `signed-ios` بعد إكمال إعداد التوقيع أدناه.
6. اضغط **Start new build**. يعرض سجل البناء الاختبارات ومراحل Xcode والتحقق من IPA. لا يعتبر السكربت البناء ناجحاً إذا فشل أي تحقق.
7. بعد نجاح البناء افتح تفاصيله، ثم نزّل ملف IPA من قسم **Artifacts**.

## سير البناء غير الموقّع

اختر `unsigned-ios`. لا يحتاج هذا المسار إلى Apple Developer account أو شهادة أو ملف توفير. يشغّل اختبارات C++ وPython والواجهة، ثم يبني Release لـ iPhone ARM64 ويُنتج:

`KroSecret-XP-Unsigned.ipa`

هذا الملف محفوظ كأثر قابل للتنزيل وفحص بنية التطبيق، لكنه **غير موقّع ولا يمكن تثبيته مباشرة على iPhone**. لا تضف بيانات توقيع إلى هذا المسار.

## إعداد توقيع Ad Hoc الاختياري

يتطلب التثبيت على أجهزة حقيقية اشتراك Apple Developer صالحاً، وشهادة توزيع، وملف Ad Hoc Provisioning Profile يطابق Bundle ID التالي:

`dev.krofullpower.KroSecret`

1. في Apple Developer سجّل أجهزة الاختبار المطلوبة، وأنشئ ملف توفير **Ad Hoc** للتطبيق بهذا المعرّف.
2. في إعدادات فريق Codemagic افتح **Team integrations → Developer Portal → Manage keys**، وأضف App Store Connect API key إذا أردت من Codemagic جلب الشهادات والملفات من بوابة Apple.
3. افتح **codemagic.yaml settings → Code signing identities**، ثم أضف شهادة iOS المناسبة وملف التوفير Ad Hoc، أو اربط تكامل Developer Portal واجلب الملفات المطابقة.
4. شغّل `signed-ios`. يطلب YAML من Codemagic إعداد ملفات Ad Hoc المطابقة، وتضبط أداة `xcode-project use-profiles` إعدادات المشروع مؤقتاً في بيئة البناء.
5. بعد التحقق من التوقيع نزّل `KroSecret-XP-Signed.ipa` من **Artifacts**. لا تُحفظ الشهادة أو المفتاح الخاص أو ملف التوفير داخل Git.

إذا ظهر خطأ عدم تطابق، تحقق من Bundle ID، ونوع ملف التوفير، وانتهاء صلاحيته، ووجود شهادة التوزيع المناسبة. قد يلزم إعادة إنشاء ملف التوفير بعد تغيير الشهادة أو الأجهزة.

## بيانات Telegram وDiscord

- لا تضع مفاتيح Apple أو شهاداتها في المستودع. يتولى Codemagic حفظ مواد التوقيع في **Code signing identities**.
- لا يحتاج البناء إلى Telegram API ID أو API Hash. يدخل المستخدم بيانات تطبيقه داخل التطبيق، وتحفظ الجلسة محلياً في Keychain.
- دعم Discord اختياري. يبقى التنفيذ في المصدر، لكن البناء الافتراضي لا يضمّن Discord Social SDK. تفعيل الموصّل يتطلب إطار العمل الرسمي ومعرّف التطبيق وإعداداً محلياً خاصاً؛ لا تضف أسراراً إلى YAML.

## ما الذي يتحقق منه البناء؟

يتحقق `scripts/prepare_ios.sh` من مشروع Xcode والـscheme المشترك ونسخة iOS الدنيا 16، واستهداف iPhone فقط، ووصف إذن الميكروفون، وأطر Python وLiveKitWebRTC وشريحة ARM64، وسكربتات Python وTelethon، وعدم تتبع ملفات مفاتيح أو جلسات معروفة. بعد البناء يتحقق `scripts/verify_ipa.sh` من بنية `Payload/`, وInfo.plist، والملف التنفيذي، وARM64، والأطر المضمّنة، وPython 3.14 وTelethon وملفات الواجهة والصوت. في سير التوقيع يتحقق أيضاً من التوقيع وملف Ad Hoc.

GitHub Actions يشغّل الاختبارات نفسها على macOS ويحاول إنتاج IPA غير موقّع. لا يغني البناء عن اختبار التثبيت والصوت على iPhone فعلي، ولا يضمن قبول التطبيق في App Store.
