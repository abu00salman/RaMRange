# RaMRange
RaMRange for ios Apps Arrangement 

**iPhone Home Screen organizer · RootHide · iOS 15 · 0.2.1 alpha**

أداة تجريبية تعمل محليًا من NewTerm. تستهدف آيفون بشبكة ٤ × ٦. لم تُختبر بعد على جهاز حقيقي. لا تظهر لها أيقونة مستقلة ولا تعمل في الخلفية.

## التجربة
ثبّت Python 3.8 أو أحدث من مصدر متوافق مع RootHide وحزمة DEB عبر Sileo. شغّل بحساب mobile. إذا تعذر تثبيت الاعتماد فلا تتجاوز فحص الحزم.

| الأمر | الوظيفة |
|---|---|
| `ramrange --diagnose` | فحص للقراءة فقط للمسارات العادية ومسارات RootHide. يتوقف عند وجود ملفين مختلفين أو تنسيق غير مدعوم |
| `ramrange --all` | معاينة إعادة تصنيف كل أيقونات الشاشة بما فيها محتويات المجلدات الخاصة، مع إبقاء الشريط السفلي |
| `ramrange --all --apply` | فرز شامل بعد تأكيد APPLY. يتحقق من النسخة الاحتياطية قبل تغيير الترتيب |
| `ramrange --undo` | اكتب UNDO للرجوع لما قبل آخر فرز ناجح بهذا الإصدار. يحفظ ترتيبك الحالي أيضًا. عند اختلاف الأيقونات أو بيانات الشاشة يتوقف |
| `ramrange --demo` | معاينة بيانات تجريبية |
| `ramrange` | معاينة ترتيب الشاشة من دون كتابة |
| `ramrange --apply` | اكتب رقم التطبيق ثم رقم الفئة لتصحيح التصنيف. اضغط Enter للمراجعة النهائية ثم اكتب APPLY للحفظ أو Enter للإلغاء |
| `ramrange --apply --limit 18` | حد أصغر لكل مجلد. الافتراضي 36 |
| `ramrange --check` | عرض المجلدات المحفوظة بعد Respring |
| `ramrange --restore` | اختر رقم النسخة ثم اكتب RESTORE |

احتفظ بنسخة احتياطية مستقلة قبل التطبيق. بعد الحفظ أو الاستعادة نفذ Respring يدويًا وتحقق بصريًا. قد يستبدل SpringBoard الملف أو يعيد ضبط ترتيب الشاشة. فحص الملف وحده لا يثبت ظهور الترتيب. الاستعادة التلقائية للملف تتطلب تطابق الأيقونات والبيانات خارج الصفحات. لا تنشر ملف الترتيب أو مخرجاتك الشخصية في Issues.

## How it works

- Reads visible layout entries from `/var/mobile/Library/SpringBoard/IconState.plist`. App Library-only apps are outside scope.
- Uses local bundle names, IDs, some store genre metadata and Arabic/English rules. Missing metadata or ambiguous names may require manual review. No network requests.
- Rebuilds pages and moves custom folders together to the front. Recognized folders retain their assignments unless edited. Review is reclassified each run. Dock stays outside the sort. Folder positions and page boundaries can change. Avoid layouts with hidden pages, Focus rules, grid tweaks or widgets. Unrecognized entries abort the operation.
- Writes a timestamped original under `/var/mobile/Library/RaMRange/`, checks icon multiplicities and unchanged non-page fields, then replaces the file atomically. The live system can still write concurrently. No automatic respring.
- Requires a readable, writable layout, mobile UID 501 and Python 3 with plistlib. Dependency availability, path handling, the private layout format and respring persistence need device verification.

## Build and test
Run `make build` on Linux with Python 3.8+, make and dpkg-deb. The resulting iphoneos-arm64e package contains a Python script. Tests use synthetic data and temporary files. Download the zipped package from the successful GitHub Actions run under Artifacts if available.
