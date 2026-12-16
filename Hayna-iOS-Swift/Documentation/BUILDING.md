# بناء مشروع حيّنا على macOS

## المتطلبات
- macOS مع Xcode 15 أو أحدث.
- XcodeGen مثبت.
- حساب Apple وشهادة/ملف provisioning مناسب عند الحاجة إلى توقيع وتوزيع IPA.

## إنشاء مشروع Xcode
من داخل مجلد Hayna-iOS-Swift:

    xcodegen generate

ثم افتح:

    open Hayna.xcodeproj

## البناء للمحاكي

    xcodebuild -project Hayna.xcodeproj -scheme Hayna -destination 'platform=iOS Simulator,name=iPhone 16' build

قد يختلف اسم المحاكي بحسب إصدارات Xcode المثبتة.

## ملاحظات
- ملف project.yml هو مصدر إعداد مشروع Xcode؛ ملف Hayna.xcodeproj ناتج توليدي ولا يُحفظ في Git.
- لا تضع مفاتيح Supabase السرية أو شهادات Apple في المستودع.
- لا يمكن إصدار IPA قابل للتثبيت قبل إعداد توقيع Apple صالح وربط خدمات المصادقة والموقع والتحقق الوظيفي.
