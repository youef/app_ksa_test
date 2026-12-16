# الهيكل المعتمد لتطبيق حيّنا — iOS Native

## بنية المستودع

جميع ملفات التطبيق الجديد محصورة داخل هذا المجلد. لا تُنقل أو تُعدّل ملفات التطبيق القديم.

```text
Hayna-iOS-Swift/
├── App/
│   ├── HaynaApp.swift                 # نقطة تشغيل SwiftUI
│   ├── AppState.swift                 # حالة الجلسة ومسار الدخول
│   └── RootFlowView.swift             # Welcome → Auth → Location → Home
├── Core/
│   ├── Configuration/                 # إعدادات البيئات وقراءة Build Settings
│   ├── DesignSystem/                   # الألوان والخطوط والمقاييس
│   ├── Location/                       # Core Location والتحقق الجغرافي
│   ├── Networking/                     # أخطاء الشبكة والعميل المشترك
│   ├── Supabase/                       # Auth / Database / Storage / RPC
│   ├── Persistence/                    # Keychain وبيانات الجهاز
│   ├── Notifications/                  # APNs وإدارة أذونات الإشعارات
│   ├── Permissions/                    # بوابات الأذونات
│   ├── Security/                       # حماية البيانات والجلسات
│   └── Utilities/                      # أدوات عامة
├── Shared/
│   ├── Components/                     # عناصر واجهة مشتركة
│   ├── Modifiers/                      # تعديلات SwiftUI
│   ├── Models/                         # نماذج مشتركة
│   ├── Extensions/                     # امتدادات
│   └── Accessibility/                  # دعم VoiceOver
├── Features/
│   ├── Launch/                         # شاشة الإطلاق
│   ├── Onboarding/                     # الترحيب والتعريف
│   ├── Authentication/                 # دخول/تسجيل/استعادة كلمة المرور
│   ├── LocationVerification/           # تحديد المنطقة والمدينة والحي
│   ├── MainTab/                        # التنقل الرئيسي
│   ├── Home/                           # الصفحة الرئيسية
│   ├── Search/                         # البحث
│   ├── Community/                      # المجتمع والمنشورات والأسئلة
│   ├── Marketplace/                    # السوق والمنتجات والسلة والطلبات
│   ├── ServicesDirectory/              # دليل الأنشطة والخدمات
│   ├── Map/                            # الخريطة والأماكن
│   ├── Messaging/                      # المحادثات والرسائل
│   ├── Notifications/                   # الإشعارات
│   ├── Stories/                        # القصص واليوميات
│   ├── Live/                           # البث المباشر
│   ├── Carpooling/                     # المشاوير والتنقل
│   ├── Requests/                       # طلبات المساعدة والإعارة
│   ├── Weather/                        # الطقس
│   ├── Emergency/                      # الطوارئ والتنبيهات
│   ├── Profile/                        # الملف الشخصي
│   ├── Settings/                       # الإعدادات والخصوصية
│   ├── Support/                        # الدعم والتواصل
│   └── Administration/                 # الإدارة والإشراف حسب الدور
├── Resources/
│   ├── Assets.xcassets/
│   ├── Localization/ar/
│   ├── Localization/en/
│   ├── Fonts/
│   └── Privacy/
├── Tests/
│   ├── UnitTests/
│   ├── IntegrationTests/
│   └── UITests/
├── Build/
│   ├── Configuration/
│   ├── Signing/
│   └── CI/
├── Documentation/
│   ├── BUILDING.md
│   ├── IMPLEMENTATION-STATUS.md
│   └── LEGACY-FEATURE-MAPPING.md
├── Info.plist
└── project.yml                         # XcodeGen project definition
```

## هيكل كل ميزة

عند بدء تنفيذ أي ميزة، نضيف فقط الملفات المطلوبة فعلياً وفق هذا النمط:

```text
FeatureName/
├── Views/              # شاشات SwiftUI
├── ViewModels/         # حالة العرض وتنسيق الأوامر
├── Models/             # نماذج المجال
├── Repositories/       # عقود ومصادر البيانات
├── Services/           # منطق المجال والتكاملات
├── Components/         # عناصر خاصة بالميزة
└── Tests/              # اختبارات الميزة عند الحاجة
```

لا ننشئ ملفات فارغة لمجرد ملء المجلدات.

## تدفق المستخدم الإلزامي

1. Launch / Welcome.
2. شاشة حساب واحدة تجمع تسجيل الدخول وإنشاء الحساب.
3. التحقق من جلسة Supabase الحقيقية.
4. التحقق من GPS داخل السعودية، ثم مطابقة المنطقة والمدينة والحي.
5. حفظ الموقع بعد المطابقة وفق عقد النسخة الأصلية.
6. فتح MainTab / Home فقط بعد اكتمال الجلسة والموقع.

عند رفض إذن iOS لا يمكن إجبار النظام على منحه؛ يبقى المستخدم في خطوة إعداد الموقع مع إرشادات إعادة تفعيل الإذن. لا تُفتح الرئيسية قبل اكتمال التحقق داخل التطبيق.

## مبادئ المعمارية

- SwiftUI للعرض، وViewModels لحالة الواجهة، وRepositories لعزل مصادر البيانات.
- Supabase هو مصدر البيانات الحالي؛ لا ننشئ مخططاً بديلاً.
- جميع عمليات البيانات تمر عبر جلسة المستخدم وسياسات RLS الحالية.
- مفاتيح الخدمة السرية لا توضع في التطبيق أو Git.
- الموقع الدقيق لا يُسجل في Analytics أو السجلات.
- دعم العربية وRTL جزء من البنية وليس تحسيناً لاحقاً.
- النسخة الأصلية هي مرجع الوظائف؛ نراجع كل صفحة وتدفقها قبل تحويلها.
- لا تعديل على المشروع القديم أو بيانات Supabase أو سياساتها دون موافقة مستقلة.

## وضع المشروع

هذا هو الهيكل المستهدف مع نقطة تشغيل وواجهات أولية قيد البناء. توليد Hayna.xcodeproj، ربط Supabase، اختبار البناء وإصدار IPA مراحل منفصلة لم تُعلن مكتملة بعد.
