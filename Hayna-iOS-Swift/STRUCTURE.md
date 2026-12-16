# الهيكل الكامل لتطبيق حيّنا — iOS

```text
Hayna-iOS-Swift/
├── App/ (HaynaApp, AppState, AppCoordinator, Navigation, Routes, DeepLinks)
├── Core/
│   ├── Configuration/  ├── DesignSystem/  ├── Networking/
│   ├── Supabase/       ├── Persistence/    ├── Location/
│   ├── Notifications/  ├── Permissions/    ├── Analytics/
│   ├── Security/       └── Utilities/
├── Shared/ (Components, Modifiers, Models, Extensions, Accessibility)
├── Features/
│   ├── Launch/                 ├── Onboarding/
│   ├── Authentication/         ├── LocationVerification/
│   ├── MainTab/                ├── Home/                 ├── Search/
│   ├── Community/              ├── Marketplace/          ├── ServicesDirectory/
│   ├── Map/                    ├── Messaging/            ├── Notifications/
│   ├── Stories/                ├── Live/                 ├── Carpooling/
│   ├── Requests/               ├── Weather/              ├── Emergency/
│   ├── Profile/                ├── Settings/             ├── Support/
│   └── Administration/
├── Resources/ (Assets.xcassets, Localization/ar, Localization/en, Fonts, Privacy)
├── Tests/ (UnitTests, IntegrationTests, UITests)
├── Build/ (Signing, CI)
└── Documentation/ (Architecture, BackendMapping)
```

## تدفق التشغيل المعتمد
Launch → Welcome → Authentication → LocationVerification → MainTab/Home

لا تفتح الرئيسية قبل وجود جلسة مصادقة صالحة واكتمال التحقق من الموقع. عند رفض إذن iOS، نشرح كيفية تفعيله من إعدادات النظام ونبقي المستخدم في خطوة التحقق؛ لا يمكن للتطبيق فرض منح الإذن.

## تنظيم كل Feature
تنظم الميزة عند تنفيذها إلى Views وViewModels وModels وRepositories وServices وComponents وTests بحسب الحاجة. لا ننشئ ملفات فارغة لمجرد ملء المجلدات.

النسخة الأصلية هي المرجع الوظيفي. نراجع كل ميزة وبياناتها وصلاحياتها قبل نقلها. لا تعديل على المشروع القديم أو مخطط Supabase أو سياسات RLS ضمن هذا العمل.

هذا توثيق للهيكل المستهدف؛ لا يعني أن مشروع Xcode أو IPA قد أُنشئ بعد.
