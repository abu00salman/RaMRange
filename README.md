# RaMRange
RaMRange for iOS Apps Arrangement

## إصدار 0.4.0 التجريبي • RootHide • iPhone iOS 15

يتعرف الإصدار على Mail بمعرّف com.apple.mobilemail، ويُلحقه بمجلد Apple أو Apple  إذا توفرت سعة. تم استخراج 72 معرّفًا من [قائمة Apple](https://support.apple.com/id-id/guide/deployment/depece748c41/1/web/1.0). يعتمد التصحيح على المعرّف أو فئة محلية عند توفرها أو النطاق الحكومي السعودي. لا يُستخدَم تشابه الأسماء لنقل محتويات المجلدات. تبقى المجلدات غير المطابقة لسجل الإدارة دون تعديل. عند الفحص، يجري اختبار داخلي للبريد وGmail ومجلد شخصي على بيانات وهمية قبل تفعيل الحفظ.

واجهة عربية مستقلة. بعد تثبيت حزمة DEB عبر Sileo، افتح RaMRange من الشاشة الرئيسية. يبدأ الفحص عند فتح التطبيق ويمكن تكراره عبر «فحص ومعاينة» ولا يكتب التغييرات إلا بعد اختيار «تطبيق التصنيفات» وتأكيد الحفظ. لا يحتاج إلى Python أو NewTerm على الآيفون.
يقارن التطبيق محتوى الأيقونات وتكرارها بعد قراءة المعاينة من صيغة الملف، ويتحقق من بقاء المجلدات الأصلية على صفحاتها. عند ظهور رمز V1 إلى V10 يتوقف الحفظ. نفّذ Respring فقط بعد ظهور رسالة نجاح الحفظ.

يطلب الإصدار 0.4.0 إذن القراءة والكتابة لمجلدي SpringBoard وRaMRange داخل مكتبة المستخدم فقط. يعرض الفحص رمز الخطأ لكل مسار عند تعذر الوصول. لا يغيّر الفحص ترتيب الشاشة.


- تشمل المعاينة التطبيقات المتفرقة ومراجعة مجلدات Others الموثّقة، وتستخرج تطبيقات Apple من مجلدات الأداة الأخرى. تذهب التطبيقات غير المصنفة إلى Others. يضيف التطبيق الأيقونات إلى نهاية مجلدات RaMRange التي أمكن تحديدها من النسخة السابقة أو سجل المجلدات. عند امتلاء المجلد أو تعذر التحقق من مصدره ينشئ مجلدًا مرقمًا بحد أقصى 36 تطبيقًا. إذا كشف النظام أيقونات جديدة عند إعادة تشغيل الواجهة، افتح التطبيق وكرّر الحفظ لها. لا تُضاف تطبيقات موجودة في مكتبة التطبيقات فقط.
- تبقى المجلدات القديمة بمحتوياتها وترتيبها النسبي. قد تتغير إحداثياتها عند سد الفراغات. لا يتغير الشريط السفلي. تُستثنى كامل الصفحة التي تحتوي ويدجت أو بنية غير معروفة، بما في ذلك تطبيقاتها المتفرقة.
- تحفظ الواجهة نسخة قبل الكتابة. زر «استرجاع الترتيب السابق» مخصص لآخر ترتيب حفظته الواجهة عند تطابق الأيقونات والبيانات الأخرى. لا يستورد النسخ القديمة من سطر الأوامر. بعد التحقق من الحفظ أو الاسترجاع، اضغط «Respring الآن». إذا لم يستجب النظام فاستخدم زر الجيلبريك اليدوي ثم افتح التطبيق مجددًا.
- ميزات 0.4.0 الجديدة تحتاج إلى اختبار على الجهاز. قد يمنع النظام قراءة الملف أو يتجاهل التعديل أو يعيد ضبط ترتيب الشاشة. احتفظ بنسخة مستقلة قبل التجربة. تُقرأ بيانات التطبيقات محليًا فقط.

## Development

The mobile package uses native UIKit and local rules. The Python CLI under pkg is retained as a legacy reference and rule source only. It is excluded from this DEB. Its tests do not execute the UIKit implementation. Native layout persistence, app launch, private metadata availability and icon registration require device testing.

On Linux install Python 3.12, make and dpkg-deb. Run the following inside a virtual environment.

```sh
pip install ziglang==0.13.0 lief==1.0.0 Pillow
make build ZIG="$(python3 -c 'import ziglang, pathlib; print(pathlib.Path(ziglang.__file__).parent / "zig")')"
```

The cross-build uses minimal arm64 declarations and generated linker import stubs. These do not validate runtime symbol availability. The package check verifies the iOS target, signature page hashes, icon dimensions and rule assets.
