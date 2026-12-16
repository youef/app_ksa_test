import Foundation

enum HaynaAPIError: LocalizedError {
    case invalidConfiguration, unauthenticated, forbidden, notFound, server(String), decoding
    var errorDescription: String? {
        switch self {
        case .invalidConfiguration: "إعدادات الاتصال غير مكتملة."
        case .unauthenticated: "يرجى تسجيل الدخول للمتابعة."
        case .forbidden: "ليست لديك صلاحية لتنفيذ هذا الإجراء."
        case .notFound: "لم نعثر على البيانات المطلوبة."
        case .server(let message): message
        case .decoding: "تعذر قراءة البيانات المستلمة."
        }
    }
}
